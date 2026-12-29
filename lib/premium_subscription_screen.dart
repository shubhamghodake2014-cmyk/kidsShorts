import 'package:flutter/material.dart';

/// KidzShorts Premium purchase screen.
///
/// Connect [onBuyPressed] to your payment gateway flow after backend verification
/// endpoints are ready. This screen does not pretend to complete a payment.
class PremiumSubscriptionScreen extends StatelessWidget {
  const PremiumSubscriptionScreen({
    super.key,
    this.onBuyPressed,
    this.onPreviewPressed,
    this.onBackPressed,
    this.mandatory = false,
    this.activeSubscription = false,
    this.onCancelPressed,
    this.onSafeWatchPressed,
    this.onLogoutPressed,
  });

  final VoidCallback? onBuyPressed;
  final VoidCallback? onPreviewPressed;
  final VoidCallback? onBackPressed;
  final bool mandatory;
  final bool activeSubscription;
  final VoidCallback? onCancelPressed;
  final VoidCallback? onSafeWatchPressed;
  final VoidCallback? onLogoutPressed;

  static const _purple = Color(0xFF6D28D9);
  static const _deepPurple = Color(0xFF321078);
  static const _green = Color(0xFF22C55E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF62D4FF),
              Color(0xFFE7F6FF),
              Color(0xFFF4E8FF),
              Color(0xFFFFF8D9),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -50,
                right: -40,
                child: _bubble(150, const Color(0x66FFFFFF)),
              ),
              Positioned(
                top: 210,
                left: -60,
                child: _bubble(130, const Color(0x55FFFFFF)),
              ),
              Column(
                children: [
                  _topBar(context),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                      child: Column(
                        children: [
                          _hero(),
                          const SizedBox(height: 14),
                          _priceCard(),
                          const SizedBox(height: 14),
                          _features(),
                          const SizedBox(height: 14),
                          _subscriptionTrust(),
                          const SizedBox(height: 16),
                          if (activeSubscription) ...[
                            SizedBox(width: double.infinity, child: OutlinedButton(
                              onPressed: onCancelPressed,
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700, padding: const EdgeInsets.symmetric(vertical: 16), side: BorderSide(color: Colors.red.shade300), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                              child: const Text('Cancel Subscription', style: TextStyle(fontWeight: FontWeight.w800)),
                            )),
                            const SizedBox(height: 10),
                            SizedBox(width: double.infinity, child: ElevatedButton(
                              onPressed: onSafeWatchPressed,
                              style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                              child: const Text('Safe Watch', style: TextStyle(fontWeight: FontWeight.w800)),
                            )),
                          ] else ...[
                            _buyButton(context),
                          const SizedBox(height: 10),
                          const Text(
                            'Secure payment • Parent-controlled subscription',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _deepPurple,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                            _cancelAnytime(context),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      );

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Row(
        children: [
          if (mandatory) const SizedBox(width: 48) else IconButton(
            onPressed: onBackPressed ?? () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.85),
              foregroundColor: _deepPurple,
            ),
          ),
          const Expanded(
            child: Column(
              children: [
                Text(
                  'KidzShorts',
                  style: TextStyle(
                    color: _deepPurple,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                Text(
                  'LEARN • WATCH • GROW',
                  style: TextStyle(
                    color: _deepPurple,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          if (!activeSubscription && onLogoutPressed != null)
            IconButton(
              tooltip: 'Logout',
              onPressed: onLogoutPressed,
              icon: const Icon(Icons.logout_rounded),
            )
          else
            const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF5B21B6)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x446B21A8),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.stars_rounded, color: Color(0xFFFFE66D), size: 34),
          const Text(
            'Unlock KidzShorts',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 25,
            ),
          ),
          const Text(
            'PREMIUM',
            style: TextStyle(
              color: Color(0xFFFFF176),
              fontWeight: FontWeight.w900,
              fontSize: 26,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'A safer, joyful learning world for your child',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (!mandatory && !activeSubscription && onPreviewPressed != null)
            OutlinedButton.icon(
              onPressed: onPreviewPressed,
              icon: const Icon(Icons.play_circle_fill_rounded),
              label: const Text('View Free Preview'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }

  Widget _priceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4A8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x335B21B6), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'PREMIUM SUBSCRIPTION',
            style: TextStyle(
              color: _deepPurple,
              fontWeight: FontWeight.w900,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          RichText(
            text: const TextSpan(
              style: TextStyle(color: _deepPurple, fontWeight: FontWeight.w900),
              children: [
                TextSpan(text: '₹99', style: TextStyle(fontSize: 43)),
                TextSpan(text: ' / month', style: TextStyle(fontSize: 21)),
              ],
            ),
          ),
          const Text(
            '30 days of Premium access',
            style: TextStyle(color: _deepPurple, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _features() {
    const items = <_PremiumFeature>[
      _PremiumFeature(Icons.language_rounded, 'English, Hindi & Marathi', 'Learning Shorts', Color(0xFFFFE7BD), 'assets/icons/multilingual_learning.png'),
      _PremiumFeature(Icons.home_rounded, 'Home in Multiple', 'Languages', Color(0xFFDDF4FF), 'assets/icons/home_languages.png'),
      _PremiumFeature(Icons.block_rounded, 'Ad-free', 'Experience', Color(0xFFFFDDEA), 'assets/icons/ad_free.png'),
      _PremiumFeature(Icons.shield_rounded, 'Kids', 'Protection', Color(0xFFDDF9E4), 'assets/icons/kids_protection.png'),
      _PremiumFeature(Icons.timer_rounded, 'Video Watched', 'Limit', Color(0xFFE8E1FF), 'assets/icons/watch_limit.png'),
      _PremiumFeature(Icons.child_care_rounded, 'Child Profile &', 'Personalized Learning', Color(0xFFFFF0C7), 'assets/icons/child_profile.png'),
      _PremiumFeature(Icons.family_restroom_rounded, 'Parent Zone &', 'Parental Controls', Color(0xFFE1F4FF), 'assets/icons/parent_controls.png'),
      _PremiumFeature(Icons.bar_chart_rounded, 'Reports &', 'Learning Progress', Color(0xFFFFE1F6), 'assets/icons/reports_progress.png'),
      _PremiumFeature(Icons.lock_rounded, 'Secure Learning', 'Content Access', Color(0xFFE2F6D9), 'assets/icons/secure_content.png'),
    ];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.72,
        ),
        itemBuilder: (context, index) {
          final f = items[index];
          return Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: f.bg,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(f.asset, width: double.infinity, height: 150, fit: BoxFit.contain),
                const SizedBox(height: 5),
                Text(
                  f.line1,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                Text(
                  f.line2,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _subscriptionTrust() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TrustItem(
              icon: Icons.calendar_month_rounded,
              title: '30 Days',
              subtitle: 'Access',
            ),
          ),
          Container(width: 1, height: 42, color: Colors.deepPurple.shade100),
          Expanded(
            child: _TrustItem(
              icon: Icons.autorenew_rounded,
              title: 'Auto-renewal',
              subtitle: 'Can be cancelled',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buyButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 62,
      child: ElevatedButton(
        onPressed: onBuyPressed ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Payment gateway is not connected yet.'),
                ),
              );
            },
        style: ElevatedButton.styleFrom(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          elevation: 6,
          shadowColor: const Color(0x5522C55E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFB7FF7A), width: 2),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_rounded, size: 26),
            SizedBox(width: 10),
            Text(
              'Buy Now – ₹99',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            SizedBox(width: 7),
            Icon(Icons.arrow_forward_rounded),
          ],
        ),
      ),
    );
  }

  Widget _cancelAnytime(BuildContext context) {
    return TextButton(
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Subscription & Cancellation'),
            content: const Text(
              '₹99 per month for 30 days of Premium access. '
              'Auto-renewal is available only after the parent authorizes the '
              'recurring payment mandate. Cancellation stops future renewals and, '
              'as configured for KidzShorts, immediately ends Premium access. '
              'Payment and subscription status will be verified by the backend.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it'),
              ),
            ],
          ),
        );
      },
      child: const Text(
        'Subscription details • Cancel anytime',
        style: TextStyle(color: _deepPurple, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _PremiumFeature {
  const _PremiumFeature(this.icon, this.line1, this.line2, this.bg, this.asset);
  final IconData icon;
  final String line1;
  final String line2;
  final Color bg;
  final String asset;
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: const Color(0xFF6D28D9), size: 25),
        const SizedBox(width: 7),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF321078), fontSize: 12)),
              Text(subtitle, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF5B21B6), fontSize: 10)),
            ],
          ),
        ),
      ],
    );
  }
}
