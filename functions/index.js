'use strict';

const express = require('express');
const cors = require('cors');
const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');

initializeApp();
const db = getFirestore();
const YOUTUBE_API_KEY = defineSecret('YOUTUBE_API_KEY');
const CACHE_TTL_MS = 24 * 60 * 60 * 1000;
const CACHE_COLLECTION = 'kidzshortsVideoCache';
const QUOTA_DOC = 'kidzshortsSystem/youtubeQuota';
const DAILY_SEARCH_BUDGET = 7000; // Keep reserve from a typical 10,000-unit daily quota.
const SEARCH_COST = 100;
const app = express();
app.use(cors({ origin: true }));
app.use(express.json({ limit: '32kb' }));

const memoryCache = new Map();
const inFlight = new Map();

function makeCacheKey({ category, language, pageToken, duration, shorts }) {
  return ['strict-v1', category, language, pageToken || 'first-page', duration, shorts ? 'shorts' : 'home'].join('|');
}
const supportedLanguages = [
  'en', 'mr', 'hi', 'gu', 'ta', 'te', 'kn', 'bn', 'ml', 'pa',
  'ur', 'ne', 'or', 'as', 'sa', 'ks', 'sd', 'kok', 'mni',
  'brx', 'doi', 'mai', 'sat', 'fr', 'es'
];

function validLanguage(language) {
  return supportedLanguages.includes(language);
}
function isQuotaError(status, message) {
  const text = String(message || '').toLowerCase();
  return status === 429 || text.includes('quota') || text.includes('dailylimitexceeded') || text.includes('quotaexceeded');
}
function nextPacificMidnight() {
  const tz = 'America/Los_Angeles';
  const fmt = new Intl.DateTimeFormat('en-US', { timeZone: tz, year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', second: '2-digit', hourCycle: 'h23' });
  const p = Object.fromEntries(fmt.formatToParts(new Date()).map(x => [x.type, x.value]));
  const nextUtc = Date.UTC(+p.year, +p.month - 1, +p.day + 1, 0, 0, 0);
  const target = Object.fromEntries(fmt.formatToParts(new Date(nextUtc)).map(x => [x.type, x.value]));
  const targetUtc = Date.UTC(+target.year, +target.month - 1, +target.day, +target.hour, +target.minute, +target.second);
  return nextUtc - (targetUtc - nextUtc);
}

const languageNames = {
  en: 'English',
  mr: 'Marathi',
  hi: 'Hindi',
  gu: 'Gujarati',
  ta: 'Tamil',
  te: 'Telugu',
  kn: 'Kannada',
  bn: 'Bangla',
  ml: 'Malayalam',
  pa: 'Punjabi',
  ur: 'Urdu',
  ne: 'Nepali',
  or: 'Odia',
  as: 'Assamese',
  sa: 'Sanskrit',
  ks: 'Kashmiri',
  sd: 'Sindhi',
  kok: 'Konkani',
  mni: 'Manipuri',
  brx: 'Bodo',
  doi: 'Dogri',
  mai: 'Maithili',
  sat: 'Santali',
  fr: 'French',
  es: 'Spanish'
};

const categorySearchTerms = {
  All: 'educational and entertaining videos for children',
  Stories: 'bedtime stories and moral stories for kids',
  Learning: 'early learning and educational videos for kids',
  Education: 'educational videos for kids',
  Rhymes: 'nursery rhymes and kids songs',
  Dance: 'dance videos and dance learning for kids',
  Animals: 'animal facts and animal learning videos for kids',
  Drawing: 'drawing and art tutorials for kids',
  Science: 'simple science experiments and science learning for kids',
  'Good Habits': 'good habits and life lessons for children',
  Cartoons: 'cartoons and animated videos for kids'
};

const searchKeywords = Object.fromEntries(
  supportedLanguages.map(code => [
    code,
    Object.fromEntries(
      Object.entries(categorySearchTerms).map(([category, term]) => [
        category,
        code === 'en'
          ? `${term} in English`
          : `${term} in ${languageNames[code]}`
      ])
    )
  ])
);

async function getCached(key) {
  const local = memoryCache.get(key);
  if (local) return local;
  try {
    const snap = await db.collection(CACHE_COLLECTION).doc(key).get();
    if (!snap.exists) return null;
    const value = snap.data();
    memoryCache.set(key, value);
    return value;
  } catch (e) {
    console.warn('Firestore cache read issue:', e.message);
    return null;
  }
}
async function saveCached(key, value) {
  memoryCache.set(key, value);
  try { await db.collection(CACHE_COLLECTION).doc(key).set(value); }
  catch (e) { console.warn('Firestore cache write issue:', e.message); }
}
async function getQuotaState() {
  try {
    const snap = await db.doc(QUOTA_DOC).get();
    return snap.exists ? snap.data() : { blockedUntil: 0, usedUnits: 0, dateKey: '' };
  } catch (e) {
    console.warn('Quota-state read failed:', e.message);
    return { blockedUntil: 0, usedUnits: 0, dateKey: '' };
  }
}
async function setQuotaBlocked(until) {
  try { await db.doc(QUOTA_DOC).set({ blockedUntil: until, updatedAt: FieldValue.serverTimestamp() }, { merge: true }); }
  catch (e) { console.warn('Quota-state write failed:', e.message); }
}
async function reserveSearchQuota() {
  const ref = db.doc(QUOTA_DOC);

  try {
    return await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const current = snap.exists ? snap.data() : {};
      const now = Date.now();

      // Existing quota block is active
      if (Number(current.blockedUntil || 0) > now) {
        return {
          allowed: false,
          blockedUntil: current.blockedUntil,
          reason: 'quota_blocked'
        };
      }

      // Use Pacific timezone date for quota tracking
      const dateKey = new Intl.DateTimeFormat('en-CA', {
        timeZone: 'America/Los_Angeles',
        year: 'numeric',
        month: '2-digit',
        day: '2-digit'
      }).format(new Date());

      const used =
        current.dateKey === dateKey
          ? Number(current.usedUnits || 0)
          : 0;

      // Prevent exceeding our internal daily budget
      if (used + SEARCH_COST > DAILY_SEARCH_BUDGET) {
        const until = nextPacificMidnight();

        tx.set(ref, {
          dateKey,
          usedUnits: used,
          blockedUntil: until,
          updatedAt: FieldValue.serverTimestamp()
        }, { merge: true });

        return {
          allowed: false,
          blockedUntil: until,
          reason: 'daily_budget_exceeded'
        };
      }

      // Reserve quota atomically
      tx.set(ref, {
        dateKey,
        usedUnits: used + SEARCH_COST,
        blockedUntil: 0,
        updatedAt: FieldValue.serverTimestamp()
      }, { merge: true });

      return {
        allowed: true,
        usedUnits: used + SEARCH_COST
      };
    });
  } catch (error) {
    console.error('Quota reservation failed. Blocking YouTube search:', error.message);

    // Fail closed: do not allow an untracked YouTube API request
    return {
      allowed: false,
      reason: 'quota_tracking_unavailable'
    };
  }
}

async function fallbackCache({ language, shorts, category }) {
  // Try other cached categories for the same language/feed type so quota errors don't blank the feed.
  try {
    const snap = await db.collection(CACHE_COLLECTION).where('language', '==', language).where('shorts', '==', shorts).limit(20).get();
    const candidates = snap.docs.map(d => d.data()).filter(x => x.cacheVersion === 'strict-v1' && x.result && Array.isArray(x.result.videos) && x.result.videos.length).sort((a, b) => Number(b.savedAt || 0) - Number(a.savedAt || 0));
    if (candidates.length) {
      const chosen = candidates[0];
      return { ...chosen.result, category, count: chosen.result.videos.length, nextPageToken: null, cached: true, stale: true, fallbackCategory: chosen.category };
    }
  } catch (e) { console.warn('Fallback cache lookup failed:', e.message); }
  // Last attempt: any cache in process memory, respecting language/feed type.
  for (const item of memoryCache.values()) {
    if (item.cacheVersion === 'strict-v1' && item.language === language && item.shorts === shorts && item.result?.videos?.length) {
      return { ...item.result, category, count: item.result.videos.length, nextPageToken: null, cached: true, stale: true, fallbackCategory: item.category };
    }
  }
  return null;
}

async function youtubeSearch({ category, language, pageToken, duration, shorts }) {
  if (!validLanguage(language) || !Object.prototype.hasOwnProperty.call(searchKeywords[language] || {}, category)) {
    const err = new Error('Invalid language or category'); err.status = 400; throw err;
  }
  const key = makeCacheKey({ category, language, pageToken, duration, shorts });
  const cached = await getCached(key);
  const now = Date.now();
  if (cached && now - Number(cached.savedAt || 0) < CACHE_TTL_MS) return { ...cached.result, cached: true };
  if (inFlight.has(key)) return inFlight.get(key);

  const task = (async () => {
    const quota = await getQuotaState();
    if (Number(quota.blockedUntil || 0) > now) {
      if (cached) return { ...cached.result, cached: true, stale: true };
      const fallback = await fallbackCache({ language, shorts, category });
      if (fallback) return fallback;
      return { category, language, searchType: shorts ? 'Shorts-focused' : 'Home landscape video discovery', count: 0, nextPageToken: null, videos: [], cached: true, stale: true, quotaBlocked: true };
    }
    if (!YOUTUBE_API_KEY.value()) {
      const fallback = cached ? { ...cached.result, cached: true, stale: true } : await fallbackCache({ language, shorts, category });
      if (fallback) return fallback;
      const err = new Error('YouTube API key is not configured'); err.status = 503; throw err;
    }
   const reservation = await reserveSearchQuota();
   if (!reservation.allowed) {
      if (cached) return { ...cached.result, cached: true, stale: true };
      const fallback = await fallbackCache({ language, shorts, category });
      return fallback || { category, language, searchType: shorts ? 'Shorts-focused' : 'Home landscape video discovery', count: 0, nextPageToken: null, videos: [], cached: true, stale: true, quotaBlocked: true };
    }
    const keyword = searchKeywords[language][category];
    const params = {
      part: 'snippet',
      q: shorts ? `${keyword} #shorts` : keyword,
      type: 'video',
      videoDuration: duration,
      videoEmbeddable: 'true',
      safeSearch: 'strict',
      regionCode: ['fr'].includes(language) ? 'FR' : ['es'].includes(language) ? 'ES' : 'IN',
      order: 'relevance',
      maxResults: '50',
      key: YOUTUBE_API_KEY.value()
    };
    if (['en','mr','hi','gu','ta','te','kn','bn','ml','pa','ur','ne','or','as','fr','es'].includes(language)) {
      params.relevanceLanguage = language;
    }
    if (pageToken) params.pageToken = pageToken;
    const url = new URL('https://www.googleapis.com/youtube/v3/search'); url.search = new URLSearchParams(params).toString();
    let response, data;
    try {
      response = await fetch(url, { signal: AbortSignal.timeout(15000) });
      data = await response.json();
    } catch (e) {
      const fallback = cached ? { ...cached.result, cached: true, stale: true } : await fallbackCache({ language, shorts, category });
      if (fallback) return fallback;
      return { category, language, searchType: shorts ? 'Shorts-focused' : 'Home landscape video discovery', count: 0, nextPageToken: null, videos: [], cached: true, stale: true, upstreamUnavailable: true };
    }
    if (!response.ok) {
      const msg = data.error?.message || 'YouTube API request failed';
      console.warn('YouTube Search API error:', response.status, msg);
      if (isQuotaError(response.status, msg)) await setQuotaBlocked(nextPacificMidnight());
      const fallback = cached ? { ...cached.result, cached: true, stale: true } : await fallbackCache({ language, shorts, category });
      if (fallback) return fallback;
      return { category, language, searchType: shorts ? 'Shorts-focused' : 'Home landscape video discovery', count: 0, nextPageToken: null, videos: [], cached: true, stale: true, upstreamError: response.status };
    }
    const searchItems = [];
    const seen = new Set();

    for (const item of data.items || []) {
      const videoId = item.id?.videoId;
      if (!videoId || seen.has(videoId)) continue;
      seen.add(videoId);
      searchItems.push(item);
    }

    let verifiedLanguageMap = new Map();

    if (searchItems.length > 0) {
      const metadataParams = new URLSearchParams({
        part: 'snippet',
        id: searchItems.map(item => item.id.videoId).join(','),
        key: YOUTUBE_API_KEY.value()
      });

      const metadataUrl = new URL('https://www.googleapis.com/youtube/v3/videos');
      metadataUrl.search = metadataParams.toString();

      let metadataResponse;

      try {
        metadataResponse = await fetch(metadataUrl, {
          signal: AbortSignal.timeout(15000)
        });
      } catch (error) {
        console.warn('Strict language verification request failed:', error.message);
        return {
          category, language,
          searchType: shorts ? 'Shorts-focused' : 'Home landscape video discovery',
          count: 0, nextPageToken: null, videos: [],
          cached: false, languageVerificationFailed: true
        };
      }

      if (!metadataResponse.ok) {
        console.warn('Strict language verification failed:', metadataResponse.status);
        return {
          category, language,
          searchType: shorts ? 'Shorts-focused' : 'Home landscape video discovery',
          count: 0, nextPageToken: null, videos: [],
          cached: false, languageVerificationFailed: true
        };
      }

      const metadataData = await metadataResponse.json();

      verifiedLanguageMap = new Map(
        (metadataData.items || []).map(video => [
          video.id,
          String(video.snippet?.defaultAudioLanguage || '').toLowerCase().split('-')[0]
        ])
      );
    }

    const uniqueVideos = [];

    for (const item of searchItems) {
      const videoId = item.id.videoId;
      const audioLanguage = verifiedLanguageMap.get(videoId);

      if (audioLanguage !== language.toLowerCase()) continue;

      const snippet = item.snippet || {};
      const thumbs = snippet.thumbnails || {};

      uniqueVideos.push({
        videoId,
        title: snippet.title || '',
        description: snippet.description || '',
        thumbnail: thumbs.high?.url || thumbs.medium?.url || thumbs.default?.url || '',
        channelTitle: snippet.channelTitle || ''
      });
    }

    const result = {
      category,
      language,
      searchType: shorts ? 'Shorts-focused' : 'Home landscape video discovery',
      count: uniqueVideos.length,
      nextPageToken: data.nextPageToken || null,
      videos: uniqueVideos
    };
    const stored = { cacheVersion: 'strict-v1', savedAt: Date.now(), category, language, shorts, result };
    await saveCached(key, stored);
    return { ...result, cached: false };
  })();
  inFlight.set(key, task);
  try { return await task; }
  finally { inFlight.delete(key); }
}

app.get('/', (req, res) => res.status(200).send('KidzShorts Firebase backend is running.'));
app.get('/health', (req, res) => res.status(200).json({ status: 'ok' }));
app.get('/videos', async (req, res) => {
  try { res.status(200).json(await youtubeSearch({ category: req.query.category || 'Rhymes', language: req.query.language || 'mr', pageToken: req.query.pageToken, duration: 'short', shorts: true })); }
  catch (e) { console.error('Shorts endpoint:', e.message); res.status(e.status || 500).json({ error: e.message || 'Internal server error' }); }
});
app.get('/home-videos', async (req, res) => {
  try { res.status(200).json(await youtubeSearch({ category: req.query.category || 'All', language: req.query.language || 'mr', pageToken: req.query.pageToken, duration: 'medium', shorts: false })); }
  catch (e) { console.error('Home endpoint:', e.message); res.status(e.status || 500).json({ error: e.message || 'Internal server error' }); }
});

exports.api = onRequest({ region: 'asia-south1', timeoutSeconds: 60, memory: '512MiB', secrets: [YOUTUBE_API_KEY], maxInstances: 10 }, app);
