import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'firebase_options.dart';
import 'premium_subscription_screen.dart';
import 'forgot_account_screens.dart';

// KidzShorts Child Profile artwork (embedded so no extra asset setup is required).
final Uint8List _childProfilePlaceholderBytes = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAQDAwMDAgQDAwMEBAQFBgoGBgUFBgwICQcKDgwPDg4MDQ0PERYTDxAVEQ0NExoTFRcYGRkZDxIbHRsYHRYYGRj/2wBDAQQEBAYFBgsGBgsYEA0QGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBj/wAARCAC0AN8DASIAAhEBAxEB/8QAHQAAAQQDAQEAAAAAAAAAAAAAAAECBQYDBAcICf/EAEUQAAEDAwIDBgMFBQYCCwAAAAECAwQABREGIRIxQQcTIlFhcQiBkRQjMkKhM1JyscEVQ1Ni0eEJghYkNFVjkqKjsrPD/8QAHAEAAQUBAQEAAAAAAAAAAAAAAAECAwQFBgcI/8QAPBEAAQQAAwQIAwUGBwAAAAAAAQACAxEEITEFEkFRBhMiYXGBkaEysfAHFFLB0RVCYqLS8RZjcpKys+H/2gAMAwEAAhEDEQA/APeFGKKKkUyPel2oxRyNCEdaBvyrDKlxIMf7RNlMxmioJC3lhAydgMnqah79G1TOfZhWC4RLZHWCZE5aC48jyDaD4cnzPKpYot8gE0OZ0+vBKBak7pc7dZbQ9dLtMbiRGh43XDsM8h6k+QqDi6rcvmn3Llpa2Py1bhkTkqiIcPnlQyR64qdg21ECyR7a/JeuIaT4n5pDi3FZzxKJGM5+m1YJt3gx3DxO8ah+Vvf/AGqaLq8w1hc69eFeFXn4pW1ytFr/ALfkabWL6YUK5OcYSq3kuJaBHhPj5qHPyqJtekJ0G8NXObrS/wBzU2Se4edSllWRjdCRvzzWV3UqzsxFAHms5/lWq5f7isYC0I/hQP61YZHiBvboDQ7XIe2pHqnBrhot2/6MtWop6Zs6ZdmXEthsJiTVsowCTnhBxnfnWxHsbUXSyrFGn3BDZQtCZK3yt9HFncLPUZ28qhDermRj7UofIf6UJvVzSrP2nPukf6U8w4ksDC/IaBLuuqrW1ZNLXay3dt5Wt7zcYSQeOHOS25xbYHjwCMHfatjUV11ba5iXbPpmNeLfwDiDcsNSArrgKHCRyxvWu3qOakfeNtOfLBrba1JGcHBIZcaPmPEKa9sxk6yVgdw5f8aN96Qh124WmSNYWK2TYMG9TUW2ZMbDjbMnYDzSVjw5B251YMeH35GtAx7ReYRakx4s5g7lt1AWPoeVR2ordqp9UebpW9sQ3Y6SkwJTIVHkDyJHiSegIqr1cUhawHdOd3p3aCxyzvxTTRNaKfxRitODKkqs8Z+8ssQZa0gPMpeC0IWduEK2zW6RgkGq7mlpIKack2inYo2ptoSUmPSnYoNFoTaMU6koQkopetFLaElJ1p1FFoS0daKWmoSelYXZsNiYxEelMtyH890ypYC3MDJ4RzOKSVcIMBbCZsptlUh0MspWcFxZ5JA6moS06SZiapnajuUtdyuj6lJaecTwpis9Gm09NuZ61PFGzdL5DWWWWp/QcUoA1K116KYuWrlX7Ukw3UsOE2+GpPCxET0PB+Zf+Y1M3C7R7flJPePf4aTy9z0rRu177pao0JQ4hsp0dPQf61XlKK1ZUck8ya0GRSYjddOcgKA7vy/PVSAF2bluzbvMnDhcc4EH+7RsP960ulNwaWrzWNYKaE8CtEtHWijpSpUlFLikNCEnWjFL1opUqehxbawtC1II6pODU1E1G60A3LT3iOXGn8Q9/OoKj3qKSFkgpwTS0HVWy52iz6q085AuDKJcJ7GRnBBHIgjcEVp6etVw0vapcS7agFwtzB44r8rwustAbpcXyUB0PlUREnyILnHHX7pPJQ9atUSVFvNucQttC0qSUOsODIIIwQR1BrPlbJDGY7uMn08OR7xrxUbraK4LcadafYQ8w4h1pYCkLQriSoHkQRzFOqq6d04vRjtwbbvCBpwjvmI0k7wlZ8QCycd35A8v52oEFIUlQKSMgg5BHpVTERsY89W7ebwOn0RxTHAA5FFFFFQJEUUUUqElFLRQhJRS0lCEopFngQVnOAM7DNGagLhebg5ru2adtSUBPAZlweWjiCGR4UoHkpSv5VJFC6QkDgCfIfXqlAtRml4kzUV7c1tfYq2RktWiG6CDHZ5FxSei18/QVLX26lgmFGXhwj7xQ/KPL3qRuM4QIC3M5WfCgeZqlLUpbhWslSlHJJ6mtKIfeZOtcKaMgOAHL61OakHaNnRJtnelpMbUorQUiOlQ8zUMSLqFi1YBUs4ccJwlvI2HvyqYI6VzC/MusaolpeBPGsuJJ6g8qnw8YkJBQunhWa0pN3tkQkSZzKCPy8WT9BXNxJk9x3RkvcH7vGcVq8IBqduDF5lC6GvWFkRsHH1+qWj/AFpW9XWJ08JfdbP+dsj+Wa511pAPFT/ubO9C65FlRpjfeRpDbyPNCs4oLie/7sKHFzxXKGZUiFIS/FeW04OSkmpeTfVyDBuqFBucyoocSk7KGxzjyO+1RHCEHI5IXRQKXFAPE0leMcQCseWaKooRWaNKehyEvsKwodOhHkawE0UEAiigq6NiHfbE8zIZS9GkNqaeZXvsRgg1WtFxrzp64zNG3JMiVBio7+23BSSQpgnHdLV+8k9OorJZ7j9gljjP3K9ljy9anb7/AGurTM5dhdQi4paK4/GkKSpQ34cHzAI+dZrg6Lew5rdfVXwPPy0PcosxbeBUj0oqPsV0N601BuqozkZUhoLWy4khTauqSD5EGpCs57CxxY7UKMijRQaKKKahHvR60daOtCEUdN6KKVCapSGkqccPClIKifQb1C6PvE2+6bbvM2AmGZS1llsZ4iyFEIKs9SN/nSawF7c0o6zp0L+3uuNtJcQQC0krHGvfyTmpeW+mLbXHc57tG3r5VZa0dToC5x8xXd337J37viqxfpf2m6ltB+7a8I9+pqLNKSSSVHJO5NJW1GwMaGjgpwKFIoorFIeRHhuyHPwNIK1ewGafqhQuotQi1NfZYxSqY4Mgnfux5n18qoa3XH3VPPLU44o5UpRyTWrLmuzZ7sx4kuOqKj6enypyHMp3rWihEY70LOTTCd6xl3fGaapypKQnlW9HFg1rleE5zTgrw05CyqVkUJ5Z8qxcVO4sChAU5bNT3K3K3fU80ObTp4gR6HmKv9tuMe625EyMfCrYpPNJ6g1yEqyrFWrRE8sXhcEnwPpyB/mTvn6ZqpiYAWlw1Qr/ANKOdKNyaT1rNQlxtVuscz7Rag2o/eNeE+3SqlUnY3yzd0IJ8Lo4D79Kq4uPfjPdmmPFhbSNRvt9pitLTYqG2n4X2uHICiS8UnDiCOhGx9qsVQep5disrEXUt4hKdVb3Ahp9AypnvSG1HmNt96nT6EEeYrMnALWPa2hVHkSNa8iCe8qM50aR0pKKPeqyajlRmjHnR60IRmiiilQqreLlPHalpuyRX1Nx3G5EuWlP50JSEpB9OJWflUlqFzgtaWx/eOAfIb/6VkQmyyNZqPClV5jQ8Z8WUMrX9N1J961NSkgRknl4j/KtBhDnxNDaoeuZN+4TwbICr5G1JQTRtWqpkCoXVj5Y0dOUOqUp+RUBUzWjeYAudjkwScF1OAfIg5H6inxkBwJQuNheVc6d3vDsK0luKQtaFbKQopPuDWaJHk3BwtRUcaxz9K3SOJSLYDmRkGlKxjnU1B0jcXGx3i0JUfMZxUpE0S2h8OTHi7j8g2FQGZg4pVFads7lydU9IQRHSDgn8xrQusJ61TVMPA8GfAvooV1BmO2ywltpASlIwAKwXC2xbnHLEloKHrVcYntWdELl7OXdk7nypinRnGat7+ilRgXbfL4SNwFjOKhLjpq4haXmEIKlbuIBwM+YzVlkzHHVFqK48DNSmnZHDqmAQcZeSn67f1qBU7glB2I2IqU0qy7K1rAQ3kpQ53yz5BO/88U+Qdg+CVdlAIVinUoIO9JWCkRy5U5DpZdQ6k7pUFD5Uyl2PtQhW+8RoVw0tNbnQkzYy46lqjqOA4AOIDPTkKbYLo1etLW+7MNd03KYS4lvOeDI/D8uVZ4fjtDJUMpU0AR5jGK0tMO2V3SsVOnRi3NcTTQPFtwqII8W/PNYpA6lzaOTvIWDfmaHooOCl6KSlFVU1LRSGjpQhLRSUh5UUhQjFtmMdp067qaxDetzTCHOIbrSskjHPkaxanVlcb2V/SkkXSe12nW+0rWgQJUF1xKeEZLyFA8+f4TyrLqRomMw7jYKKfqP9q0mbwljc/iMvAWPXJSDIi1XBvS+tJmlB+daamQKadxTqCcIO2cDNCRcW1xa3LTqmSWWlKjv/wDWEqSNhnmPkc1Odn0FK7c5PIzxucIz6D/c1jvDDkoOvvErUsnOfWpjSDAt+m2I4VxAlS8+5Na8jj1IbxSK0YAPhGKUetYwrPI07irPQn+nWkzwnNY+PBpyjlsn0oSpnftOLKELCiNiAeVDzaSwcgZqu6ct10g3Ca9cVAodV4PFnO539Kn33QEVI9u66gbQVyDU0dULVMhhlKlFwhxKU78xn+ea6B2aW0tWB24yWyl+QvhSFDcIT/qc/QVXb5F49YNy+ZU0EY8tzVr0qlxm4uNJUe7U3xEdAQRv+tW8Q64QEBW8jAxSUoOaMGshCMeVNVkGnZwKaoZFKEK82og2iID/AIac1E6PssvT+kGrbOShL4eecIQriGFOKUN/Yit+bIRZtLyZizwiJEU4T5cKCf6VHaKlzp3ZvZZdyfcflvRUOuOOHKlFW4z8iKx6f1D3D4S4etO+j5KuLongp2l6UlFVEiXpSdaXO29JmhCKKKKEKCvFhfuep7Ddo8hLK7Y+tawoH7xtaClSffOKkb41xWN4YypvCx8uf6ZrU1XbHbxoa6W2OtSJD0dXcqScHjHiT+oFO07cH71o63zbhGdYfejJD7LqSlQVjCsg+oP1q5bjGyUnJpqvf3zT8yAeSq1LyFK6yuNKdjOfibUU+46H6Ypta93mFMloxvkUlOBoQqzebTwd4622VMq38Izw1D2x0MgsAkBCiAD671fMEjao68W8zooSwlIeQeJBAxn0NWo58t1yAtRh0FIzWRbqQniUpKUjmScAVEsyeA90vKVp2IOxFbigzIiLZeSFocHCpJ6inFtFItrBWvhFI48hooacWlK1nCUk4KvbzqBZsMyOSYd6fbb6IUScfrTolkaYuQuEmU7LkpBCVuHZPngU7cbzSqdcUAio6TJ4Wzk7VmcfBBGa0GIbt3uHcN5DKDl1Y6Dy9zQ0AZlIo5qMu4XMuIZW4pI4UhIzVvsdtXAYWqRjvnOYH5R5VLo+7jpQ2kJSkYwPIUEjGaryTl4qskI4cUziGcVK22zv3AB5ZLUf97G6vYf1qI1T2mdnfZ5xx5cxMm4I5xIYDzwP+Y5wj5ke1Vo+smk6mBhe/kErQXndYLKzphznRlqI+oeYQa3IVsl/2hHRIiPIQVgqKkEAAb/0rkcj4rWFrV9h0kkIHIyZviPySn+tNY+LCNxBFw0j4CfEqLNyR8lJH861XdHdtFuWH/mbfzU5wWJ/D7hdq1pqJOn7G0+IQnOy5TUJqKVY7xTisY5HkMmp1poMthtKQlKRgJAwAB0qjaO7SezvtHdjIjSGVXBhwPswrg2EPNrA/EjOyiMn8JNX4kKJNcxi4H4asPLGWvF3ft/fjapyNLOw4UUlFJS9KpKNHWiiihCSjrRRRSEcxg1WIF2u0ftTnafuvjhyo4mWx1KMABOEutkjmQcK386tFad5curWnZi7IhldxS0pUdLwylSxvg+/L6VNA4AlhAO8Kz4ZjO/n3WlaeHNReqIeC3cWk7DDb2PLof6fSoCrRpy+wtV6TZuSWuEOpLUiOvm04NloPsf0xVcnw3LZcFRlkltXiaWfzJ8vcVpYVzm3BIKc369lKwkdkrHRTQaXnVtPTwcUoAB4qZnO1V+/augWUmMkfaZmP2STgJ/iPT250+KB8ztyMWUBpOQW/cbVHnSA+QW3v8RPX3HWq5dHxZpTTUqS1hzPCQfLz8udVa5arvdyQpLsxTDZ/umPAPqNz9aircyy5JWl9zCnOS1nr6mtxmy5I2bzzpwCkMRAtXtd7ipaHDJaPssVgXf4TLZU5JaA8grJ/SoFWl1urCgcj61jl2VqIxxPuBAHQ8z7VA2FhNA5qOle7bZ35yUTJD4TGWkLSG9yQRkb9KszLEeKyG4zYbb8h19T51wyLJkwRiJJeYOSctrKastr1/dYqkMXBImsjmrZLg+fI/OpMRseci2Ovu0UphdqF1EDAOa3bRbjOuGXUn7O3ur/ADHoKhId1hXK2CXAe7xH5hyUk+RHQ0/tO1Wrs97CptzjLDdzdQI0UnmH3Pzf8oyr/lrCME0kjcNGO28ho81FuuJDRqVzXt07dXbdMk6I0TK7lxr7qdcWTgoPVlo9COSldOQ615ifluvBRcWVZOTk5yfM+ZrQXIc7xSnXFLUSSVKOSonmSfOunaV7De0bWOmI9/tNmZEGSOJhcqSlkuJ/eCTvw+vWvZMFgcB0ewrWOcGji4kDePn7Dgt6NkWFZV0OfNc2L/do32rGlzvDnpXunSHYHoGx6NgQb/pm13e7d2FS5UlvveJw7kJzySOQwByrX7Q/h90ZfNDyIuktP2yzXtGHIj7CC0lShzQvHNKhkZxscGsJv2hbOM/U7rqut7KvHW6/JVxtWHe3aPivErct+OtKmXFoUghSVJUQUkciD0Nep+wft0kX+dH0Nq+T3lwUOGDcHDvIwP2Th/fxyV+bkd+fCtb9jfaNoWxqvd9sSUW9Cglx+NIQ8GsnAKgk5AztnlVDhTXoc9qZGeUy+0tLjbqDhSFA5CgfMECt/aGz8D0gwZDXBwzpwIO6fEe44jyViRkeJZV33r6e4xzpKqHZnrROvey+0ajVwiS8zwSUp5B5B4V/UjPsRVvFfPuIw78PK6GQU5pIPiFzTmFhLXahFL/WikxvvUKajrS9aSloQijI50lLSIVW1ReJmlRFucSztv2kvqVc1MJw60lWMOgDZW/4s+lT0yHDvFsSnjC23Ehxl5HTIyFD5VuYHCUkAgjcHrVU1NqK96XvUa4OW1EzTKmw3KXGSTIiLz+0I/M3jGwG1XYrnLWRCni8715Dx5c9NU8dqgNVFSY78CWYktOFjdKhyWPMUzOBmrxLhRLrFSh9PEhQ4kLTsU55EVTrvbplnc+9HfRuj6Ry/iHSr+GxLZuycnKRr7yVc1ZfjY7EXWCPtTx7tnPQ9VfL+eK5IpxbjqnVrUpajlSlHJJ8zU7rC6m4ajdZCssxh3SPfmo/X+VV0HhBzXd7LwoghBIzOZ/JXYmUFmUabxbYpnFmgb1o0paW1HlymE8LUp5seSFkCmlxa3StxalnzUcmsY506m7oBtNoJVHJzShODmkTvSqVw7UiVTGmrlJh6rgNR1eCRIbZdQeSklQG/wBa2PjBnqbsOlbY0oht2S/IUB1KEJSP/mah7U4I1+hzF8mH23T8lA/0qX+L+3KXpfTt6RktRpTjKiOQDqAQfq3VCFrG7dwbiPxetGvmExlDEMJXlFzxtqBPQ19LNDoS12YaZQ2kJAtUUADYfsU18w5MkpjrKTvwmvpxoAqPZZplxf8A3VEP/soqx9pzSMPhz3u+QT9rfC1efZ2p+1jt37Vb3ZOz7Uh0rpWyPGO7NQSlbygopySnxKKilRCQQABvvUjpnWfaR2UduFo7Nu0q9DUVqveEW+6ElS0LUeFJ4j4iOLCVJVnGQQcc4fvdcfDh2lalnwtHytTaLvkgy0OQ88bCiVEJJCVcKhxFO4woYINJo6Jrzt7+ICzdomp9LyNN6W08Q5CjyUqCnlBXEkAqAKyVcJUoAJASAKoyQwmF5LI/uQj7J7O/v7uWfxb+9qDlShLW0dOrrLndet2ujX/QidE/Dx2iRntR3a9ifGkzOO5rCy0Sn8Kfpn38q8IrWUk45dK+jXbPxH4fdZlGxFqfO38NfNxLvFgKrb+zueTE4aeaU24vz/2jkrGzXFzXE817D+EC6OyOzy+21xZKYtyC0A9AtpJP6pr0n09K83/CPZ3YnZhcbutJCbhclqb9UNpSjP8A5uKvSHOvOul5adrzlml+9C/dZ2MIMziEvKikormlWQc0tJ1NLQhJS0lFKhLyoxmkJooQq7qdOr4smPeNLyGJSWEFL9nkAJTJGc8SHOaVjkM7VLsSxKhxnJTBiuyEA/ZnyONJIyUEdSOuK2juKir9pezanhNM3VhZWwrjYkMrLbrKv3kKHI8qsNkY8NZIKA4gZ+eYBz8+/ROBGQKq2puyKx3uYqXbFqtctWVK4BxNLPmU9Pl9K5ZqXs41bY18Zti5sdO5fhfeD5p/EPpXdpz1+0/piK3aIy9RSGVcLxlvhp5xvfcHGCrkN6QaqtzNgi3a/qNhTIX3fdXBQQpC9/CTy6E+1beC2vjoGjdIkZdAan+rwsKeOWRveF5bTxB4trSpCxzSoYI+VbPAUp3GK9VOW/T17iiS5Gt1zZVydKUOg+yt6gZvZvomYok2YMH/AMB1aP0zithnS2EmpIyPCj+imGLB1C85prIEknFd6HY/o/8AGEXBPtJ/2rK12UaNZcCjHmO46LknH6YqZ3SnB8A70/8AUpxTFwJSQ2niVsK2LdZ7tfHe7tNulS1Z/umyQPc8hXoxnRmkogSY9hh8Q5KdT3h/9Wa32r1p6DMYtBu1vZlvL7tqIl1IWVeQSKqSdKd4EQREnv8A0F/NMOKy7IXK7D2PXOQwl+/y24LfVhkhx0+mfwj9al+13RjWr+yaXpZC1AlhKYzrhyUOIwW1E+4GfQmrdO1DdRrFFihaXnOQ0/8AaLq6oNsoynI4Ad19AcVitNjurSpsi93tdxXIVltkNBtqOBnAQOflknyrIdtLFGVmKmeAW05oHj3XXPtG1FvuNPcfBfM1yFMhSpEC5R1x5cZxTL7CxuhYOCDXf9F/FfqHR+hoWm7hpuLekwWksR5KpKmF92kYSlQ4VBWBgZ22FXjt57EP+lDp1DpoNxb8hPCsK8LcxI5JWeih0V8j6eRrhAuVluq7Xf7fJts5v8TElBSfcHkR6javZMLPs3pPhWjENDiMy0kgg91EGvorZY+LFsAeM16nZ+M+aGvF2fMD+G5qH/51jc+M+alXEjs9jn3uSif/AK68sqWAMAg+1MKwkZWQB60o6E7E16j+Z39SPuEH4fmu89o/xSah15oqTpaFp6LZIs1PBLdRIU+443zKBlKQkHqdzjauIW+0XG/X6FY7MyXp810NMoHTPNR8kgZJPkKxWm0XrU94RadMWuRc5qz+BlOQgealckj1NeyOwfsVZ0NHVdLuW5moJKOB2QkZRHR/ht5/VXX2pmNxmzujOEdHhWgOOYaDdk8TZJr+wTZHx4Vhaxdd7NNOR9K9n9r0/FH3UGOlkKIxxkbqUfUqJPzq51rx2Aw0EpGKz9M14LipnTyuldqTawnGzadSUZpOtV6TUUZo60Y3pUqM0UUUIRS0YOM42pPzYoSINLnAp5bUE8RG1a/Flzh3NAzSjNOCeIHNYnYUSW0WJsVmQyebbyAtJ+RrYSg5xTiOEb7UocQcklqOh2W0WmFIiWe3sQG5CipwRhwZURjI8jjyqv23RUm1XZiRH1dqB5hpXEqLKkB5Dg8jkZxVsJyc08YAzU7cVKwO7V72t536pweQoa92i/T5IeterJFrZDYSY7cVtwE7+LKt96xm1XR/Sn9lSNQzftZGFXFhCG3fxZ2GMDbap5od4SKYpJQ6EkHemtxLwA3LLPQfOrPmgOOir2m9LJsM16Uu9Xi5POpCVKnyS4AAc7JwAD61JRNP6ftklyXb7NCjyXFlxT6WhxlROSeI71IkcJOTTT4jilkxMsji5ztdUFxcbKD94nKtzS4HDjFOCFBOSDTFE8WBvUGqatWZCalJwtINUfV3Z7ZNSwRDvNniXFgfhRIaCin+E80/I10HJxg0JQFHcVaw+Llw7g5hqk9ry3NeYLn8LOgpUorjxrrABP4Y0slI9gsKrLb/AIWuzyK+lT8O53DB/DKlnhPuEBNemlx2+LdApncthWyRW5/ivaJbu9a71Km+8vIq1RdL9n9n01DTDs9riW+MP7qO0EA+pxzPqauseE1HQAhIBraAHCNqTesLEYuSd2882VCXFyOlFGKKrJqOtHSjpmj+dCEdaWkooQlpemaKKEi8fdrHaLrK0f8AEE0vZLdfZke1sO2+P9gQ6oMOpfP3neIBwonjO55YHlXsADM0pycCiiuh21G1uHwhaKuMKR/wjwXDuzyXMc+OrtWhOzJDsduBB4GVuEoR4Eck8hzPLzNRfxYyZdtZ7NjBmyY5c1dGC+6cKOIY5HGM86KKswgftSAfwM/60N+IeH5K7fEdeLrY/hj1bdLLcZNvnMttd3JiuFtxGX20nChuMgkbedec3rzrHs4132VXC1doGqrkjUrsZFxh3id9qYWlzu+IJQQMftDg5yMDeiitLo5DG/Zz95oOb+H8AUkQG79cl7iQwj7PnJzjNY30BMbjBOcZoorgRqqw1XmjXNjZ1/8AHjYNE6hn3I2OJp03JqJFlrYAfDivHlJG+w+grV+IfRsbQXw56qm2a+X5167aojTHlTJqnO7UV/hbwBwp9N+Q32FFFd5hXuE2DjB7NMy4fFyVhurQvS8bLtvYUtRJ7tG/nsK2GB48c8HFFFcK7ioSvCsl3Vd+tnatrB7tH1pDm6evEpEFmHdFNsBKSpSQpBB2GAMAjarNoXWWo9Y9snw/Xu/XN5+ZMtVxEpSCUJfKFPIClJGxUQhOdtzRRXqOOhjGHJDRYa7h/lFWXAV9cl7FlNhv8JPuaysNpAG554ooryw/CFT/AHVxjsc1rqfVWvu1WBfrquXGsuoTDt7ZQhIYaHGOAcIGR4RzzXYu6T9h7zJzRRWptdjY8SWsFCm6f6QpHZFNT+EUHYUUVmpOKOlJRRQlR0zR6UUUJEdcUdaKKEL/2Q==',
);

// KidzShorts OTP API (Cloudflare Worker)
const String otpApiBaseUrl = 'https://cloudflare-otp.kidzshortsapp.workers.dev';
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://192.168.31.92:5001/kidzshorts/asia-south1/api',
);

const MethodChannel kidsModeChannel = MethodChannel(
  'com.kidzshorts.app/kids_mode',
);

final RouteObserver<ModalRoute<dynamic>> kidzRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();

final GlobalKey<NavigatorState> kidzNavigatorKey = GlobalKey<NavigatorState>();

const Color primaryColor = Color(0xFF7551E8);
const Color darkColor = Color(0xFF302052);
const Color backgroundColor = Color(0xFFF7F5FF);
const Color pinkColor = Color(0xFFFF8EB7);
const Color purpleLight = Color(0xFFECE6FF);

String createPinHash(String uid, String pin) {
  return sha256.convert(utf8.encode('${uid}_$pin')).toString();
}

DocumentReference<Map<String, dynamic>> parentSettingsRef(String uid) {
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('settings')
      .doc('parent');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  runApp(const KidzShortsApp());
}

class KidzShortsApp extends StatelessWidget {
  const KidzShortsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: kidzNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'KidzShorts',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: darkColor,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: darkColor,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFFFCFF),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: Color(0xFFECE5FA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: Color(0xFFECE5FA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: primaryColor, width: 1.7),
          ),
        ),
      ),
      navigatorObservers: [kidzRouteObserver],
      home: const StartupAccessibilityGate(child: AuthGate()),
    );
  }
}

// ============================================================
// STARTUP ACCESSIBILITY PERMISSION GATE
// ============================================================

class StartupAccessibilityGate extends StatefulWidget {
  final Widget child;

  const StartupAccessibilityGate({super.key, required this.child});

  @override
  State<StartupAccessibilityGate> createState() =>
      _StartupAccessibilityGateState();
}

class _StartupAccessibilityGateState extends State<StartupAccessibilityGate>
    with WidgetsBindingObserver {
  bool _promptShown = false;
  bool _checkingPermission = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAccessibilityPermission(showPrompt: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // When the user returns from Android Settings, activate protection
      // automatically if the Accessibility Service was enabled.
      _checkAccessibilityPermission(showPrompt: false);
    }
  }

  Future<void> _checkAccessibilityPermission({required bool showPrompt}) async {
    if (_checkingPermission) return;
    _checkingPermission = true;

    try {
      final serviceEnabled =
          await kidsModeChannel.invokeMethod<bool>('isAccessibilityEnabled') ??
          false;

      await kidsModeChannel.invokeMethod<void>('setProtectionEnabled', {
        'enabled': serviceEnabled,
      });

      if (serviceEnabled || !showPrompt || !mounted || _promptShown) {
        return;
      }

      _promptShown = true;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Enable Kids Mode Protection'),
            content: const Text(
              'For better Kids Mode protection, enable the KidzShorts '
              'Accessibility Service in Android Settings. This helps bring '
              'KidzShorts back if Home or another app is opened. '
              'This permission is used only for Kids Mode protection.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Later'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    await kidsModeChannel.invokeMethod<void>(
                      'openAccessibilitySettings',
                    );
                  } catch (e) {
                    debugPrint('OPEN ACCESSIBILITY SETTINGS ERROR: $e');
                  }
                },
                child: const Text('Enable Now'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      debugPrint('STARTUP ACCESSIBILITY CHECK ERROR: $e');
    } finally {
      _checkingPermission = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// ============================================================
// COMMON UI HELPERS
// ============================================================

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

Widget sectionHeading(String title, String subtitle, IconData icon) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: purpleLight,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: primaryColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: darkColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget premiumCard({required Widget child, EdgeInsets? padding}) {
  return AnimatedContainer(
    duration: const Duration(milliseconds: 240),
    curve: Curves.easeOutCubic,
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(19),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, Color(0xFFFFFDFF)],
      ),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: const Color(0xFFEFE9FA)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF493477).withValues(alpha: 0.075),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: child,
  );
}

Widget primaryButton({
  required String label,
  required VoidCallback? onPressed,
  IconData icon = Icons.arrow_forward_rounded,
  bool loading = false,
}) {
  return SizedBox(
    width: double.infinity,
    height: 57,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7551E8), Color(0xFF9C73F4)],
        ),
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.28),
            blurRadius: 17,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: loading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Icon(icon),
        label: Text(
          loading ? 'Please wait...' : label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    ),
  );
}

IconData _avatarIcon(int index) {
  const avatars = [
    Icons.child_care,
    Icons.face,
    Icons.face_3,
    Icons.face_4,
    Icons.boy,
    Icons.girl,
  ];

  if (index < 0 || index >= avatars.length) return avatars.first;
  return avatars[index];
}

// ============================================================
// AUTH GATE
// ============================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        return PremiumAccessGate(user: user);
      },
    );
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F3FF),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.82, end: 1),
              duration: const Duration(milliseconds: 850),
              curve: Curves.elasticOut,
              builder: (context, value, child) =>
                  Transform.scale(scale: value, child: child),
              child: Container(
                height: 88,
                width: 88,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7551E8), Color(0xFFFF91BD)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.22),
                      blurRadius: 22,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 58,
                ),
              ),
            ),
            const SizedBox(height: 17),
            const Text(
              'KidzShorts',
              style: TextStyle(
                color: darkColor,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(
              width: 110,
              child: LinearProgressIndicator(
                minHeight: 5,
                borderRadius: BorderRadius.all(Radius.circular(9)),
                color: pinkColor,
                backgroundColor: Color(0xFFE9E1FA),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Getting the fun ready...',
              style: TextStyle(
                color: Colors.black45,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PremiumAccessGate extends StatefulWidget {
  final User user;

  const PremiumAccessGate({super.key, required this.user});

  @override
  State<PremiumAccessGate> createState() => _PremiumAccessGateState();
}

class _PremiumAccessGateState extends State<PremiumAccessGate> {
  late final Razorpay _razorpay;

  bool _checking = true;
  bool _active = false;
  bool _busy = false;
  String? _error;
  String? _subscriptionId;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _checkStatus();
  }

  Future<Map<String, dynamic>> _workerPost(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    String? token = await widget.user.getIdToken(true);

    if (token == null || token.isEmpty) {
      throw Exception('Firebase authentication token unavailable.');
    }

    final response = await http.post(
      Uri.parse('$otpApiBaseUrl$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );

    final decoded = jsonDecode(response.body);

    if (decoded is! Map) {
      throw Exception('Invalid response from subscription server.');
    }

    final data = Map<String, dynamic>.from(decoded);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['success'] != true) {
      throw Exception(
        data['error']?.toString() ?? 'Subscription request failed.',
      );
    }

    return data;
  }

  Future<void> _checkStatus() async {
    if (!mounted) return;

    setState(() {
      _checking = true;
      _error = null;
    });

    try {
      final data = await _workerPost('/premium/status', {});

      if (!mounted) return;

      setState(() {
        _active = data['premiumActive'] == true;
        _checking = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _checking = false;
        _active = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _startCheckout() async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final data = await _workerPost('/premium/subscription/create', {});

      final subscriptionId = data['subscriptionId']?.toString();
      final keyId = data['keyId']?.toString();

      if (subscriptionId == null ||
          subscriptionId.isEmpty ||
          keyId == null ||
          keyId.isEmpty) {
        throw Exception('Subscription details are incomplete.');
      }

      _subscriptionId = subscriptionId;

      _razorpay.open({
        'key': keyId,
        'subscription_id': subscriptionId,
        'name': 'KidzShorts',
        'description': 'KidzShorts Premium',
        'prefill': {'email': widget.user.email ?? ''},
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  void _handlePaymentError(dynamic response) {
    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = 'Payment was not completed. Please try again.';
    });
  }

  Future<void> _handlePaymentSuccess(dynamic response) async {
    final paymentId = response.paymentId?.toString();
    final signature = response.signature?.toString();
    final subscriptionId = _subscriptionId;

    if (paymentId == null ||
        paymentId.isEmpty ||
        signature == null ||
        signature.isEmpty ||
        subscriptionId == null) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = 'Payment verification details are incomplete.';
      });
      return;
    }

    try {
      final verification = await _workerPost('/premium/subscription/verify', {
        'subscriptionId': subscriptionId,
        'paymentId': paymentId,
        'signature': signature,
      });

      if (verification['premiumActive'] == true) {
        if (!mounted) return;

        setState(() {
          _active = true;
          _busy = false;
          _error = null;
        });
        return;
      }

      // Wait for Razorpay webhook/backend to activate the subscription.
      for (int attempt = 0; attempt < 8; attempt++) {
        await Future.delayed(const Duration(seconds: 3));

        final status = await _workerPost('/premium/status', {});

        if (status['premiumActive'] == true) {
          if (!mounted) return;

          setState(() {
            _active = true;
            _busy = false;
            _error = null;
          });
          return;
        }
      }

      throw Exception(
        'Payment received, but Premium activation is still pending. '
        'Please retry status verification.',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _active = false;
        _error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const LoadingScreen();
    }

    if (_active) {
      return UserSettingsGate(user: widget.user);
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF7F3FF),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 52,
                  color: Color(0xFF6D28D9),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Premium verification required',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _checkStatus,
                  child: const Text('Retry Verification'),
                ),
                TextButton(
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  child: const Text('Logout'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: Stack(
        children: [
          PremiumSubscriptionScreen(
            mandatory: true,
            onBuyPressed: _startCheckout,
            onLogoutPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
          if (_busy)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black38,
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}

class UserSettingsGate extends StatelessWidget {
  final User user;

  const UserSettingsGate({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: parentSettingsRef(user.uid).get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: backgroundColor,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 55,
                    color: primaryColor,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Settings could not be loaded. Please try again.',
                    maxLines: 2,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .9),
                      fontSize: 11,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => UserSettingsGate(user: user),
                        ),
                      );
                    },
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data?.data();

        final childName = (data?['childName'] ?? '').toString().trim();
        final hasChildProfile =
            childName.isNotEmpty && data?['birthDate'] != null;
        final hasParentPin = (data?['parentPinHash'] ?? '')
            .toString()
            .isNotEmpty;
        final setupComplete =
            data?['setupCompleted'] == true && hasChildProfile && hasParentPin;

        if (!setupComplete) {
          return ParentDashboard(isInitialSetup: true, initialSettings: data);
        }

        return KidsHomeScreen(
          language: data?['language'] ?? 'Marathi',
          languages: List<String>.from(
            data?['languages'] ?? [data?['language'] ?? 'Marathi'],
          ),
          categories: List<String>.from(
            data?['categories'] ?? ['Rhymes', 'Education'],
          ),
          activeChildId: data?['activeChildId']?.toString(),
          userId: user.uid,
        );
      },
    );
  }
}

// ============================================================
// LOGIN SCREEN
// ============================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isGoogleLoading = false;

  Future<void> signInWithGoogle() async {
    if (isGoogleLoading) return;

    setState(() => isGoogleLoading = true);

    try {
      final googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();

      final googleUser = await googleSignIn.authenticate();
      final googleAuth = googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showAppMessage(context, e.message ?? 'Google sign-in failed.');
      }
    } catch (e) {
      final error = e.toString();
      if (mounted && !error.toLowerCase().contains('canceled')) {
        showAppMessage(context, error.replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6846D9), Color(0xFF9875F2), Color(0xFFFFC5DF)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const SizedBox(height: 28),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.72, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) =>
                      Transform.scale(scale: value, child: child),
                  child: Container(
                    height: 108,
                    width: 108,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(35),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.75),
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: darkColor.withValues(alpha: 0.2),
                          blurRadius: 26,
                          offset: const Offset(0, 11),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_circle_fill_rounded,
                      color: primaryColor,
                      size: 76,
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                const Text(
                  'KidzShorts',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const Text(
                  'Little Smiles, Safe Entertainment!',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 35),
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: darkColor.withValues(alpha: 0.12),
                        blurRadius: 25,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Welcome Back!',
                        style: TextStyle(
                          color: darkColor,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'A little world of learning, fun and smiles.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: OutlinedButton.icon(
                          onPressed: isGoogleLoading ? null : signInWithGoogle,
                          icon: const Icon(
                            Icons.g_mobiledata,
                            size: 32,
                            color: Color(0xFF4285F4),
                          ),
                          label: Text(
                            isGoogleLoading
                                ? 'Connecting...'
                                : 'Continue with Google',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: darkColor,
                            side: const BorderSide(color: Color(0xFFE4DDF4)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      primaryButton(
                        label: 'Continue with Email',
                        icon: Icons.email_rounded,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EmailAuthScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: const Text('Forgot Password?'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ForgotEmailScreen(),
                                ),
                              );
                            },
                            child: const Text('Forgot Email?'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'NEW TO KIDZSHORTS?',
                              style: TextStyle(
                                color: primaryColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const EmailAuthScreen(createAccount: true),
                              ),
                            );
                          },
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: const Text(
                            'Create Account',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryColor,
                            side: const BorderSide(
                              color: primaryColor,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            color: primaryColor,
                          ),
                          SizedBox(width: 9),
                          Text(
                            'A safer little screen for little smiles',
                            style: TextStyle(
                              color: darkColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                const Text(
                  'MADE FOR LITTLE EXPLORERS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// EMAIL LOGIN / SIGNUP
// ============================================================

class EmailAuthScreen extends StatefulWidget {
  final bool createAccount;

  const EmailAuthScreen({super.key, this.createAccount = false});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();
  final mobileController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final otpController = TextEditingController();

  String? otpChallengeId;
  String? otpVerificationToken;
  bool otpSent = false;
  bool otpVerified = false;

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool isLoading = false;
  bool verificationEmailSent = false;
  bool emailVerified = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    mobileController.dispose();
    confirmPasswordController.dispose();
    otpController.dispose();
    super.dispose();
  }

  String getFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'invalid-credential':
      case 'wrong-password':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password must contain at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }

  Future<void> sendOtp() async {
    final email = emailController.text.trim().toLowerCase();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showAppMessage(context, 'Please enter a valid email address.');
      return;
    }
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$otpApiBaseUrl/otp/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        if (!mounted) return;
        setState(() {
          otpChallengeId = data['challengeId']?.toString();
          otpVerificationToken = null;
          otpSent = otpChallengeId != null;
          otpVerified = false;
          otpController.clear();
        });
        showAppMessage(
          context,
          'OTP sent to your email. Please check your inbox.',
        );
      } else {
        if (mounted) {
          showAppMessage(
            context,
            data['error']?.toString() ??
                'Could not send OTP. Please try again.',
          );
        }
      }
    } catch (e) {
      debugPrint('OTP SEND ERROR: $e');
      if (mounted) {
        showAppMessage(
          context,
          'Could not send OTP. Check your internet and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> verifyOtp() async {
    final email = emailController.text.trim().toLowerCase();
    final otp = otpController.text.trim();

    if (otpChallengeId == null ||
        otp.length != 6 ||
        !RegExp(r'^\d{6}$').hasMatch(otp)) {
      showAppMessage(context, 'Please enter the valid 6-digit OTP.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$otpApiBaseUrl/otp/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'challengeId': otpChallengeId,
          'otp': otp,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        if (!mounted) return;
        setState(() {
          otpVerificationToken = data['verificationToken']?.toString();
          otpVerified =
              otpVerificationToken != null && otpVerificationToken!.isNotEmpty;
        });

        if (otpVerified) {
          showAppMessage(context, 'Email Verified successfully!');
        } else {
          showAppMessage(
            context,
            'Verification response invalid. Please try again.',
          );
        }
      } else {
        if (mounted) {
          showAppMessage(
            context,
            data['error']?.toString() ?? 'OTP verification failed.',
          );
        }
      }
    } catch (e) {
      debugPrint('OTP VERIFY ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Could not verify OTP. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> sendVerificationEmail() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        !email.contains('@') ||
        password.length < 6) {
      showAppMessage(
        context,
        'Please enter your name, valid email and password (at least 6 characters).',
      );
      return;
    }

    setState(() => isLoading = true);
    try {
      final auth = FirebaseAuth.instance;
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('Account creation failed.');
      await user.updateDisplayName(name);
      await user.sendEmailVerification();
      await auth.signOut();
      if (!mounted) return;
      setState(() {
        verificationEmailSent = true;
        emailVerified = false;
      });
      showAppMessage(
        context,
        'Verification email sent. Please check your inbox and spam folder.',
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppMessage(context, getFirebaseError(e));
    } catch (e) {
      debugPrint('EMAIL VERIFICATION ERROR: $e');
      if (mounted)
        showAppMessage(
          context,
          'Could not send verification email. Please try again.',
        );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> checkEmailVerification() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (!verificationEmailSent || email.isEmpty || password.isEmpty) return;

    setState(() => isLoading = true);
    try {
      final auth = FirebaseAuth.instance;
      final credential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.reload();
      final verified = auth.currentUser?.emailVerified == true;
      if (!verified) {
        await auth.signOut();
        if (mounted)
          showAppMessage(
            context,
            'Email is not verified yet. Please open the link sent to your inbox.',
          );
        return;
      }
      if (!mounted) return;
      setState(() => emailVerified = true);
      showAppMessage(context, 'Email Verified successfully!');
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppMessage(context, getFirebaseError(e));
    } catch (e) {
      debugPrint('EMAIL CHECK ERROR: $e');
      if (mounted)
        showAppMessage(
          context,
          'Could not check email verification. Please try again.',
        );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> authenticate() async {
    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text;
    final isSignup = widget.createAccount;

    if (isSignup && nameController.text.trim().isEmpty) {
      showAppMessage(context, 'Please enter your name.');
      return;
    }

    final mobile = mobileController.text.trim();
    if (isSignup && !RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile)) {
      showAppMessage(context, 'Please enter a valid 10-digit mobile number.');
      return;
    }

    if (isSignup && password != confirmPasswordController.text) {
      showAppMessage(context, 'Passwords do not match.');
      return;
    }

    if (email.isEmpty || !email.contains('@')) {
      showAppMessage(context, 'Please enter a valid email address.');
      return;
    }

    if (password.length < 6) {
      showAppMessage(context, 'Password must contain at least 6 characters.');
      return;
    }

    if (isSignup && (!otpVerified || otpVerificationToken == null)) {
      showAppMessage(context, 'Please verify your email with OTP first.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final auth = FirebaseAuth.instance;

      if (isSignup) {
        final response = await http.post(
          Uri.parse('$otpApiBaseUrl/account/create'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email,
            'password': password,
            'displayName': nameController.text.trim(),
            'mobileNumber': '+91$mobile',
            'verificationToken': otpVerificationToken,
          }),
        );

        final data = jsonDecode(response.body);

        if (response.statusCode < 200 ||
            response.statusCode >= 300 ||
            data['success'] != true) {
          throw Exception(
            data['error']?.toString() ?? 'Could not create account.',
          );
        }
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: password);
      }

      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppMessage(context, getFirebaseError(e));
    } catch (e) {
      debugPrint('AUTH ERROR: $e');
      if (mounted) {
        showAppMessage(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  InputDecoration inputDecoration(
    String label,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: primaryColor),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF8F6FF),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFFECE6FA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSignup = widget.createAccount;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(title: Text(isSignup ? 'Create Account' : 'Email Login')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(23),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 18),
              Center(
                child: Container(
                  height: 90,
                  width: 90,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [primaryColor, Color(0xFFAD8AF8)],
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Icon(
                    isSignup ? Icons.rocket_launch_rounded : Icons.lock_rounded,
                    size: 46,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 23),
              Center(
                child: Text(
                  isSignup ? 'Join the Fun!' : 'Welcome Back!',
                  style: const TextStyle(
                    color: darkColor,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Center(
                child: Text(
                  isSignup
                      ? 'Create your family account'
                      : 'Sign in to your family account',
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
              const SizedBox(height: 35),
              if (isSignup) ...[
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: inputDecoration(
                    'Your Name',
                    Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(height: 17),
                TextField(
                  controller: mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (value) => setState(() {}),
                  decoration: inputDecoration(
                    'Mobile Number (10 digits)',
                    Icons.phone_android_rounded,
                  ),
                ),
                const SizedBox(height: 17),
              ],
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                onChanged: (value) {
                  setState(() {
                    otpSent = false;
                    otpVerified = false;
                    otpChallengeId = null;
                    otpVerificationToken = null;
                    otpController.clear();
                  });
                },
                decoration: inputDecoration(
                  'Email Address',
                  Icons.email_outlined,
                ),
              ),
              const SizedBox(height: 17),
              if (isSignup) ...[
                if (otpVerified)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.verified_rounded, color: Colors.green),
                        SizedBox(width: 10),
                        Text(
                          'Email Verified âœ“',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed:
                          isLoading ||
                              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(emailController.text.trim())
                          ? null
                          : sendOtp,
                      icon: const Icon(Icons.email_outlined),
                      label: Text(otpSent ? 'Resend OTP' : 'Send OTP'),
                    ),
                  ),
                  if (otpSent) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDecoration(
                        'Enter 6-digit OTP',
                        Icons.pin_outlined,
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: isLoading ? null : verifyOtp,
                        icon: const Icon(Icons.verified_user_outlined),
                        label: const Text('Verify OTP'),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 17),
              ],
              TextField(
                controller: passwordController,
                onChanged: (value) => setState(() {}),
                obscureText: obscurePassword,
                autofillHints: [
                  isSignup ? AutofillHints.newPassword : AutofillHints.password,
                ],
                decoration: inputDecoration(
                  'Password',
                  Icons.lock_outline_rounded,
                  suffix: IconButton(
                    onPressed: () {
                      setState(() => obscurePassword = !obscurePassword);
                    },
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (isSignup) ...[
                const SizedBox(height: 17),
                TextField(
                  controller: confirmPasswordController,
                  onChanged: (value) => setState(() {}),
                  obscureText: obscureConfirmPassword,
                  decoration: inputDecoration(
                    'Re-enter Password',
                    Icons.lock_outline_rounded,
                    suffix: IconButton(
                      onPressed: () {
                        setState(
                          () =>
                              obscureConfirmPassword = !obscureConfirmPassword,
                        );
                      },
                      icon: Icon(
                        obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              primaryButton(
                label: isSignup ? 'Create My Account' : 'Login Securely',
                icon: isSignup
                    ? Icons.person_add_alt_1_rounded
                    : Icons.login_rounded,
                loading: isLoading,
                onPressed:
                    isLoading ||
                        (isSignup &&
                            (nameController.text.trim().isEmpty ||
                                !RegExp(r'^[6-9][0-9]{9}$')
                                    .hasMatch(mobileController.text.trim()) ||
                                passwordController.text.length < 6 ||
                                passwordController.text !=
                                    confirmPasswordController.text ||
                                !otpVerified ||
                                otpVerificationToken == null))
                    ? null
                    : authenticate,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PARENT PIN LOGIN
// ============================================================

class ParentLoginScreen extends StatefulWidget {
  const ParentLoginScreen({super.key});

  @override
  State<ParentLoginScreen> createState() => _ParentLoginScreenState();
}

class _ParentLoginScreenState extends State<ParentLoginScreen> {
  final pinController = TextEditingController();
  bool isLoading = false;

  @override
  void dispose() {
    pinController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final pin = pinController.text.trim();

    if (pin.length != 4) {
      showAppMessage(context, 'Please enter a 4-digit PIN.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showAppMessage(context, 'Please login again.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final doc = await parentSettingsRef(user.uid).get();
      final data = doc.data();

      if (data == null || data['parentPinHash'] == null) {
        if (mounted) showAppMessage(context, 'Parent PIN is not configured.');
        return;
      }

      if (createPinHash(user.uid, pin) != data['parentPinHash']) {
        if (mounted) showAppMessage(context, 'Incorrect PIN. Try again.');
        pinController.clear();
        return;
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ParentDashboard(initialSettings: data),
        ),
      );
    } catch (e) {
      debugPrint('PIN ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Unable to verify PIN. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> forgotPin() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPinScreen()),
    );

    if (result == true && mounted) {
      pinController.clear();
      showAppMessage(context, 'Parent PIN reset successfully.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6040CC), Color(0xFF9D7CF0), Color(0xFFE8B9E7)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 8,
                left: 12,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  tooltip: 'Back to Kids Home',
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(23),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(27),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: darkColor.withValues(alpha: 0.16),
                          blurRadius: 25,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 86,
                          width: 86,
                          decoration: const BoxDecoration(
                            color: purpleLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            size: 48,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Parent Zone',
                          style: TextStyle(
                            fontSize: 29,
                            color: darkColor,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'This space is just for parents.\nEnter your secret PIN to continue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54, height: 1.5),
                        ),
                        const SizedBox(height: 30),
                        TextField(
                          controller: pinController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          maxLength: 4,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 30,
                            letterSpacing: 17,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Enter PIN',
                            hintStyle: const TextStyle(
                              letterSpacing: 12,
                              color: Colors.black26,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF8F6FF),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(
                                color: Color(0xFFE8E0FA),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(
                                color: primaryColor,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 25),
                        primaryButton(
                          label: 'Unlock Parent Zone',
                          icon: Icons.lock_open_rounded,
                          loading: isLoading,
                          onPressed: isLoading ? null : login,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: isLoading ? null : forgotPin,
                          child: const Text(
                            'Forgot PIN?',
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              color: primaryColor,
                              size: 18,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Parent access protected',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final newPinController = TextEditingController();
  final confirmPinController = TextEditingController();
  final otpController = TextEditingController();

  bool isSaving = false;
  bool _isOpeningPremium = false;
  bool isOtpMethod = false;
  String? otpChallengeId;
  String? otpVerificationToken;
  bool otpVerified = false;

  InputDecoration inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF7652D6)),
      filled: true,
      fillColor: const Color(0xFFF6F3FF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5DDF8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF7652D6), width: 1.5),
      ),
    );
  }

  Future<void> resetPin() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      showAppMessage(context, 'Please login again.');
      return;
    }

    final email = emailController.text.trim();
    final password = passwordController.text;
    final newPin = newPinController.text.trim();
    final confirmPin = confirmPinController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showAppMessage(context, 'Enter email and password.');
      return;
    }

    if (email.toLowerCase() != user.email!.trim().toLowerCase()) {
      showAppMessage(context, 'Email does not match the signed-in account.');
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
      showAppMessage(context, 'Enter a valid 4-digit PIN.');
      return;
    }

    if (newPin != confirmPin) {
      showAppMessage(context, 'PINs do not match.');
      return;
    }

    setState(() => isSaving = true);

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );

      await user.reauthenticateWithCredential(credential);

      await parentSettingsRef(user.uid).set({
        'parentPinHash': createPinHash(user.uid, newPin),
      }, SetOptions(merge: true));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('FORGOT PIN AUTH ERROR: ${e.code}');
      if (mounted) {
        showAppMessage(
          context,
          'Account verification failed. Check your email and password.',
        );
      }
    } catch (e) {
      debugPrint('FORGOT PIN ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Unable to reset PIN. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> sendForgotPinOtp() async {
    final user = FirebaseAuth.instance.currentUser;
    final email = emailController.text.trim().toLowerCase();

    if (user == null || user.email == null) {
      showAppMessage(context, 'Please login again.');
      return;
    }

    if (email.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showAppMessage(context, 'Please enter a valid email address.');
      return;
    }

    if (email != user.email!.trim().toLowerCase()) {
      showAppMessage(context, 'Email does not match the signed-in account.');
      return;
    }

    setState(() {
      isSaving = true;
      otpChallengeId = null;
      otpVerificationToken = null;
      otpVerified = false;
      otpController.clear();
      newPinController.clear();
      confirmPinController.clear();
    });

    try {
      final response = await http.post(
        Uri.parse('$otpApiBaseUrl/otp/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final challengeId = data['challengeId']?.toString();
        if (!mounted) return;

        setState(() {
          otpChallengeId = challengeId;
        });

        if (challengeId != null && challengeId.isNotEmpty) {
          showAppMessage(
            context,
            'OTP sent to your email. Please check your inbox.',
          );
        } else {
          showAppMessage(context, 'Could not send OTP. Please try again.');
        }
      } else if (mounted) {
        showAppMessage(
          context,
          data['error']?.toString() ?? 'Could not send OTP. Please try again.',
        );
      }
    } catch (e) {
      debugPrint('FORGOT PIN OTP SEND ERROR: $e');
      if (mounted) {
        showAppMessage(
          context,
          'Could not send OTP. Check your internet and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> verifyForgotPinOtp() async {
    final user = FirebaseAuth.instance.currentUser;
    final email = emailController.text.trim().toLowerCase();
    final otp = otpController.text.trim();

    if (user == null || user.email == null) {
      showAppMessage(context, 'Please login again.');
      return;
    }

    if (email != user.email!.trim().toLowerCase()) {
      showAppMessage(context, 'Email does not match the signed-in account.');
      return;
    }

    if (otpChallengeId == null ||
        otp.length != 6 ||
        !RegExp(r'^\d{6}$').hasMatch(otp)) {
      showAppMessage(context, 'Please enter the valid 6-digit OTP.');
      return;
    }

    setState(() => isSaving = true);

    try {
      final response = await http.post(
        Uri.parse('$otpApiBaseUrl/otp/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'challengeId': otpChallengeId,
          'otp': otp,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final token = data['verificationToken']?.toString();

        if (!mounted) return;
        setState(() {
          otpVerificationToken = token;
          otpVerified = token != null && token.isNotEmpty;
        });

        if (otpVerified) {
          showAppMessage(context, 'OTP Verified successfully!');
        } else {
          showAppMessage(
            context,
            'Verification response invalid. Please try again.',
          );
        }
      } else if (mounted) {
        if (response.statusCode == 400) {
          showAppMessage(
            context,
            'Incorrect OTP. Please enter the correct OTP.',
          );
        } else {
          showAppMessage(
            context,
            data['error']?.toString() ?? 'OTP verification failed.',
          );
        }
      }
    } catch (e) {
      debugPrint('FORGOT PIN OTP VERIFY ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Could not verify OTP. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> resetPinWithOtp() async {
    if (!otpVerified ||
        otpVerificationToken == null ||
        otpVerificationToken!.isEmpty) {
      showAppMessage(context, 'Please verify your OTP first.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      showAppMessage(context, 'Please login again.');
      return;
    }

    final email = emailController.text.trim();
    final newPin = newPinController.text.trim();
    final confirmPin = confirmPinController.text.trim();

    if (email.toLowerCase() != user.email!.trim().toLowerCase()) {
      showAppMessage(context, 'Email does not match the signed-in account.');
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
      showAppMessage(context, 'Enter a valid 4-digit PIN.');
      return;
    }

    if (newPin != confirmPin) {
      showAppMessage(context, 'PINs do not match.');
      return;
    }

    setState(() => isSaving = true);

    try {
      await parentSettingsRef(user.uid).set({
        'parentPinHash': createPinHash(user.uid, newPin),
      }, SetOptions(merge: true));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('FORGOT PIN OTP RESET ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Unable to reset PIN. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    newPinController.dispose();
    confirmPinController.dispose();
    otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: purpleLight,
      appBar: AppBar(
        title: const Text('Reset Parent PIN'),
        backgroundColor: Colors.white,
        foregroundColor: darkColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(23),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: darkColor.withValues(alpha: 0.12),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 68,
                      width: 68,
                      decoration: const BoxDecoration(
                        color: purpleLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_reset_rounded,
                        color: primaryColor,
                        size: 38,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Reset Your Parent PIN',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: darkColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Verify your signed-in account and create a new 4-digit PIN.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              setState(() {
                                isOtpMethod = false;
                                otpChallengeId = null;
                                otpVerificationToken = null;
                                otpVerified = false;
                                emailController.clear();
                                passwordController.clear();
                                otpController.clear();
                                newPinController.clear();
                                confirmPinController.clear();
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: !isOtpMethod
                                    ? purpleLight
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: !isOtpMethod
                                      ? primaryColor
                                      : Colors.black12,
                                  width: !isOtpMethod ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    color: !isOtpMethod
                                        ? primaryColor
                                        : Colors.black54,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Reset with Password',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              setState(() {
                                isOtpMethod = true;
                                otpChallengeId = null;
                                otpVerificationToken = null;
                                otpVerified = false;
                                emailController.clear();
                                passwordController.clear();
                                otpController.clear();
                                newPinController.clear();
                                confirmPinController.clear();
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isOtpMethod ? purpleLight : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isOtpMethod
                                      ? primaryColor
                                      : Colors.black12,
                                  width: isOtpMethod ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.sms_outlined,
                                    color: isOtpMethod
                                        ? primaryColor
                                        : Colors.black54,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Reset with OTP',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      onChanged: (value) {
                        if (isOtpMethod &&
                            (otpChallengeId != null || otpVerified)) {
                          setState(() {
                            otpChallengeId = null;
                            otpVerificationToken = null;
                            otpVerified = false;
                            otpController.clear();
                            newPinController.clear();
                            confirmPinController.clear();
                          });
                        }
                      },
                      decoration: inputDecoration(
                        'Registered Email',
                        Icons.email_outlined,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (!isOtpMethod)
                      TextField(
                        controller: passwordController,
                        obscureText: true,
                        textInputAction: TextInputAction.next,
                        decoration: inputDecoration(
                          'Account Password',
                          Icons.lock_outline_rounded,
                        ),
                      )
                    else ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: isSaving ? null : sendForgotPinOtp,
                          icon: const Icon(Icons.send_rounded),
                          label: const Text('Send OTP'),
                        ),
                      ),
                      if (otpChallengeId != null) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.done,
                          decoration: inputDecoration(
                            'Enter 6-digit OTP',
                            Icons.verified_user_outlined,
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isSaving ? null : verifyForgotPinOtp,
                            icon: const Icon(Icons.verified_outlined),
                            label: const Text('Verify OTP'),
                          ),
                        ),
                      ],
                      if (otpVerified) ...[
                        const SizedBox(height: 10),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle, color: Colors.green),
                            SizedBox(width: 8),
                            Text(
                              'OTP Verified',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                    if (!isOtpMethod || otpVerified) ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: newPinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 4,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textInputAction: TextInputAction.next,
                        decoration: inputDecoration(
                          'New 4-digit PIN',
                          Icons.pin_outlined,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: confirmPinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 4,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: inputDecoration(
                          'Confirm New PIN',
                          Icons.verified_user_outlined,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : isOtpMethod
                          ? resetPinWithOtp
                          : resetPin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(isSaving ? 'Please wait...' : 'Reset PIN'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: isSaving
                          ? null
                          : () => Navigator.pop(context, false),
                      child: const Text(
                        'Back to Parent Zone',
                        style: TextStyle(color: primaryColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PARENT DASHBOARD
// ============================================================
// PARENT DASHBOARD
// ============================================================

class ParentDashboard extends StatefulWidget {
  final bool isInitialSetup;
  final Map<String, dynamic>? initialSettings;

  const ParentDashboard({
    super.key,
    this.isInitialSetup = false,
    this.initialSettings,
  });

  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard>
    with WidgetsBindingObserver {
  String ageGroup = '2 - 4 Years';
  String language = 'Marathi';
  Set<String> selectedLanguages = {'Marathi'};
  String languageSearchQuery = '';
  bool showAllLanguages = false;
  double screenTime = 30;
  bool noScreenTimeLimit = false;
  bool _accessibilityEnabled = false;
  bool _securityExpanded = false;
  bool _appSettingsExpanded = false;

  String childName = '';
  DateTime? birthDate;
  int avatarIndex = 0;
  String? childPhotoPath;

  // Multiple child profiles (maximum 2)
  List<Map<String, dynamic>> children = [];
  String? activeChildId;
  String? expandedChildId;

  final pinController = TextEditingController();
  final confirmPinController = TextEditingController();
  final currentPinController = TextEditingController();
  final newPinController = TextEditingController();
  final reenterPinController = TextEditingController();

  bool isSaving = false;
  bool _isOpeningPremium = false;
  StateSetter? _activeSubPageSetState;

  void _refreshSubPage(VoidCallback action) {
    final pageSetState = _activeSubPageSetState;
    if (pageSetState != null) {
      pageSetState(action);
    } else if (mounted) {
      setState(action);
    }
  }

  Future<bool> _fetchPremiumStatus() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Please sign in again.');

      final token = await user.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('Authentication token unavailable.');
      }

      final response = await http.post(
        Uri.parse('$otpApiBaseUrl/premium/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({}),
      );

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw Exception('Invalid subscription response.');
      final data = Map<String, dynamic>.from(decoded);

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          data['success'] != true) {
        throw Exception(
          data['error']?.toString() ?? 'Unable to check subscription.',
        );
      }

      return data['premiumActive'] == true;
    } finally {
      if (mounted) setState(() => _isOpeningPremium = false);
    }
  }

  void _openPremiumPreview() {
    if (_isOpeningPremium) return;

    setState(() => _isOpeningPremium = true);
    final statusFuture = _fetchPremiumStatus();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (pageContext) => FutureBuilder<bool>(
          future: statusFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Scaffold(
                backgroundColor: const Color(0xFFF8F5FF),
                appBar: AppBar(
                  title: const Text('Premium'),
                  backgroundColor: const Color(0xFFF8F5FF),
                ),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Colors.deepOrange,
                          size: 42,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Unable to check subscription. Please try again.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(pageContext),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Scaffold(
                backgroundColor: Color(0xFFF8F5FF),
                body: Center(
                  child: CircularProgressIndicator(color: Color(0xFF8B5CF6)),
                ),
              );
            }

            final isActive = snapshot.data == true;
            return PremiumSubscriptionScreen(
              activeSubscription: isActive,
              onCancelPressed: isActive ? _openCancellationFeedback : null,
              onSafeWatchPressed: isActive
                  ? () => Navigator.popUntil(
                      pageContext,
                      (route) => route.isFirst,
                    )
                  : null,
            );
          },
        ),
      ),
    );
  }

  void _openCancellationFeedback() {
    final dashboardRoute = ModalRoute.of(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SubscriptionCancellationFeedbackScreen(
          onBackPressed: () {
            if (dashboardRoute != null) {
              Navigator.popUntil(
                context,
                (route) => identical(route, dashboardRoute),
              );
            }
          },
          onConfirmPressed: _cancelPremiumSubscription,
        ),
      ),
    );
  }

  Future<void> _cancelPremiumSubscription(String feedback) async {
    if (feedback.trim().isEmpty) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Please sign in again.');

      final token = await user.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('Authentication token unavailable.');
      }

      final response = await http.post(
        Uri.parse('$otpApiBaseUrl/premium/subscription/cancel'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({}),
      );

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw Exception('Invalid cancellation response.');
      final data = Map<String, dynamic>.from(decoded);

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          data['success'] != true ||
          data['premiumActive'] != false) {
        throw Exception(data['error']?.toString() ?? 'Cancellation failed.');
      }

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.green,
                size: 72,
              ),
              const SizedBox(height: 18),
              const Text(
                'Subscription Cancelled Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              const Text(
                'Thank you for being a part of KidzShorts 💛\n\n'
                'Your Premium subscription has been successfully cancelled.\n\n'
                'To continue enjoying safe and fun learning videos, please log in again and purchase a subscription whenever you are ready.\n\n'
                'We will be happy to welcome you back!\n\n'
                'Thank you for choosing KidzShorts.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Continue'),
              ),
            ),
          ],
        ),
      );
      if (!mounted) return;
      await FirebaseAuth.instance.signOut();
      kidzNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    } catch (e) {
      debugPrint('PREMIUM CANCELLATION ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Cancellation failed. Please try again.');
      }
    }
  }

  final GlobalKey _securitySectionKey = GlobalKey();
  final GlobalKey _screenTimeSectionKey = GlobalKey();
  final GlobalKey _appSettingsSectionKey = GlobalKey();

  final List<String> categories = [
    'Stories',
    'Learning',
    'Rhymes',
    'Dance',
    'Animals',
    'Drawing',
    'Science',
    'Good Habits',
  ];

  final Set<String> selectedCategories = {
    'Stories',
    'Learning',
    'Rhymes',
    'Animals',
  };

  final Map<String, IconData> categoryIcons = {
    'Stories': Icons.auto_stories_rounded,
    'Learning': Icons.lightbulb_rounded,
    'Rhymes': Icons.music_note_rounded,
    'Dance': Icons.face_rounded,
    'Animals': Icons.pets_rounded,
    'Drawing': Icons.palette_rounded,
    'Science': Icons.science_rounded,
    'Good Habits': Icons.star_rounded,
  };

  final Map<String, Color> categoryColors = {
    'Stories': const Color(0xFFFFF0D9),
    'Learning': const Color(0xFFE5EFFF),
    'Rhymes': const Color(0xFFFFE8F1),
    'Dance': const Color(0xFFFFE4F2),
    'Animals': const Color(0xFFE1F5E9),
    'Drawing': const Color(0xFFFFE9DF),
    'Science': const Color(0xFFE4F5FF),
    'Good Habits': const Color(0xFFFFF5CC),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshAccessibilityState();

    final data = widget.initialSettings;

    if (data != null) {
      ageGroup = data['ageGroup'] ?? ageGroup;
      language = data['language'] ?? language;
      final savedLanguages = data['languages'];
      selectedLanguages
        ..clear()
        ..addAll(
          savedLanguages is List
              ? savedLanguages.map((item) => item.toString())
              : [language],
        );
      if (selectedLanguages.isEmpty) selectedLanguages.add(language);
      language = selectedLanguages.first;
      final savedMinutes = (data['screenTimeMinutes'] ?? 30) as num;
      noScreenTimeLimit = savedMinutes == 0;
      screenTime = noScreenTimeLimit ? 30 : savedMinutes.toDouble();
      childName = data['childName'] ?? '';

      final savedDate = data['birthDate'];
      if (savedDate is Timestamp) {
        birthDate = savedDate.toDate();
      }

      avatarIndex = data['avatarIndex'] ?? 0;
      childPhotoPath = data['childPhotoPath'] as String?;

      // Load saved child profiles or migrate the existing single profile.
      final savedChildren = data['children'];
      if (savedChildren is List) {
        children = savedChildren
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      if (children.isEmpty &&
          (childName.trim().isNotEmpty || birthDate != null)) {
        children = [
          {
            'id': 'child_1',
            'childName': childName,
            'birthDate': birthDate == null
                ? null
                : Timestamp.fromDate(birthDate!),
            'avatarIndex': avatarIndex,
            'childPhotoPath': childPhotoPath,
          },
        ];
      }

      final savedActiveChildId = data['activeChildId']?.toString();
      final matchingActiveChild = children
          .where((child) => child['id']?.toString() == savedActiveChildId)
          .toList();

      activeChildId = matchingActiveChild.isNotEmpty
          ? matchingActiveChild.first['id']?.toString()
          : (children.isNotEmpty ? children.first['id']?.toString() : null);

      final savedCategories =
          List<String>.from(data?['categories'] ?? ['Rhymes', 'Education'])
              .map(
                (category) => category == 'Education' ? 'Learning' : category,
              )
              .where((category) => categories.contains(category))
              .toSet();

      selectedCategories
        ..clear()
        ..addAll(savedCategories);
    }

    // First-time users render App Settings as the root dashboard content.
    // Do not push a second route from initState; that can leave the welcome
    // dashboard visible behind an empty-looking page on fresh accounts.
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshAccessibilityState();
  }

  Future<void> _refreshAccessibilityState() async {
    try {
      final enabled =
          await kidsModeChannel.invokeMethod<bool>('isAccessibilityEnabled') ??
          false;
      if (!mounted) return;
      _refreshSubPage(() => _accessibilityEnabled = enabled);
      await kidsModeChannel.invokeMethod<void>('setProtectionEnabled', {
        'enabled': enabled,
      });
    } catch (e) {
      debugPrint('PARENT ACCESSIBILITY STATUS ERROR: $e');
    }
  }

  Future<void> _enableKidsModeFromSettings() async {
    await _refreshAccessibilityState();
    if (_accessibilityEnabled) {
      showAppMessage(context, 'Kids Mode protection is enabled.');
      return;
    }
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Enable Kids Mode Protection'),
        content: const Text(
          'KidzShorts needs its Accessibility Service enabled to activate Kids Mode protection. Open Android Accessibility Settings and enable KidzShorts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    if (openSettings == true) {
      try {
        await kidsModeChannel.invokeMethod<void>('openAccessibilitySettings');
      } catch (e) {
        debugPrint('OPEN ACCESSIBILITY SETTINGS ERROR: $e');
      }
    }
  }

  Future<void> _openSecuritySettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) {
            _activeSubPageSetState = setPageState;
            return _ParentSubPage(
              title: 'Security Settings',
              subtitle: 'Manage your 4-digit Parent PIN',
              icon: Icons.shield_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionHeading(
                    'Change Parent PIN',
                    'Keep your parent account secure',
                    Icons.lock_rounded,
                  ),
                  _pinField(
                    currentPinController,
                    'Current PIN',
                    Icons.lock_outline,
                  ),
                  const SizedBox(height: 12),
                  _pinField(
                    newPinController,
                    'New PIN',
                    Icons.password_rounded,
                  ),
                  const SizedBox(height: 12),
                  _pinField(
                    reenterPinController,
                    'Re-enter New PIN',
                    Icons.verified_user_outlined,
                  ),
                  const SizedBox(height: 18),
                  primaryButton(
                    label: 'Save Security Settings',
                    icon: Icons.save_rounded,
                    loading: isSaving,
                    onPressed: isSaving ? null : updateParentPin,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    _activeSubPageSetState = null;
  }

  Future<void> _openAppSettings() async {
    final previousActiveChildId = activeChildId;
    final previousChildName = childName;
    final previousBirthDate = birthDate;
    final previousAvatarIndex = avatarIndex;
    final previousChildPhotoPath = childPhotoPath;
    final previousAgeGroup = ageGroup;
    final previousLanguage = language;
    final previousLanguages = Set<String>.from(selectedLanguages);
    final previousScreenTime = screenTime;
    final previousNoScreenTimeLimit = noScreenTimeLimit;
    final previousCategories = Set<String>.from(selectedCategories);

    String? selectedAppSettingsChildId =
        activeChildId ??
        (children.isNotEmpty ? children.first['id']?.toString() : null);

    void loadAppSettingsProfile(String? profileId) {
      final matches = children.where(
        (profile) => profile['id']?.toString() == profileId,
      );
      if (matches.isEmpty) return;

      final profile = matches.first;
      childName = profile['childName']?.toString() ?? '';

      final savedBirthDate = profile['birthDate'];
      birthDate = savedBirthDate is Timestamp
          ? savedBirthDate.toDate()
          : savedBirthDate is DateTime
          ? savedBirthDate
          : null;

      avatarIndex = (profile['avatarIndex'] as num?)?.toInt() ?? 0;
      childPhotoPath = profile['childPhotoPath']?.toString();
      ageGroup = profile['ageGroup']?.toString() ?? '2 - 4 Years';
      language = profile['language']?.toString() ?? 'Marathi';
      final savedLanguages = profile['languages'];
      selectedLanguages
        ..clear()
        ..addAll(
          savedLanguages is List
              ? savedLanguages.map((item) => item.toString())
              : [language],
        );
      if (selectedLanguages.isEmpty) selectedLanguages.add(language);
      language = selectedLanguages.first;

      final savedMinutes = profile['screenTimeMinutes'];
      noScreenTimeLimit = savedMinutes is num && savedMinutes == 0;
      screenTime = savedMinutes is num && savedMinutes > 0
          ? savedMinutes.toDouble()
          : 30;

      selectedCategories
        ..clear()
        ..addAll(
          profile['categories'] is List
              ? (profile['categories'] as List).map((item) => item.toString())
              : [
                  'Stories',
                  'Learning',
                  'Rhymes',
                  'Dance',
                  'Animals',
                  'Drawing',
                  'Science',
                  'Good Habits',
                ],
        );
    }

    if (!widget.isInitialSetup) {
      loadAppSettingsProfile(selectedAppSettingsChildId);
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) {
            _activeSubPageSetState = setPageState;
            return _ParentSubPage(
              title: 'App Settings',
              subtitle: 'Personalize your child experience',
              icon: Icons.settings_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.isInitialSetup) ...[
                    const Center(
                      child: Text(
                        'App Setting for',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF37117B),
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (children.isNotEmpty)
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: children.map((profile) {
                            final profileId = profile['id']?.toString() ?? '';
                            final isSelected =
                                profileId == selectedAppSettingsChildId;
                            final profileName =
                                profile['childName']?.toString().trim() ?? '';

                            return InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () {
                                setPageState(() {
                                  selectedAppSettingsChildId = profileId;
                                  loadAppSettingsProfile(profileId);
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                width: 150,
                                height: 154,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: isSelected
                                        ? const [
                                            Color(0xFFFDFBFF),
                                            Color(0xFFE4D2FF),
                                          ]
                                        : const [
                                            Color(0xFFFFFFFF),
                                            Color(0xFFF0E7FF),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF8951D4)
                                        : const Color(0xFFD9C6F4),
                                    width: isSelected ? 2.2 : 1.2,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: const Color(0xFF8951D4)
                                                .withValues(alpha: 0.20),
                                            blurRadius: 14,
                                            spreadRadius: 1,
                                            offset: const Offset(0, 4),
                                          ),
                                        ]
                                      : [],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 76,
                                          height: 76,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: const Color(0xFFE9D9FF),
                                            border: Border.all(
                                              color: isSelected
                                                  ? const Color(0xFF8951D4)
                                                  : const Color(0xFFCDB5EF),
                                              width: 2,
                                            ),
                                          ),
                                          child: ClipOval(
                                            child:
                                                profile['childPhotoPath'] !=
                                                        null &&
                                                    profile['childPhotoPath']
                                                        .toString()
                                                        .isNotEmpty &&
                                                    File(
                                                      profile['childPhotoPath']
                                                          .toString(),
                                                    ).existsSync()
                                                ? Image.file(
                                                    File(
                                                      profile['childPhotoPath']
                                                          .toString(),
                                                    ),
                                                    fit: BoxFit.cover,
                                                    width: 76,
                                                    height: 76,
                                                  )
                                                : Image.asset(
                                                    'assets/images/default_child_avatar.png',
                                                    fit: BoxFit.cover,
                                                    width: 76,
                                                    height: 76,
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          profileName.isEmpty
                                              ? 'Child'
                                              : profileName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF4A267E),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (isSelected)
                                      Positioned(
                                        top: 2,
                                        right: 2,
                                        child: Container(
                                          width: 25,
                                          height: 25,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF8951D4),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            color: Colors.white,
                                            size: 17,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 22),
                  ],
                  KeyedSubtree(
                    key: _screenTimeSectionKey,
                    child: buildScreenTime(),
                  ),
                  const SizedBox(height: 16),
                  buildAgeGroup(),
                  const SizedBox(height: 16),
                  buildLanguage(),
                  const SizedBox(height: 16),
                  buildCategories(),
                  const SizedBox(height: 16),
                  _buildKidsModeSwitch(),
                  if (widget.isInitialSetup) ...[
                    const SizedBox(height: 18),
                    sectionHeading(
                      'Child Profile',
                      'Add your child details before starting',
                      Icons.child_friendly_rounded,
                    ),
                    buildChildCard(),
                    const SizedBox(height: 18),
                    buildPinSetup(),
                  ],
                  const SizedBox(height: 20),
                  primaryButton(
                    label: widget.isInitialSetup
                        ? 'Save & Start KidzShorts'
                        : 'Save App Settings',
                    icon: Icons.save_rounded,
                    loading: isSaving,
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (!widget.isInitialSetup &&
                                selectedAppSettingsChildId != null) {
                              activeChildId = selectedAppSettingsChildId;
                            }
                            await saveSettings();
                          },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    if (!widget.isInitialSetup) {
      activeChildId = previousActiveChildId;
      if (children.any(
        (profile) => profile['id']?.toString() == previousActiveChildId,
      )) {
        loadAppSettingsProfile(previousActiveChildId);
      } else {
        childName = previousChildName;
        birthDate = previousBirthDate;
        avatarIndex = previousAvatarIndex;
        childPhotoPath = previousChildPhotoPath;
        ageGroup = previousAgeGroup;
        language = previousLanguage;
        selectedLanguages
          ..clear()
          ..addAll(previousLanguages);
        screenTime = previousScreenTime;
        noScreenTimeLimit = previousNoScreenTimeLimit;
        selectedCategories
          ..clear()
          ..addAll(previousCategories);
      }
      if (mounted) setState(() {});
    }

    _activeSubPageSetState = null;
  }

  Future<void> _openUsageReport() async {
    debugPrint('PARENT CHILD LIST COUNT: ${children.length}');
    for (final child in children) {
      debugPrint(
        "PARENT CHILD DATA: id=${child['id']} name=${child['childName']} avatarIndex=${child['avatarIndex']} photo=${child['childPhotoPath']}",
      );
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ParentSubPage(
          title: 'Usage Report',
          subtitle: 'Your child screen-time overview',
          icon: Icons.bar_chart_rounded,
          child: _UsageReportContent(
            userId: FirebaseAuth.instance.currentUser?.uid ?? '',
            children: children,
            activeChildId: activeChildId,
            dailyLimitMinutes: screenTime.round(),
            noScreenTimeLimit: noScreenTimeLimit,
          ),
        ),
      ),
    );
  }

  Future<void> _saveChildProfileToCloud() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final profileId =
          activeChildId ??
          (children.isNotEmpty ? children.first['id'].toString() : 'child_1');

      final profileIndex = children.indexWhere(
        (item) => item['id']?.toString() == profileId,
      );

      final profile = <String, dynamic>{
        if (profileIndex >= 0) ...children[profileIndex],
        'id': profileId,
        'childName': childName.trim(),
        'birthDate': birthDate == null ? null : Timestamp.fromDate(birthDate!),
        'avatarIndex': avatarIndex,
        'childPhotoPath': childPhotoPath,
      };

      if (profileIndex >= 0) {
        children[profileIndex] = profile;
      } else if (children.length < 2) {
        children.add(profile);
      }

      activeChildId = profileId;

      await parentSettingsRef(user.uid).set({
        'childName': childName.trim(),
        'birthDate': birthDate == null ? null : Timestamp.fromDate(birthDate!),
        'avatarIndex': avatarIndex,
        'childPhotoPath': childPhotoPath,
        'children': children,
        'activeChildId': activeChildId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('SAVE CHILD PROFILE ERROR: $e');
      if (mounted)
        showAppMessage(
          context,
          'Profile updated on this screen, but cloud save failed.',
        );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pinController.dispose();
    confirmPinController.dispose();
    currentPinController.dispose();
    newPinController.dispose();
    reenterPinController.dispose();
    super.dispose();
  }

  Future<void> openChildProfile() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => ChildProfileScreen(
          initialName: childName,
          initialBirthDate: birthDate,
          initialAvatar: avatarIndex,
          initialPhotoPath: childPhotoPath,
          initialChildren: children
              .map((item) => Map<String, dynamic>.from(item))
              .toList(),
          initialActiveChildId: activeChildId,
        ),
      ),
    );

    if (result != null && mounted) {
      _refreshSubPage(() {
        final returnedChildren = result['children'];
        if (returnedChildren is List) {
          children = returnedChildren
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }

        activeChildId = result['activeChildId']?.toString();
        childName = result['childName']?.toString() ?? '';
        birthDate = result['birthDate'] as DateTime?;
        avatarIndex = (result['avatarIndex'] as num?)?.toInt() ?? 0;
        childPhotoPath = result['childPhotoPath'] as String?;

        final selectedProfile = children.firstWhere(
          (item) => item['id']?.toString() == activeChildId,
          orElse: () => <String, dynamic>{},
        );

        ageGroup = selectedProfile['ageGroup']?.toString() ?? ageGroup;
        language = selectedProfile['language']?.toString() ?? language;
        final profileMinutes = selectedProfile['screenTimeMinutes'];
        if (profileMinutes is num) {
          noScreenTimeLimit = profileMinutes == 0;
          screenTime = profileMinutes == 0 ? 30 : profileMinutes.toDouble();
        }

        final profileCategories = selectedProfile['categories'];
        if (profileCategories is List) {
          final childCategories = profileCategories
              .map((item) => item.toString())
              .map(
                (category) => category == 'Education' ? 'Learning' : category,
              )
              .where((category) => categories.contains(category))
              .toSet();

          selectedCategories
            ..clear()
            ..addAll(childCategories);
        }
      });

      await _saveChildProfileToCloud();
      if (mounted) {
        showAppMessage(context, 'Child Profile saved successfully.');
      }
    }
  }

  Future<void> exitKidsMode() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Exit Kids Mode?'),
          content: const Text(
            'KidzShorts will close and your phone will return to normal mode.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Exit Kids Mode'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && mounted) {
      try {
        await kidsModeChannel.invokeMethod<void>('setProtectionEnabled', {
          'enabled': false,
        });
      } catch (e) {
        debugPrint('DISABLE KIDS MODE PROTECTION ERROR: $e');
      }

      await SystemNavigator.pop();
    }
  }

  Future<void> updateParentPin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final current = currentPinController.text.trim();
    final next = newPinController.text.trim();
    final confirm = reenterPinController.text.trim();
    if (current.length != 4 || next.length != 4 || confirm.length != 4) {
      showAppMessage(context, 'Enter all three 4-digit PIN values.');
      return;
    }
    if (next != confirm) {
      showAppMessage(context, 'New PIN and Re-enter PIN do not match.');
      return;
    }
    if (current == next) {
      showAppMessage(context, 'New PIN must be different from current PIN.');
      return;
    }
    _refreshSubPage(() => isSaving = true);
    try {
      final ref = parentSettingsRef(user.uid);
      final snapshot = await ref.get();
      final storedHash = snapshot.data()?['parentPinHash'];
      if (storedHash == null ||
          storedHash != createPinHash(user.uid, current)) {
        showAppMessage(context, 'Current PIN is incorrect.');
        return;
      }
      await ref.set({
        'parentPinHash': createPinHash(user.uid, next),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      currentPinController.clear();
      newPinController.clear();
      reenterPinController.clear();
      if (mounted) {
        showAppMessage(context, 'Parent PIN updated successfully.');
        if (_activeSubPageSetState != null) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      debugPrint('UPDATE PIN ERROR: $e');
      if (mounted)
        showAppMessage(context, 'Unable to update PIN. Please try again.');
    } finally {
      if (mounted) _refreshSubPage(() => isSaving = false);
    }
  }

  Future<void> saveSettings() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    if (widget.isInitialSetup &&
        (childName.trim().isEmpty || birthDate == null)) {
      showAppMessage(context, 'Please complete Child Profile first.');
      return;
    }

    if (selectedCategories.isEmpty) {
      showAppMessage(context, 'Select at least one category.');
      return;
    }
    if (selectedLanguages.isEmpty) {
      showAppMessage(context, 'Select at least one language.');
      return;
    }

    final pin = pinController.text.trim();
    final confirmPin = confirmPinController.text.trim();

    if (widget.isInitialSetup && pin.length != 4) {
      showAppMessage(context, 'Please create a 4-digit Parent PIN.');
      return;
    }

    if (pin.isNotEmpty || confirmPin.isNotEmpty) {
      if (pin.length != 4 || confirmPin.length != 4) {
        showAppMessage(context, 'Both PIN fields must contain 4 digits.');
        return;
      }

      if (pin != confirmPin) {
        showAppMessage(context, 'PIN and Confirm PIN do not match.');
        return;
      }
    }

    _refreshSubPage(() => isSaving = true);

    try {
      final ref = parentSettingsRef(user.uid);
      final existing = await ref.get();

      final updatedChildren = children
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      String? savedActiveChildId = activeChildId;

      if ((childName.trim().isNotEmpty && birthDate != null) ||
          activeChildId != null) {
        final profileId =
            activeChildId ??
            (updatedChildren.isNotEmpty
                ? updatedChildren.first['id']?.toString() ?? 'child_1'
                : 'child_1');

        final profileIndex = updatedChildren.indexWhere(
          (item) => item['id']?.toString() == profileId,
        );

        final profile = <String, dynamic>{
          if (profileIndex >= 0) ...updatedChildren[profileIndex],
          'id': profileId,
          if (childName.trim().isNotEmpty) 'childName': childName.trim(),
          if (birthDate != null) 'birthDate': Timestamp.fromDate(birthDate!),
          'avatarIndex': avatarIndex,
          'childPhotoPath': childPhotoPath,
          'ageGroup': ageGroup,
          'language': language,
          'languages': selectedLanguages.toList(),
          'screenTimeMinutes': noScreenTimeLimit ? 0 : screenTime.toInt(),
          'categories': selectedCategories.toList(),
        };

        if (profileIndex >= 0) {
          updatedChildren[profileIndex] = profile;
        } else if (updatedChildren.length < 2) {
          updatedChildren.add(profile);
        }

        savedActiveChildId = profileId;
      }
      final Map<String, dynamic> settings = {
        'childName': childName.trim(),
        if (birthDate != null) 'birthDate': Timestamp.fromDate(birthDate!),
        'avatarIndex': avatarIndex,
        'childPhotoPath': childPhotoPath,
        'ageGroup': ageGroup,
        'language': language,
        'languages': selectedLanguages.toList(),
        'screenTimeMinutes': noScreenTimeLimit ? 0 : screenTime.toInt(),
        'categories': selectedCategories.toList(),
        'children': updatedChildren,
        'setupCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (pin.isNotEmpty) {
        settings['parentPinHash'] = createPinHash(user.uid, pin);
      } else if (existing.exists) {
        settings['parentPinHash'] = existing.data()?['parentPinHash'];
      }

      await ref.set(settings, SetOptions(merge: true));
      children = updatedChildren;
      activeChildId = savedActiveChildId;

      if (!mounted) return;

      showAppMessage(context, 'Your settings have been saved!');

      if (widget.isInitialSetup) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => KidsHomeScreen(
              language: language,
              languages: selectedLanguages.toList(),
              categories: selectedCategories.toList(),
              activeChildId: savedActiveChildId,
              userId: user.uid,
              dailyLimitMinutes: screenTime.round(),
              noScreenTimeLimit: noScreenTimeLimit,
            ),
          ),
          (route) => false,
        );
      } else if (_activeSubPageSetState != null) {
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('SAVE SETTINGS ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Unable to save settings. Please try again.');
      }
    } finally {
      if (mounted) _refreshSubPage(() => isSaving = false);
    }
  }

  Future<void> _scrollToSection(GlobalKey key) async {
    final target = key.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOutCubic,
      alignment: 0.08,
    );
  }

  Widget _animatedIcon(
    IconData icon,
    Color color,
    Color tint, {
    double size = 28,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -0.08, end: 0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (context, value, child) => Transform.rotate(
        angle: value,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, color: color, size: size),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;

    try {
      // Disable the Android foreground protection before leaving the account.
      try {
        await kidsModeChannel
            .invokeMethod<void>('setProtectionEnabled', {'enabled': false})
            .timeout(const Duration(seconds: 2));
      } catch (e) {
        debugPrint('DISABLE PROTECTION BEFORE LOGOUT ERROR: $e');
      }

      // Sign out first, then replace the ENTIRE app navigation stack with a
      // fresh AuthGate. This prevents the underlying Home/Shorts route or a
      // pushed Parent Dashboard route from remaining visible after logout.
      await FirebaseAuth.instance.signOut();

      final rootNavigator = kidzNavigatorKey.currentState;
      if (rootNavigator != null && rootNavigator.mounted) {
        rootNavigator.pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(
            builder: (_) => const AuthGate(),
            settings: const RouteSettings(name: '/auth'),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint('LOGOUT ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Logout failed. Please try again.');
      }
    }
  }

  Widget buildDashboardHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4D20D5), Color(0xFF713BEA), Color(0xFFAB78F5)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        boxShadow: [
          BoxShadow(
            color: Color(0x444D20D5),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 4,
            top: 5,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white.withValues(alpha: .22),
              size: 30,
            ),
          ),
          Positioned(
            right: 105,
            top: 45,
            child: Icon(
              Icons.star_rounded,
              color: Colors.white.withValues(alpha: .18),
              size: 22,
            ),
          ),
          Positioned(
            right: -1,
            bottom: -16,
            child: SizedBox(
              width: 145,
              height: 172,
              child: Image.asset(
                'assets/images/kidz_mascot.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                    ),
                    tooltip: 'Back to Kids Home',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 48,
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFFFB800),
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KidzShorts',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.7,
                          ),
                        ),
                        Text(
                          'Happy Kids - Safe Content',
                          style: TextStyle(
                            color: Color(0xEFFFFFFF),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                    tooltip: 'Logout',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 48,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                constraints: const BoxConstraints(minHeight: 148),
                padding: const EdgeInsets.fromLTRB(17, 17, 118, 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Welcome Back!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            (FirebaseAuth.instance.currentUser?.displayName
                                        ?.trim()
                                        .isNotEmpty ??
                                    false)
                                ? FirebaseAuth
                                      .instance
                                      .currentUser!
                                      .displayName!
                                      .trim()
                                : 'Parent',
                            softWrap: true,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        const Icon(
                          Icons.workspace_premium_rounded,
                          color: Color(0xFFFFD34F),
                          size: 23,
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      "Your child's safe entertainment is our priority",
                      maxLines: 2,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .9),
                        fontSize: 11,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildKidsModeStatus() {
    final selectedChild = children.firstWhere(
      (child) => child['id']?.toString() == activeChildId,
      orElse: () => children.isNotEmpty ? children.first : <String, dynamic>{},
    );
    final selectedChildName =
        selectedChild['childName']?.toString().trim() ?? '';
    final displayChildName = selectedChildName.isEmpty
        ? 'Child'
        : selectedChildName;

    return Container(
      margin: const EdgeInsets.only(bottom: 17),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFE9FFF1),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFBCEBCB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1200A85A),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text: 'Videos will show for ',
                style: TextStyle(
                  color: Color(0xFF159653),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextSpan(
                text: displayChildName,
                style: const TextStyle(
                  color: Color(0xFF164B31),
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _dashboardAction({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color tint,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(23),
        onTap: isLoading ? null : onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(13, 15, 10, 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tint, Colors.white],
            ),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: color.withValues(alpha: .15)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: .08),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _animatedIcon(
                    icon,
                    color,
                    Colors.white.withValues(alpha: .82),
                    size: 29,
                  ),
                  const Spacer(),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF302052),
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF6E6480),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (isLoading)
                Positioned(
                  top: 0,
                  right: 0,
                  child: SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildDashboardActions() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.98,
      children: [
        _dashboardAction(
          title: 'Child Profile',
          subtitle: 'Manage your child',
          icon: Icons.child_friendly_rounded,
          color: const Color(0xFFE94D9A),
          tint: const Color(0xFFFFE3F0),
          onTap: openChildProfile,
        ),
        _dashboardAction(
          title: 'Security',
          subtitle: 'PIN settings',
          icon: Icons.shield_rounded,
          color: const Color(0xFF356DEB),
          tint: const Color(0xFFE1ECFF),
          onTap: _openSecuritySettings,
        ),
        _dashboardAction(
          title: 'Usage Report',
          subtitle: 'View screen time',
          icon: Icons.bar_chart_rounded,
          color: const Color(0xFF08A978),
          tint: const Color(0xFFDDF8E9),
          onTap: _openUsageReport,
        ),
        _dashboardAction(
          title: 'App Settings',
          subtitle: 'Customize app',
          icon: Icons.settings_rounded,
          color: const Color(0xFFEA8B13),
          tint: const Color(0xFFFFEBCB),
          onTap: _openAppSettings,
        ),
        _dashboardAction(
          title: 'Premium',
          subtitle: 'Subscription & benefits',
          icon: Icons.workspace_premium_rounded,
          color: const Color(0xFF8B5CF6),
          tint: const Color(0xFFEDE4FF),
          onTap: _openPremiumPreview,
          isLoading: _isOpeningPremium,
        ),
      ],
    );
  }

  Widget buildChildCard() {
    return InkWell(
      borderRadius: BorderRadius.circular(25),
      onTap: openChildProfile,
      child: Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6949D9), Color(0xFF9D7AF0), Color(0xFFC19AF8)],
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withValues(alpha: 0.2),
              blurRadius: 17,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.7),
                  width: 3,
                ),
              ),
              child:
                  childPhotoPath != null && File(childPhotoPath!).existsSync()
                  ? ClipOval(
                      child: Image.file(
                        File(childPhotoPath!),
                        fit: BoxFit.cover,
                        width: 76,
                        height: 76,
                      ),
                    )
                  : Icon(
                      _avatarIcon(avatarIndex),
                      color: primaryColor,
                      size: 48,
                    ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CHILD PROFILE',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    childName.isEmpty ? 'Add your child' : childName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    birthDate == null
                        ? 'Create a little profile'
                        : 'Born ${birthDate!.day}/${birthDate!.month}/${birthDate!.year}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              height: 39,
              width: 39,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.edit_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildScreenTime() {
    final presets = [1, 15, 30, 45, 60, 90, 120];

    String timeLabel(int minutes) {
      if (minutes < 60) return '$minutes min';
      if (minutes == 60) return '1 hr';
      if (minutes == 90) return '1.5 hr';
      if (minutes == 120) return '2 hr';
      return '$minutes min';
    }

    return premiumCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 380;
          final imageSize = compact ? 78.0 : 100.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title and description at the top
              const Text(
                'Daily Screen Time',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF351477),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Set how much time your child can use the app each day.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: Color(0xFF351477),
                ),
              ),

              const SizedBox(height: 12),

              // Hourglass and time dropdown below
              Row(
                children: [
                  Container(
                    width: imageSize,
                    height: imageSize,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Image.asset(
                      'assets/images/screen_time_hourglass.png',
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SELECT TIME LIMIT',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF7652A5),
                          ),
                        ),
                        const SizedBox(height: 6),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE9C9FF), Color(0xFFD7A6FF)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: const Color(0xFFC58AFF),
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x337C35E8),
                                blurRadius: 5,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int?>(
                              value: noScreenTimeLimit
                                  ? null
                                  : screenTime.toInt(),
                              isExpanded: true,
                              borderRadius: BorderRadius.circular(18),
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF40118E),
                                size: 24,
                              ),
                              style: TextStyle(
                                color: const Color(0xFF351477),
                                fontSize: compact ? 13 : 16,
                                fontWeight: FontWeight.w900,
                              ),
                              hint: const Text(
                                'No limit',
                                style: TextStyle(
                                  color: Color(0xFF351477),
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              items: [
                                ...presets.map(
                                  (minutes) => DropdownMenuItem<int?>(
                                    value: minutes,
                                    child: Text(timeLabel(minutes)),
                                  ),
                                ),
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('No limit'),
                                ),
                              ],
                              onChanged: (value) {
                                _refreshSubPage(() {
                                  if (value == null) {
                                    noScreenTimeLimit = true;
                                  } else {
                                    screenTime = value.toDouble();
                                    noScreenTimeLimit = false;
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget buildAgeGroup() {
    final options = ['2-4 Years', '5-7 Years', '8-12 Years'];

    return premiumCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 380;
          final imageSize = compact ? 78.0 : 100.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Age Group',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF351477),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Choose content suitable for your child',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: Color(0xFF351477),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: imageSize,
                    height: imageSize,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Image.asset(
                      'assets/images/age_group_child.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SELECT AGE GROUP',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF7652A5),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE9C9FF), Color(0xFFD7A6FF)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: const Color(0xFFC58AFF),
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x337C35E8),
                                blurRadius: 5,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: options.contains(ageGroup)
                                  ? ageGroup
                                  : options.first,
                              isExpanded: true,
                              borderRadius: BorderRadius.circular(18),
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF40118E),
                                size: 24,
                              ),
                              style: TextStyle(
                                color: const Color(0xFF351477),
                                fontSize: compact ? 13 : 16,
                                fontWeight: FontWeight.w900,
                              ),
                              items: options.map((age) {
                                return DropdownMenuItem<String>(
                                  value: age,
                                  child: Text(age),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  _refreshSubPage(() => ageGroup = value);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget buildLanguage() {
    final primaryLanguages = [
      {'name': 'English', 'flag': '\u{1F1FA}\u{1F1F8}'},
      {'name': 'Marathi', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Hindi', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Gujarati', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Tamil', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Telugu', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Kannada', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Bangla', 'flag': '\u{1F1E7}\u{1F1E9}'},
      {'name': 'Malayalam', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Punjabi', 'flag': '\u{1F1EE}\u{1F1F3}'},
    ];

    final moreLanguages = [
      {'name': 'Urdu', 'flag': '\u{1F1F5}\u{1F1F0}'},
      {'name': 'Nepali', 'flag': '\u{1F1F3}\u{1F1F5}'},
      {'name': 'Odia', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Assamese', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Sanskrit', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Kashmiri', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Sindhi', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Konkani', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Manipuri', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Bodo', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Dogri', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Maithili', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'Santali', 'flag': '\u{1F1EE}\u{1F1F3}'},
      {'name': 'French', 'flag': '\u{1F1EB}\u{1F1F7}'},
      {'name': 'Spanish', 'flag': '\u{1F1EA}\u{1F1F8}'},
    ];

    final allLanguages = [...primaryLanguages, ...moreLanguages];
    final query = languageSearchQuery.trim().toLowerCase();

    final filteredLanguages = allLanguages
        .where((item) => item['name']!.toLowerCase().contains(query))
        .toList();

    final visibleLanguages = query.isNotEmpty || showAllLanguages
        ? filteredLanguages
        : primaryLanguages;

    return premiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 380;
              final imageSize = compact ? 78.0 : 100.0;

              Widget languageTitle() {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Preferred Language',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF351477),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Choose your preferred language.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: Color(0xFF351477),
                      ),
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  languageTitle(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: imageSize,
                        height: imageSize,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF4FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Image.asset(
                          'assets/images/language_globe.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFE9C9FF),
                                    Color(0xFFD7A6FF),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: const Color(0xFFC58AFF),
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                selectedLanguages.length == 1
                                    ? '1 language selected'
                                    : '${selectedLanguages.length} languages selected',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF40118E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) {
              _refreshSubPage(() => languageSearchQuery = value);
            },
            decoration: InputDecoration(
              hintText: 'Search Language...',
              hintStyle: const TextStyle(
                color: Color(0xFF8966B8),
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF8966B8),
              ),
              filled: true,
              fillColor: const Color(0xFFFFF9FF),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(color: Color(0xFFE2C8FF)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(
                  color: Color(0xFFE2C8FF),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(
                  color: Color(0xFFAC72F2),
                  width: 1.8,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 650
                  ? 5
                  : constraints.maxWidth >= 400
                  ? 3
                  : 2;

              const spacing = 8.0;
              final tileWidth =
                  (constraints.maxWidth - (spacing * (columns - 1))) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: visibleLanguages.map((item) {
                  final name = item['name']!;
                  final selected = selectedLanguages.contains(name);

                  return SizedBox(
                    width: tileWidth,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () {
                        _refreshSubPage(() {
                          if (selectedLanguages.contains(name)) {
                            if (selectedLanguages.length > 1) {
                              selectedLanguages.remove(name);
                            }
                          } else {
                            selectedLanguages.add(name);
                          }
                          language = selectedLanguages.first;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFFDCEAFF),
                                    Color(0xFFC8DEFF),
                                  ],
                                )
                              : const LinearGradient(
                                  colors: [
                                    Color(0xFFFFF8FF),
                                    Color(0xFFF0DFFF),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF83B5FF)
                                : const Color(0xFFE0C4FF),
                            width: selected ? 1.8 : 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item['flag']!,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF351477),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF351477),
                                ),
                              ),
                            ),
                            if (selected) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.check_circle,
                                size: 17,
                                color: Color(0xFF1685F8),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          if (query.isEmpty)
            Center(
              child: TextButton.icon(
                onPressed: () {
                  _refreshSubPage(() {
                    showAllLanguages = !showAllLanguages;
                  });
                },
                icon: Icon(
                  showAllLanguages
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFF6515C9),
                ),
                label: Text(
                  showAllLanguages
                      ? 'Show fewer languages'
                      : '+ 15 more languages...',
                  style: const TextStyle(
                    color: Color(0xFF6515C9),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildCategories() {
    return premiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Content Preference',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF351477),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Choose what your child loves to watch.',
            style: TextStyle(
              fontSize: 13,
              height: 1.3,
              color: Color(0xFF351477),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 380;
              final imageSize = compact ? 78.0 : 100.0;

              return Row(
                children: [
                  Container(
                    width: imageSize,
                    height: imageSize,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Image.asset(
                      'assets/images/content_books.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SELECT CATEGORIES',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF7652A5),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE9C9FF), Color(0xFFD7A6FF)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: const Color(0xFFC58AFF),
                              width: 2,
                            ),
                          ),
                          child: Text(
                            '${selectedCategories.length} selected',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF40118E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 650
                  ? 5
                  : constraints.maxWidth >= 400
                  ? 3
                  : 2;
              const spacing = 9.0;
              final tileWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              final categoryIcons = <String, IconData>{
                'Stories': Icons.menu_book_rounded,
                'Learning': Icons.psychology_rounded,
                'Rhymes': Icons.music_note_rounded,
                'Dance': Icons.directions_run_rounded,
                'Animals': Icons.pets_rounded,
                'Drawing': Icons.palette_rounded,
                'Science': Icons.science_rounded,
                'Good Habits': Icons.favorite_rounded,
              };
              final iconColors = <String, Color>{
                'Stories': Color(0xFFE85D75),
                'Learning': Color(0xFF3978D5),
                'Rhymes': Color(0xFFB04BC8),
                'Dance': Color(0xFFE68A25),
                'Animals': Color(0xFF35A879),
                'Drawing': Color(0xFFEA659D),
                'Science': Color(0xFF398EBD),
                'Good Habits': Color(0xFFE45B68),
              };
              return Wrap(
                spacing: spacing,
                runSpacing: 10,
                children: categories.map((category) {
                  final selected = selectedCategories.contains(category);
                  final iconColor =
                      iconColors[category] ?? const Color(0xFF7542B5);
                  return SizedBox(
                    width: tileWidth,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(28),
                      onTap: () {
                        _refreshSubPage(() {
                          if (selected) {
                            selectedCategories.remove(category);
                          } else {
                            selectedCategories.add(category);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFFE4C8FF),
                                    Color(0xFFC99AFF),
                                  ],
                                )
                              : const LinearGradient(
                                  colors: [
                                    Color(0xFFFFFAFF),
                                    Color(0xFFF1E1FF),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF9145D4)
                                : const Color(0xFFE0C4FF),
                            width: selected ? 2 : 1.2,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF9B62D5)
                                        .withValues(alpha: 0.18),
                                    blurRadius: 7,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : [],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              categoryIcons[category] ?? Icons.category_rounded,
                              size: 23,
                              color: iconColor,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF351477),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? const Color(0xFF8738D5)
                                    : Colors.white,
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFF8738D5)
                                      : const Color(0xFFB9A9CE),
                                  width: 1.5,
                                ),
                              ),
                              child: selected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildKidsModeSwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: _accessibilityEnabled
            ? const Color(0xFFE9FFF1)
            : const Color(0xFFFFF3E7),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: _accessibilityEnabled
              ? const Color(0xFFBCEBCB)
              : const Color(0xFFFFD8B5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.shield_rounded,
            color: _accessibilityEnabled
                ? const Color(0xFF159653)
                : const Color(0xFFE28A28),
            size: 28,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kids Mode Protection',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: darkColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _accessibilityEnabled
                      ? 'Accessibility enabled - Protected'
                      : 'Accessibility disabled - Tap to enable',
                  style: TextStyle(
                    fontSize: 11,
                    color: _accessibilityEnabled
                        ? const Color(0xFF159653)
                        : const Color(0xFFB86A19),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _accessibilityEnabled,
            onChanged: (_) async {
              if (!_accessibilityEnabled) {
                await _enableKidsModeFromSettings();
              } else {
                final openSettings = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Manage Kids Mode Protection'),
                    content: const Text(
                      'To disable Kids Mode protection, turn off the KidzShorts Accessibility Service in Android Settings.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Open Settings'),
                      ),
                    ],
                  ),
                );
                if (openSettings == true) {
                  try {
                    await kidsModeChannel.invokeMethod<void>(
                      'openAccessibilitySettings',
                    );
                  } catch (e) {
                    debugPrint('OPEN ACCESSIBILITY SETTINGS ERROR: $e');
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget buildPinSetup() {
    if (!widget.isInitialSetup) {
      return premiumCard(
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: ValueKey('security-$_securityExpanded'),
            initiallyExpanded: _securityExpanded,
            onExpansionChanged: (value) =>
                _refreshSubPage(() => _securityExpanded = value),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 8, bottom: 8),
            leading: Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFECE6FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.shield_rounded, color: primaryColor),
            ),
            title: const Text(
              'Security Settings',
              style: TextStyle(fontWeight: FontWeight.w900, color: darkColor),
            ),
            subtitle: const Text(
              'Change your 4-digit Parent PIN',
              style: TextStyle(fontSize: 12),
            ),
            children: [
              _pinField(
                currentPinController,
                'Current PIN',
                Icons.lock_outline,
              ),
              const SizedBox(height: 12),
              _pinField(newPinController, 'New PIN', Icons.password_rounded),
              const SizedBox(height: 12),
              _pinField(
                reenterPinController,
                'Re-enter New PIN',
                Icons.verified_user_outlined,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isSaving ? null : updateParentPin,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text(
                    'Update PIN',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return premiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionHeading(
            'Create Parent PIN',
            'Protect parent settings with a 4-digit PIN',
            Icons.shield_rounded,
          ),
          _pinField(pinController, 'Create 4-digit PIN', Icons.lock_outline),
          const SizedBox(height: 12),
          _pinField(
            confirmPinController,
            'Confirm 4-digit PIN',
            Icons.verified_user_outlined,
          ),
        ],
      ),
    );
  }

  Widget _pinField(
    TextEditingController controller,
    String label,
    IconData icon,
  ) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      obscureText: true,
      maxLength: 4,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        counterText: '',
        filled: true,
        fillColor: const Color(0xFFFAF9FD),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isInitialSetup) {
      return _ParentSubPage(
        title: 'App Settings',
        subtitle:
            'Complete your child'
            's profile to get started',
        icon: Icons.settings_rounded,
        actions: [
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildScreenTime(),
            const SizedBox(height: 16),
            buildAgeGroup(),
            const SizedBox(height: 16),
            buildLanguage(),
            const SizedBox(height: 16),
            buildCategories(),
            const SizedBox(height: 16),
            _buildKidsModeSwitch(),
            const SizedBox(height: 18),
            sectionHeading(
              'Child Profile',
              'Add your child details before starting',
              Icons.child_friendly_rounded,
            ),
            buildChildCard(),
            const SizedBox(height: 18),
            buildPinSetup(),
            const SizedBox(height: 20),
            primaryButton(
              label: 'Save & Start KidzShorts',
              icon: Icons.save_rounded,
              loading: isSaving,
              onPressed: isSaving ? null : saveSettings,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(17, 19, 17, 25),
                children: [
                  buildDashboardHeader(),
                  if (widget.isInitialSetup) ...[
                    Container(
                      padding: const EdgeInsets.all(15),
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE5FF),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        'Welcome! Start with App Settings to personalize KidzShorts for your child.',
                        style: TextStyle(
                          color: Color(0xFF4B2B9A),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _dashboardAction(
                      title: 'App Settings',
                      subtitle: 'Complete your first setup',
                      icon: Icons.settings_rounded,
                      color: const Color(0xFFEA8B13),
                      tint: const Color(0xFFFFEBCB),
                      onTap: _openAppSettings,
                    ),
                  ] else ...[
                    buildKidsModeStatus(),
                    buildDashboardActions(),
                    const SizedBox(height: 20),
                  ],
                  if (!widget.isInitialSetup) ...[
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => KidsHomeScreen(
                                language: language,
                                languages: selectedLanguages.toList(),
                                categories: selectedCategories.toList(),
                                activeChildId: activeChildId,
                                userId:
                                    FirebaseAuth.instance.currentUser?.uid ??
                                    '',
                                dailyLimitMinutes: screenTime.round(),
                                noScreenTimeLimit: noScreenTimeLimit,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_circle_fill_rounded),
                        label: const Text(
                          'Preview Kids Feed',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          side: const BorderSide(color: primaryColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: exitKidsMode,
                        icon: const Icon(Icons.exit_to_app_rounded),
                        label: const Text(
                          'Exit Kids Mode',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Center(
                    child: Text(
                      'Made with love for little explorers',
                      style: TextStyle(color: Colors.black38, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PARENT SETTINGS SUB-PAGES
// ============================================================

class _ParentSubPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final List<Widget>? actions;

  const _ParentSubPage({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5F5FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE5F5FF),
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: const Color(0xFF32166F),
        title: const SizedBox.shrink(),
        actions: actions,
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, pageConstraints) {
            final screenWidth = pageConstraints.maxWidth;
            final isTablet = screenWidth >= 600;
            final boyWidth = isTablet ? 150.0 : 105.0;
            final girlWidth = isTablet ? 150.0 : 105.0;

            return Stack(
              children: [
                // Sky background
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFBCE8FF),
                          Color(0xFFEAF7FF),
                          Color(0xFFF5F0FF),
                        ],
                      ),
                    ),
                  ),
                ),

                // Decorative clouds
                Positioned(
                  top: 15,
                  left: -25,
                  child: Container(
                    width: 100,
                    height: 45,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(40),
                    ),
                  ),
                ),
                Positioned(
                  top: 75,
                  right: -30,
                  child: Container(
                    width: 120,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(40),
                    ),
                  ),
                ),

                // Bottom grass decoration
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Image.asset(
                      'assets/images/footer_grass.png',
                      width: screenWidth,
                      fit: BoxFit.fitWidth,
                    ),
                  ),
                ),

                // Main scrollable content
                SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    isTablet ? 28 : 12,
                    8,
                    isTablet ? 28 : 12,
                    100,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 850),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Illustrated header - reference design
                          Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/images/header_boy.png',
                                    width: boyWidth,
                                    height: isTablet ? 150 : 115,
                                    fit: BoxFit.contain,
                                  ),

                                  Expanded(
                                    child: Column(
                                      children: [
                                        Icon(
                                          icon,
                                          color: const Color(0xFF4A2191),
                                          size: isTablet ? 38 : 32,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          title,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: const Color(0xFF4A2191),
                                            fontSize: isTablet ? 26 : 21,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  Image.asset(
                                    'assets/images/header_girl.png',
                                    width: girlWidth,
                                    height: isTablet ? 150 : 115,
                                    fit: BoxFit.contain,
                                  ),
                                ],
                              ),

                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1B8),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: const Color(0xFFFFD95B),
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  "Let's make learning fun & safe!",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: const Color(0xFF4A2191),
                                    fontWeight: FontWeight.w900,
                                    fontSize: isTablet ? 17 : 14,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Settings content
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _UsageReportContent extends StatefulWidget {
  final String userId;
  final List<Map<String, dynamic>> children;
  final String? activeChildId;
  final int dailyLimitMinutes;
  final bool noScreenTimeLimit;

  const _UsageReportContent({
    required this.userId,
    required this.children,
    required this.activeChildId,
    required this.dailyLimitMinutes,
    required this.noScreenTimeLimit,
  });

  @override
  State<_UsageReportContent> createState() => _UsageReportContentState();
}

class _UsageReportContentState extends State<_UsageReportContent> {
  late String? selectedChildId;
  String selectedPeriod = 'Today';
  bool _usageLoading = true;
  String? _usageError;
  int _usageLoadVersion = 0;
  Map<String, dynamic> _usageSummary = {};
  bool _showAllWatchedVideos = false;
  int _watchedVideosPage = 0;

  @override
  void initState() {
    super.initState();
    selectedChildId = widget.activeChildId;
    _loadUsageData();
  }

  Future<void> _loadUsageData() async {
    final version = ++_usageLoadVersion;
    final childId = selectedChildId ?? widget.activeChildId;
    if (widget.userId.isEmpty || childId == null || childId.isEmpty) {
      if (mounted) {
        setState(() {
          _usageLoading = false;
          _usageSummary = {};
        });
      }
      return;
    }

    setState(() {
      _usageLoading = true;
      _usageError = null;
    });

    try {
      final now = DateTime.now();
      final days = selectedPeriod == 'Today'
          ? 1
          : (selectedPeriod == '7 Days' ? 7 : 30);
      final start = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: days - 1));
      final startKey =
          '${start.year.toString().padLeft(4, '0')}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';

      final snapshot = await parentSettingsRef(widget.userId)
          .collection('usage')
          .doc(childId)
          .collection('days')
          .where('date', isGreaterThanOrEqualTo: startKey)
          .get();

      int totalSeconds = 0;
      int totalSessionSeconds = 0;
      int sessionsCount = 0;
      final watchedIds = <String>{};
      final watchedVideos = <String, Map<String, dynamic>>{};
      final categoryTotals = <String, int>{};
      final dailySeconds = <String, int>{};

      for (final document in snapshot.docs) {
        final data = document.data();
        final date = data['date']?.toString() ?? document.id;
        final seconds = (data['screenTimeSeconds'] as num?)?.toInt() ?? 0;
        totalSeconds += seconds;
        dailySeconds[date] = (dailySeconds[date] ?? 0) + seconds;
        totalSessionSeconds +=
            (data['totalSessionSeconds'] as num?)?.toInt() ?? 0;
        sessionsCount += (data['sessionsCount'] as num?)?.toInt() ?? 0;

        final ids = data['watchedVideoIds'];
        if (ids is Iterable) watchedIds.addAll(ids.map((id) => id.toString()));

        final savedVideos = data['watchedVideos'];
        if (savedVideos is Iterable) {
          for (final item in savedVideos) {
            if (item is Map) {
              final video = Map<String, dynamic>.from(item);
              final id = video['videoId']?.toString() ?? '';
              if (id.isNotEmpty) {
                watchedVideos[id] = video;
                watchedIds.add(id);
              }
            }
          }
        }

        final categories = data['categorySeconds'];
        if (categories is Map) {
          categories.forEach((key, value) {
            if (value is num) {
              categoryTotals[key.toString()] =
                  (categoryTotals[key.toString()] ?? 0) + value.toInt();
            }
          });
        }
      }

      if (!mounted || version != _usageLoadVersion) return;
      setState(() {
        _usageSummary = {
          'screenTimeSeconds': totalSeconds,
          'watchedVideoCount': watchedIds.length,
          'watchedVideos': watchedVideos.values.toList(),
          'averageSessionSeconds': sessionsCount > 0
              ? totalSessionSeconds ~/ sessionsCount
              : 0,
          'categorySeconds': categoryTotals,
          'dailySeconds': dailySeconds,
          'sessionsCount': sessionsCount,
        };
        _usageLoading = false;
      });
    } catch (error) {
      if (!mounted || version != _usageLoadVersion) return;
      setState(() {
        _usageError = error.toString();
        _usageLoading = false;
      });
    }
  }

  Map<String, dynamic>? get selectedChild {
    for (final child in widget.children) {
      if (child['id']?.toString() == selectedChildId) return child;
    }
    return widget.children.isNotEmpty ? widget.children.first : null;
  }

  String get limitLabel {
    final child = selectedChild;
    final isActiveChild = selectedChildId == widget.activeChildId;
    final childMinutes = isActiveChild
        ? (widget.noScreenTimeLimit ? 0 : widget.dailyLimitMinutes)
        : (child?['screenTimeMinutes'] as num?)?.toInt();
    if (childMinutes != null) {
      if (childMinutes == 0) return 'No limit';
      final hours = childMinutes ~/ 60;
      final remaining = childMinutes % 60;
      if (hours > 0)
        return remaining == 0 ? '${hours}h' : '${hours}h ${remaining}m';
      return '$childMinutes min';
    }
    if (widget.noScreenTimeLimit) return 'No limit';
    final minutes = widget.dailyLimitMinutes;
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    if (hours > 0)
      return remaining == 0 ? '${hours}h' : '${hours}h ${remaining}m';
    return '$minutes min';
  }

  String formatUsageDuration(int seconds) {
    if (seconds <= 0) return '0 min';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
    if (minutes > 0) return '${minutes}m';
    return '${seconds}s';
  }

  List<String> get reportCategories {
    final raw = selectedChild?['categories'];
    if (raw is List) return raw.map((item) => item.toString()).toList();
    return [];
  }

  Widget categoryUsageRow(String category) {
    final categoryData = _usageSummary['categorySeconds'];
    final safeCategoryKey = category.replaceAll('.', '_');
    final seconds = categoryData is Map
        ? ((categoryData[category] ?? categoryData[safeCategoryKey]) as num?)
                  ?.toInt() ??
              0
        : 0;
    final colors = [
      const Color(0xFF8B5CC7),
      const Color(0xFFE58A45),
      const Color(0xFF35A991),
      const Color(0xFFE16C9A),
    ];
    final color = colors[reportCategories.indexOf(category) % colors.length];
    final value = _usageLoading
        ? 'Loading...'
        : (_usageError != null
              ? 'Unavailable'
              : (seconds > 0 ? formatUsageDuration(seconds) : 'No data'));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(Icons.category_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              category,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF49336A),
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(color: Colors.black45, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        if (title == 'Usage Overview')
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFF75B5),
                  Color(0xFF9B68ED),
                  Color(0xFF55C5F5),
                ],
              ),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF9B68ED).withValues(alpha: 0.25),
                  blurRadius: 9,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          )
        else
          Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: Color(0xFF351477),
            ),
          ),
        ),
      ],
    );
  }

  Widget statCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.09),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: color.withValues(alpha: 0.13),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.black45, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget emptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.insights_rounded,
            color: Color(0xFF9875D6),
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF705A91),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget watchedVideosSection() {
    final videos = ((_usageSummary['watchedVideos'] as List?) ?? [])
        .whereType<Map>()
        .toList();
    final totalPages = (videos.length / 5).ceil();
    final safePage = totalPages == 0
        ? 0
        : _watchedVideosPage.clamp(0, totalPages - 1);
    final startIndex = _showAllWatchedVideos ? safePage * 5 : 0;
    final visibleVideos = videos
        .skip(startIndex)
        .take(_showAllWatchedVideos ? 5 : 2)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle(
          'Watched Videos',
          Icons.play_circle_rounded,
          const Color(0xFF8E48C7),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            image: const DecorationImage(
              image: AssetImage(
                'assets/images/screen_time_pastel_background.png',
              ),
              fit: BoxFit.cover,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5D9F7)),
          ),
          child: _usageLoading
              ? const Center(child: CircularProgressIndicator())
              : _usageError != null
              ? emptyMessage('Watched videos unavailable.')
              : videos.isEmpty
              ? emptyMessage('No videos watched yet.')
              : Column(
                  children: [
                    for (final item in visibleVideos)
                      Builder(
                        builder: (context) {
                          final thumbnail = item['thumbnail']?.toString() ?? '';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F4FF),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: thumbnail.isNotEmpty
                                      ? Image.network(
                                          thumbnail,
                                          width: 86,
                                          height: 62,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                                width: 86,
                                                height: 62,
                                                color: const Color(0xFFE9DDF8),
                                                child: const Icon(
                                                  Icons.video_library_rounded,
                                                ),
                                              ),
                                        )
                                      : Container(
                                          width: 86,
                                          height: 62,
                                          color: const Color(0xFFE9DDF8),
                                          child: const Icon(
                                            Icons.video_library_rounded,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['title']?.toString().isNotEmpty ==
                                                true
                                            ? item['title'].toString()
                                            : 'Untitled video',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF43236E),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        item['category']?.toString() ?? '',
                                        style: const TextStyle(
                                          color: Color(0xFF8B68B5),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    if (!_showAllWatchedVideos && videos.length > 2)
                      TextButton(
                        onPressed: () => setState(() {
                          _showAllWatchedVideos = true;
                          _watchedVideosPage = 0;
                        }),
                        child: const Text('View All'),
                      ),
                    if (_showAllWatchedVideos && totalPages > 1)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton.icon(
                            onPressed: safePage > 0
                                ? () => setState(
                                    () => _watchedVideosPage = safePage - 1,
                                  )
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                            label: const Text('Previous'),
                          ),
                          Text('${safePage + 1} / $totalPages'),
                          TextButton.icon(
                            onPressed: safePage < totalPages - 1
                                ? () => setState(
                                    () => _watchedVideosPage = safePage + 1,
                                  )
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                            label: const Text('Next'),
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        final cardWidth = wide
            ? (constraints.maxWidth - 14) / 2
            : constraints.maxWidth;
        final usageSeconds =
            (_usageSummary['screenTimeSeconds'] as num?)?.toInt() ?? 0;
        final watchedCount =
            (_usageSummary['watchedVideoCount'] as num?)?.toInt() ?? 0;
        final averageSeconds =
            (_usageSummary['averageSessionSeconds'] as num?)?.toInt() ?? 0;
        final sessionsCount =
            (_usageSummary['sessionsCount'] as num?)?.toInt() ?? 0;
        final hasUsage =
            usageSeconds > 0 || watchedCount > 0 || sessionsCount > 0;
        final noDataLabel = _usageError != null
            ? 'Unavailable'
            : (_usageLoading ? 'Loading...' : 'No data yet');
        final screenTimeLabel = _usageLoading
            ? 'Loading...'
            : (_usageError != null
                  ? 'Unavailable'
                  : (hasUsage
                        ? formatUsageDuration(usageSeconds)
                        : 'No data yet'));
        final videosLabel = _usageLoading
            ? 'Loading...'
            : (_usageError != null
                  ? 'Unavailable'
                  : (hasUsage ? watchedCount.toString() : 'No data yet'));
        final averageLabel = _usageLoading
            ? 'Loading...'
            : (_usageError != null
                  ? 'Unavailable'
                  : (sessionsCount > 0
                        ? formatUsageDuration(averageSeconds)
                        : 'No data yet'));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFF83C5),
                        Color(0xFF9B70F5),
                        Color(0xFF67C9FF),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.child_care_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Choose Child',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF351477),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (widget.children.isEmpty)
              emptyMessage(
                'No child profile found. Add a child profile to view reports.',
              )
            else
              Row(
                children: widget.children.map((child) {
                  final id = child['id']?.toString() ?? '';
                  final selected =
                      id == (selectedChildId ?? widget.activeChildId);
                  final name = child['childName']?.toString() ?? 'Child';
                  final photoPath = child['childPhotoPath']?.toString();
                  final childAvatarIndex =
                      (child['avatarIndex'] as num?)?.toInt() ?? 0;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: GestureDetector(
                        onTap: () {
                          setState(() => selectedChildId = id);
                          _loadUsageData();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 154,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: selected
                                  ? const [Color(0xFFFDFBFF), Color(0xFFE4D2FF)]
                                  : const [
                                      Color(0xFFFFFFFF),
                                      Color(0xFFF0E7FF),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF8951D4)
                                  : const Color(0xFFD9C6F4),
                              width: selected ? 2.2 : 1.2,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF8951D4)
                                          .withValues(alpha: 0.20),
                                      blurRadius: 14,
                                      spreadRadius: 1,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 76,
                                    height: 76,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFFE9D9FF),
                                      border: Border.all(
                                        color: selected
                                            ? const Color(0xFF8951D4)
                                            : const Color(0xFFCDB5EF),
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child:
                                          photoPath != null &&
                                              photoPath.isNotEmpty &&
                                              File(photoPath).existsSync()
                                          ? Image.file(
                                              File(photoPath),
                                              fit: BoxFit.cover,
                                              width: 76,
                                              height: 76,
                                            )
                                          : Image.asset(
                                              'assets/images/default_child_avatar.png',
                                              fit: BoxFit.cover,
                                              width: 76,
                                              height: 76,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF4A267E),
                                    ),
                                  ),
                                ],
                              ),
                              if (selected)
                                Positioned(
                                  top: 2,
                                  right: 2,
                                  child: Container(
                                    width: 25,
                                    height: 25,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF8951D4),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 17,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 19),
            sectionTitle(
              'Usage Overview',
              Icons.query_stats_rounded,
              const Color(0xFF5D54C7),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(2),
              child: Row(
                children: ['Today', '7 Days', '30 Days'].map((period) {
                  final selected = selectedPeriod == period;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => selectedPeriod = period);
                        _loadUsageData();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    Color(0xFFFFFFFF),
                                    Color(0xFFE9D8FF),
                                  ],
                                )
                              : null,
                          color: selected ? null : Colors.transparent,
                          border: selected
                              ? Border.all(
                                  color: const Color(0xFF6542A5),
                                  width: 1.5,
                                )
                              : null,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          period,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected
                                ? const Color(0xFF4B287F)
                                : const Color(0xFF654C86),
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 150),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      image: const DecorationImage(
                        image: AssetImage(
                          'assets/images/screen_time_pastel_background.png',
                        ),
                        fit: BoxFit.cover,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFDCCBFA)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A8060B5),
                          blurRadius: 12,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Screen Time',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF493078),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                screenTimeLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF35165F),
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 12),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    const TextSpan(
                                      text: 'Daily Limit: ',
                                      style: TextStyle(
                                        color: Color(0xFF604486),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    TextSpan(
                                      text: limitLabel,
                                      style: const TextStyle(
                                        color: Color(0xFF493078),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Image.asset(
                          'assets/images/cute_clock_3d.png',
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 150),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      image: const DecorationImage(
                        image: AssetImage(
                          'assets/images/screen_time_pastel_background.png',
                        ),
                        fit: BoxFit.cover,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE8C5A0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A8060B5),
                          blurRadius: 12,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Videos Watched',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF493078),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                videosLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF35165F),
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Unique videos watched',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF604486),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Image.asset(
                          'assets/images/videos_watched_3d_clapperboard_crop.png',
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 150),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      image: const DecorationImage(
                        image: AssetImage(
                          'assets/images/screen_time_pastel_background.png',
                        ),
                        fit: BoxFit.cover,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE8C5A0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A8060B5),
                          blurRadius: 12,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Average Session',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF493078),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                averageLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF35165F),
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Average completed session',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF604486),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Image.asset(
                          'assets/images/average_session_3d.png',
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            sectionTitle(
              'Weekly Screen Time',
              Icons.bar_chart_rounded,
              const Color(0xFF6C4BC2),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                image: const DecorationImage(
                  image: AssetImage(
                    'assets/images/screen_time_pastel_background.png',
                  ),
                  fit: BoxFit.cover,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE5D9F7)),
              ),
              child: Column(
                children: [
                  Builder(
                    builder: (context) {
                      final daily =
                          _usageSummary['dailySeconds'] as Map<String, int>? ??
                          {};
                      final today = DateTime.now();
                      final entries = List.generate(7, (index) {
                        final date = DateTime(
                          today.year,
                          today.month,
                          today.day,
                        ).subtract(Duration(days: 6 - index));
                        final key = '--';
                        return MapEntry(date, daily[key] ?? 0);
                      });
                      final maxSeconds = entries.fold<int>(
                        0,
                        (maxValue, entry) =>
                            entry.value > maxValue ? entry.value : maxValue,
                      );
                      final hasWeeklyData = maxSeconds > 0;
                      return Column(
                        children: [
                          Text(
                            hasWeeklyData
                                ? 'Actual screen time for the last 7 days'
                                : (_usageLoading
                                      ? 'Loading weekly activity...'
                                      : 'No weekly usage data yet'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF725B91),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 105,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: entries.map((entry) {
                                final barHeight = maxSeconds == 0
                                    ? 4.0
                                    : (entry.value / maxSeconds * 78)
                                          .clamp(4.0, 78.0)
                                          .toDouble();
                                final day = [
                                  'Mon',
                                  'Tue',
                                  'Wed',
                                  'Thu',
                                  'Fri',
                                  'Sat',
                                  'Sun',
                                ][entry.key.weekday - 1];
                                return Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      entry.value > 0
                                          ? formatUsageDuration(entry.value)
                                          : '',
                                      style: const TextStyle(
                                        color: Color(0xFF725B91),
                                        fontSize: 8,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      width: wide ? 32 : 25,
                                      height: barHeight,
                                      decoration: BoxDecoration(
                                        color: entry.value > 0
                                            ? const Color(0xFF8B5CC7)
                                            : const Color(0xFFE7DDF5),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      day,
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                          if (!hasWeeklyData &&
                              !_usageLoading &&
                              _usageError != null)
                            emptyMessage('Weekly usage unavailable.'),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            sectionTitle(
              'Category-wise Usage',
              Icons.category_rounded,
              const Color(0xFFDF8A38),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                image: const DecorationImage(
                  image: AssetImage(
                    'assets/images/screen_time_pastel_background.png',
                  ),
                  fit: BoxFit.cover,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  if (reportCategories.isEmpty)
                    emptyMessage('No categories selected for this child.')
                  else
                    for (final category in reportCategories)
                      categoryUsageRow(category),
                ],
              ),
            ),
            const SizedBox(height: 20),
            watchedVideosSection(),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'Made with love for little learners',
                style: TextStyle(
                  color: Color(0xFF765A9D),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
// CHILD PROFILE
// ============================================================

class SubscriptionCancellationFeedbackScreen extends StatefulWidget {
  final VoidCallback onBackPressed;
  final Future<void> Function(String feedback) onConfirmPressed;

  const SubscriptionCancellationFeedbackScreen({
    super.key,
    required this.onBackPressed,
    required this.onConfirmPressed,
  });

  @override
  State<SubscriptionCancellationFeedbackScreen> createState() =>
      _SubscriptionCancellationFeedbackScreenState();
}

class _SubscriptionCancellationFeedbackScreenState
    extends State<SubscriptionCancellationFeedbackScreen> {
  final Set<String> _selectedReasons = {};
  final TextEditingController _feedbackController = TextEditingController();
  bool _isSubmitting = false;

  bool get _hasFeedback {
    final text = _feedbackController.text.trim();
    if (_selectedReasons.contains('Other')) return text.isNotEmpty;
    return _selectedReasons.isNotEmpty || text.isNotEmpty;
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _confirmCancellation() async {
    if (!_hasFeedback || _isSubmitting) return;

    final feedback = [
      ..._selectedReasons,
      if (_feedbackController.text.trim().isNotEmpty)
        _feedbackController.text.trim(),
    ].join('; ');

    setState(() => _isSubmitting = true);
    try {
      await widget.onConfirmPressed(feedback);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const reasons = [
      'Too expensive',
      'Not using the app enough',
      'Technical issues',
      'Found an alternative',
      'Other',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFE5F5FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE5F5FF),
        elevation: 0,
        title: const Text('Cancel Subscription'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _isSubmitting ? null : widget.onBackPressed,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'We are sorry to see you go.',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text('Please tell us why you are cancelling.'),
            const SizedBox(height: 18),
            ...reasons.map(
              (reason) => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(reason),
                value: _selectedReasons.contains(reason),
                onChanged: _isSubmitting
                    ? null
                    : (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedReasons.add(reason);
                          } else {
                            _selectedReasons.remove(reason);
                          }
                        });
                      },
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _feedbackController,
              enabled: !_isSubmitting,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Additional feedback (optional)',
                hintText: 'Tell us more...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: _isSubmitting ? null : widget.onBackPressed,
              child: const Text('Back'),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: (!_hasFeedback || _isSubmitting)
                    ? null
                    : _confirmCancellation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                ),
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Confirm Cancel',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChildProfileScreen extends StatefulWidget {
  final String initialName;
  final DateTime? initialBirthDate;
  final int initialAvatar;
  final String? initialPhotoPath;
  final List<Map<String, dynamic>> initialChildren;
  final String? initialActiveChildId;

  const ChildProfileScreen({
    super.key,
    this.initialName = '',
    this.initialBirthDate,
    this.initialAvatar = 0,
    this.initialPhotoPath,
    this.initialChildren = const [],
    this.initialActiveChildId,
  });

  @override
  State<ChildProfileScreen> createState() => _ChildProfileScreenState();
}

class _ChildProfileScreenState extends State<ChildProfileScreen> {
  final nameController = TextEditingController();
  final ImagePicker imagePicker = ImagePicker();

  DateTime? birthDate;
  int selectedAvatar = 5;
  String? photoPath;
  List<Map<String, dynamic>> profileList = [];
  String? selectedProfileId;

  @override
  void initState() {
    super.initState();

    profileList = widget.initialChildren
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    selectedProfileId = widget.initialActiveChildId;

    if (profileList.isEmpty &&
        (widget.initialName.trim().isNotEmpty ||
            widget.initialBirthDate != null)) {
      profileList.add({
        'id': 'child_1',
        'childName': widget.initialName,
        'birthDate': widget.initialBirthDate,
        'avatarIndex': widget.initialAvatar,
        'childPhotoPath': widget.initialPhotoPath,
      });
      selectedProfileId = 'child_1';
    }

    final activeIndex = profileList.indexWhere(
      (item) => item['id']?.toString() == selectedProfileId,
    );

    if (activeIndex >= 0) {
      final activeProfile = profileList[activeIndex];
      nameController.text = activeProfile['childName']?.toString() ?? '';

      final rawBirthDate = activeProfile['birthDate'];
      if (rawBirthDate is Timestamp) {
        birthDate = rawBirthDate.toDate();
      } else if (rawBirthDate is DateTime) {
        birthDate = rawBirthDate;
      }

      selectedAvatar = (activeProfile['avatarIndex'] as num?)?.toInt() ?? 0;
      photoPath = activeProfile['childPhotoPath'] as String?;
    } else {
      nameController.text = widget.initialName;
      birthDate = widget.initialBirthDate;
      selectedAvatar = widget.initialAvatar;
      photoPath = widget.initialPhotoPath;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  int calculateAge(DateTime dob) {
    final today = DateTime.now();
    int age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    return age;
  }

  void _storeCurrentProfile() {
    final profileId = selectedProfileId;
    if (profileId == null) return;

    final profile = <String, dynamic>{
      ...profileList.firstWhere(
        (item) => item['id']?.toString() == profileId,
        orElse: () => <String, dynamic>{},
      ),
      'id': profileId,
      'childName': nameController.text.trim(),
      'birthDate': birthDate,
      'avatarIndex': selectedAvatar,
      'childPhotoPath': photoPath,
    };

    final index = profileList.indexWhere(
      (item) => item['id']?.toString() == profileId,
    );

    if (index >= 0) {
      profileList[index] = profile;
    } else if (profileList.length < 2) {
      profileList.add(profile);
    }
  }

  void _switchChildProfile(String profileId) {
    if (profileId == selectedProfileId) return;

    _storeCurrentProfile();

    final index = profileList.indexWhere(
      (item) => item['id']?.toString() == profileId,
    );
    if (index < 0) return;

    final profile = profileList[index];
    setState(() {
      selectedProfileId = profileId;
      nameController.text = profile['childName']?.toString() ?? '';

      final rawDate = profile['birthDate'];
      if (rawDate is Timestamp) {
        birthDate = rawDate.toDate();
      } else if (rawDate is DateTime) {
        birthDate = rawDate;
      } else {
        birthDate = null;
      }

      selectedAvatar = (profile['avatarIndex'] as num?)?.toInt() ?? 0;
      photoPath = profile['childPhotoPath'] as String?;
    });
  }

  void _addChildProfile() {
    if (profileList.length >= 2) {
      showAppMessage(context, 'Maximum 2 child profiles are allowed.');
      return;
    }

    _storeCurrentProfile();

    final newId = 'child_${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      profileList.add({
        'id': newId,
        'childName': '',
        'birthDate': null,
        'avatarIndex': 5,
        'childPhotoPath': null,
      });

      selectedProfileId = newId;
      nameController.clear();
      birthDate = null;
      selectedAvatar = 5;
      photoPath = null;
    });
  }

  Future<void> _deleteSelectedChildProfile() async {
    final profileId = selectedProfileId;
    if (profileId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Child Profile?'),
        content: const Text(
          'Are you sure you want to delete this child profile? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      profileList.removeWhere((item) => item['id']?.toString() == profileId);

      if (profileList.isNotEmpty) {
        final profile = profileList.first;
        selectedProfileId = profile['id']?.toString();
        nameController.text = profile['childName']?.toString() ?? '';

        final rawDate = profile['birthDate'];
        if (rawDate is Timestamp) {
          birthDate = rawDate.toDate();
        } else if (rawDate is DateTime) {
          birthDate = rawDate;
        } else {
          birthDate = null;
        }

        selectedAvatar = (profile['avatarIndex'] as num?)?.toInt() ?? 5;
        photoPath = profile['childPhotoPath'] as String?;
      } else {
        selectedProfileId = null;
        nameController.clear();
        birthDate = null;
        selectedAvatar = 5;
        photoPath = null;
      }
    });

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Child Profile Deleted Successfully!'),
        content: const Text(
          'Your child profile has been successfully removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> selectBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: birthDate ?? DateTime(now.year - 3, now.month, now.day),
      firstDate: DateTime(2010),
      lastDate: now,
      helpText: 'Select Child Date of Birth',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF7615E8),
            primary: const Color(0xFF7615E8),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => birthDate = picked);
  }

  Future<void> choosePhoto(ImageSource source) async {
    try {
      final picked = await imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (picked == null) return;
      final appDir = await getApplicationDocumentsDirectory();
      final extension = picked.path.contains('.')
          ? picked.path.split('.').last
          : 'jpg';
      final destination =
          '${appDir.path}/child_profile_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final saved = await File(picked.path).copy(destination);
      if (!mounted) return;
      setState(() => photoPath = saved.path);
    } catch (e) {
      debugPrint('CHILD PHOTO PICK ERROR: $e');
      if (mounted) {
        showAppMessage(context, 'Unable to select photo. Please try again.');
      }
    }
  }

  Future<void> showPhotoOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add Child Photo',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF321078),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: Color(0xFF7615E8),
                ),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  choosePhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_rounded,
                  color: Color(0xFF7615E8),
                ),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  choosePhoto(ImageSource.camera);
                },
              ),
              if (photoPath != null)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text('Remove Photo'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    setState(() => photoPath = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void saveProfile() {
    if (nameController.text.trim().isEmpty) {
      showAppMessage(context, 'Please enter child name.');
      return;
    }
    if (birthDate == null) {
      showAppMessage(context, 'Please select date of birth.');
      return;
    }

    final age = calculateAge(birthDate!);
    if (age < 0 || age > 12) {
      showAppMessage(context, 'Please select a valid age (0-12).');
      return;
    }

    final profileId = selectedProfileId ?? 'child_1';
    final profile = <String, dynamic>{
      ...profileList.firstWhere(
        (item) => item['id']?.toString() == profileId,
        orElse: () => <String, dynamic>{},
      ),
      'id': profileId,
      'childName': nameController.text.trim(),
      'birthDate': birthDate,
      'avatarIndex': selectedAvatar,
      'childPhotoPath': photoPath,
    };

    final index = profileList.indexWhere(
      (item) => item['id']?.toString() == profileId,
    );

    if (index >= 0) {
      profileList[index] = profile;
    } else if (profileList.length < 2) {
      profileList.add(profile);
    }

    Navigator.pop(context, {
      'childName': profile['childName'],
      'birthDate': birthDate,
      'avatarIndex': selectedAvatar,
      'childPhotoPath': photoPath,
      'children': profileList,
      'activeChildId': profileId,
    });
  }

  Widget _cloudBubble({required Widget child}) {
    const cloudWhite = Color(0xFFFFFCFF);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 138),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          decoration: BoxDecoration(
            color: cloudWhite,
            borderRadius: BorderRadius.circular(48),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3D087F).withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Center(child: child),
        ),
        Positioned(
          top: -8,
          left: 27,
          child: IgnorePointer(
            child: Container(
              width: 54,
              height: 48,
              decoration: const BoxDecoration(
                color: cloudWhite,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        Positioned(
          top: -13,
          right: 25,
          child: IgnorePointer(
            child: Container(
              width: 62,
              height: 55,
              decoration: const BoxDecoration(
                color: cloudWhite,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        Positioned(
          right: -7,
          top: 33,
          child: IgnorePointer(
            child: Container(
              width: 38,
              height: 52,
              decoration: const BoxDecoration(
                color: cloudWhite,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(IconData icon, String label, double scale) {
    return Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: label == 'Date of Birth'
                  ? const [Color(0xFFFFA63D), Color(0xFFFF5C9A)]
                  : const [Color(0xFF46C8F5), Color(0xFF8060F5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (label == 'Date of Birth'
                            ? const Color(0xFFFF7B86)
                            : const Color(0xFF8060F5))
                        .withValues(alpha: 0.22),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 25),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF321078),
            fontSize: 17 * scale,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoPath != null && File(photoPath!).existsSync();

    return Scaffold(
      backgroundColor: const Color(0xFFF4EEFF),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFDCC8FF),
                  Color(0xFFF5ECFF),
                  Color(0xFFE1F5FF),
                  Color(0xFFFFE8F3),
                ],
              ),
            ),
          ),
          Positioned(
            top: -65,
            left: -55,
            width: 420,
            height: 310,
            child: CustomPaint(painter: _ProfileRainbowPainter()),
          ),
          Positioned(
            top: 28,
            right: 22,
            child: Icon(
              Icons.wb_sunny_rounded,
              size: 66,
              color: Color(0xFFFFD45C),
            ),
          ),
          Positioned(
            top: 92,
            right: 25,
            child: _decorativeCloud(92, Colors.white),
          ),
          Positioned(
            top: 145,
            left: 12,
            child: _decorativeCloud(82, Colors.white),
          ),
          Positioned(
            bottom: 100,
            right: -12,
            child: _decorativeCloud(110, Color(0xFFD9F4FF)),
          ),
          Positioned(
            top: 125,
            left: 105,
            child: Icon(Icons.star_rounded, size: 25, color: Color(0xFFFFC857)),
          ),
          Positioned(
            top: 210,
            right: 65,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 23,
              color: Color(0xFFB68AFF),
            ),
          ),
          Positioned(
            bottom: 220,
            left: 25,
            child: Icon(Icons.star_rounded, size: 22, color: Color(0xFFFF91B9)),
          ),
          Positioned(
            top: 270,
            right: 18,
            child: Icon(
              Icons.favorite_rounded,
              size: 17,
              color: Color(0xFFFFA8D0),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/footer_grass.png',
                width: MediaQuery.of(context).size.width,
                fit: BoxFit.fitWidth,
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final compact = width < 360;
                final wide = width >= 600;
                final scale = (width / 400).clamp(0.88, 1.12).toDouble();

                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 12 : (wide ? 28 : 18),
                          vertical: wide ? 22 : 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Material(
                                  color: Colors.white,
                                  elevation: 2,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () => Navigator.pop(context),
                                    child: const SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Icon(
                                        Icons.arrow_back_rounded,
                                        color: Color(0xFF6828C8),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: wide ? 8 : 2),

                            // Decorative child illustrations
                            SizedBox(
                              height: wide ? 145 : (compact ? 92 : 112),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Image.asset(
                                      'assets/images/profile_boy.png',
                                      fit: BoxFit.contain,
                                      alignment: Alignment.bottomLeft,
                                    ),
                                  ),
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Child Profile',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: const Color(0xFF37117B),
                                            fontSize: compact
                                                ? 15
                                                : (wide ? 22 : 19),
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          "Manage your child's profile",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Color(0xFF8975A8),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Image.asset(
                                      'assets/images/profile_girl.png',
                                      fit: BoxFit.contain,
                                      alignment: Alignment.bottomRight,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            if (profileList.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'CHOOSE CHILD PROFILE',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFF8975A8),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: profileList.asMap().entries.map(
                                        (entry) {
                                          final profile = entry.value;
                                          final profileId =
                                              profile['id']?.toString() ?? '';
                                          final isSelected =
                                              profileId == selectedProfileId;
                                          final profileName =
                                              profile['childName']
                                                  ?.toString()
                                                  .trim() ??
                                              '';
                                          return ChoiceChip(
                                            label: Text(
                                              profileName.isEmpty
                                                  ? 'Child '
                                                  : profileName,
                                            ),
                                            selected: isSelected,
                                            avatar: isSelected
                                                ? const Icon(
                                                    Icons.check_circle_rounded,
                                                    color: Colors.green,
                                                    size: 19,
                                                  )
                                                : null,
                                            onSelected: (_) =>
                                                _switchChildProfile(profileId),
                                            selectedColor: const Color(
                                              0xFFE5D5FF,
                                            ),
                                            backgroundColor: Colors.white,
                                            labelStyle: TextStyle(
                                              color: const Color(0xFF37117B),
                                              fontWeight: FontWeight.w700,
                                            ),
                                            shape: StadiumBorder(
                                              side: BorderSide(
                                                color: Color(0xFFD8C4F5),
                                              ),
                                            ),
                                          );
                                        },
                                      ).toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            // Main profile card
                            Container(
                              padding: EdgeInsets.all(
                                wide ? 24 : (compact ? 15 : 19),
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.white, Color(0xFFF5F0FF)],
                                ),
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: const Color(0xFFE8D9FC),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF7442B5)
                                        .withValues(alpha: 0.10),
                                    blurRadius: 24,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: wide
                                  ? Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 190,
                                          child: _profileAvatarSection(
                                            hasPhoto: hasPhoto,
                                          ),
                                        ),
                                        const SizedBox(width: 24),
                                        Expanded(
                                          child: _profileFormSection(
                                            scale: scale,
                                            compact: false,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _profileAvatarSection(
                                          hasPhoto: hasPhoto,
                                        ),
                                        const SizedBox(height: 12),
                                        _profileFormSection(
                                          scale: scale,
                                          compact: compact,
                                        ),
                                      ],
                                    ),
                            ),

                            const SizedBox(height: 20),

                            if (profileList.length < 2) ...[
                              InkWell(
                                onTap: _addChildProfile,
                                borderRadius: BorderRadius.circular(23),
                                child: CustomPaint(
                                  painter: _ProfileDashedBorderPainter(),
                                  child: Container(
                                    padding: EdgeInsets.all(compact ? 12 : 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      borderRadius: BorderRadius.circular(23),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: compact ? 44 : 52,
                                          height: compact ? 44 : 52,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF0E5FF),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.add_rounded,
                                            color: Color(0xFF762DE0),
                                            size: 31,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Add Another Child Profile',
                                                style: TextStyle(
                                                  color: const Color(
                                                    0xFF54209D,
                                                  ),
                                                  fontSize: compact ? 13 : 15,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              const Text(
                                                'Create a profile for another little one',
                                                style: TextStyle(
                                                  color: Color(0xFF8C7AA5),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(
                                          width: compact ? 65 : 82,
                                          height: compact ? 72 : 88,
                                          child: Image.asset(
                                            'assets/images/profile_girl.png',
                                            fit: BoxFit.contain,
                                            alignment: Alignment.bottomCenter,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileAvatarSection({required bool hasPhoto}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 126,
                height: 126,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFF0E5FF),
                  border: Border.all(
                    color: const Color(0xFFB98AF5),
                    width: 2.5,
                  ),
                ),
                child: ClipOval(
                  child: hasPhoto
                      ? Image.file(File(photoPath!), fit: BoxFit.cover)
                      : Image.asset(
                          'assets/images/default_child_avatar.png',
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: 1,
                child: Material(
                  color: const Color(0xFF762DE0),
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: showPhotoOptions,
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        TextButton(
          onPressed: showPhotoOptions,
          child: const Text(
            'Change Profile Photo',
            style: TextStyle(
              color: Color(0xFF702BCB),
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 2),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: nameController,
          builder: (context, value, _) {
            final displayName = value.text.trim();
            return Column(
              children: [
                Text(
                  displayName.isEmpty ? 'Little Explorer' : displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF54209D),
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (birthDate != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Color(0xFFEDE2FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      ' years old',
                      style: const TextStyle(
                        color: Color(0xFF702BCB),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _profileFormSection({required double scale, required bool compact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel(Icons.child_care_rounded, 'Child Name', scale),
        const SizedBox(height: 8),
        TextField(
          controller: nameController,
          onChanged: (value) => setState(() {}),
          textCapitalization: TextCapitalization.words,
          style: TextStyle(
            color: const Color(0xFF321078),
            fontSize: 15 * scale,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            hintText: 'Enter child name',
            hintStyle: const TextStyle(
              color: Color(0xFFAA9ABF),
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: const Color(0xFFFCFAFF),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: Color(0xFFE2D3F7),
                width: 1.4,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: Color(0xFF8A42E8),
                width: 1.8,
              ),
            ),
          ),
        ),
        const SizedBox(height: 17),
        _fieldLabel(Icons.calendar_month_rounded, 'Date of Birth', scale),
        const SizedBox(height: 8),
        InkWell(
          onTap: selectBirthDate,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFFCFAFF),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE2D3F7), width: 1.4),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    birthDate == null
                        ? 'Select Date of Birth'
                        : '${birthDate!.day.toString().padLeft(2, '0')}/${birthDate!.month.toString().padLeft(2, '0')}/${birthDate!.year}',
                    style: TextStyle(
                      color: birthDate == null
                          ? const Color(0xFFAA9ABF)
                          : const Color(0xFF321078),
                      fontSize: 15 * scale,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_month_rounded,
                  color: Color(0xFF762DE0),
                  size: 23,
                ),
              ],
            ),
          ),
        ),
        if (birthDate != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Age: ${calculateAge(birthDate!)} years',
              style: const TextStyle(
                color: Color(0xFF7040B4),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF9A42E9), Color(0xFF6724CF)],
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF762DE0).withValues(alpha: 0.24),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: saveProfile,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text(
                'Save Profile',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: selectedProfileId == null
                ? null
                : _deleteSelectedChildProfile,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text(
              'Delete Profile',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent, width: 1.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _decorativeCloud(double size, Color color) {
    return Container(
      width: size,
      height: size * 0.62,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(size),
      ),
    );
  }
}

class _ProfileDashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB78AE8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      const Radius.circular(22),
    );
    final path = Path()..addRRect(rect);

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + 7).clamp(0.0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 12;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ProfileRainbowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      -size.width * 0.08,
      size.height * 0.16,
      size.width * 1.18,
      size.height * 1.55,
    );
    final colors = [
      const Color(0xFFFF6D9F),
      const Color(0xFFFFC84A),
      const Color(0xFF75D66B),
      const Color(0xFF55C9F5),
      const Color(0xFF9C72F4),
    ];
    for (var i = 0; i < colors.length; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..isAntiAlias = true;
      final inset = i * 16.0;
      canvas.drawArc(
        Rect.fromLTWH(
          rect.left + inset,
          rect.top + inset,
          rect.width - inset * 2,
          rect.height - inset * 2,
        ),
        3.42,
        2.05,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// KIDZSHORTS HOME - LANDSCAPE VIDEO DISCOVERY
// ============================================================

class KidsHomeScreen extends StatefulWidget {
  final String language;
  final List<String> languages;
  final List<String> categories;
  final String? activeChildId;
  final String userId;
  final int dailyLimitMinutes;
  final bool noScreenTimeLimit;

  const KidsHomeScreen({
    super.key,
    required this.language,
    this.languages = const [],
    required this.categories,
    this.activeChildId,
    required this.userId,
    this.dailyLimitMinutes = 30,
    this.noScreenTimeLimit = false,
  });

  @override
  State<KidsHomeScreen> createState() => _KidsHomeScreenState();
}

class _KidsHomeScreenState extends State<KidsHomeScreen> {
  List<String> get homeCategories {
    const validCategories = [
      'Stories',
      'Learning',
      'Rhymes',
      'Dance',
      'Animals',
      'Drawing',
      'Science',
      'Good Habits',
    ];
    final normalized = widget.categories
        .map((category) => category == 'Education' ? 'Learning' : category)
        .where((category) => validCategories.contains(category))
        .toSet()
        .toList();
    return ['All', ...normalized];
  }

  String selected = 'All';
  List<Map<String, dynamic>> videos = [];
  bool loading = true;
  String? error;
  int requestId = 0;
  final ScrollController homeScrollController = ScrollController();
  final Set<String> loadedHomeVideoIds = <String>{};
  final Map<String, String?> homePageTokens = {};
  bool hasMoreHomeVideos = false;
  bool isLoadingMoreHomeVideos = false;

  String get languageCode {
    const languageCodes = {
      'English': 'en',
      'Marathi': 'mr',
      'Hindi': 'hi',
      'Gujarati': 'gu',
      'Tamil': 'ta',
      'Telugu': 'te',
      'Kannada': 'kn',
      'Bangla': 'bn',
      'Malayalam': 'ml',
      'Punjabi': 'pa',
      'Urdu': 'ur',
      'Nepali': 'ne',
      'Odia': 'or',
      'Assamese': 'as',
      'Sanskrit': 'sa',
      'Kashmiri': 'ks',
      'Sindhi': 'sd',
      'Konkani': 'kok',
      'Manipuri': 'mni',
      'Bodo': 'brx',
      'Dogri': 'doi',
      'Maithili': 'mai',
      'Santali': 'sat',
      'French': 'fr',
      'Spanish': 'es',
    };

    return languageCodes[widget.language] ?? 'en';
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    WidgetsBinding.instance.addPostFrameCallback((_) => _enableProtection());
    homeScrollController.addListener(_onHomeScroll);
    loadHomeVideos('All');
  }

  Future<void> _enableProtection() async {
    try {
      final enabled =
          await kidsModeChannel.invokeMethod<bool>('isAccessibilityEnabled') ??
          false;
      await kidsModeChannel.invokeMethod<void>('setProtectionEnabled', {
        'enabled': enabled,
      });
    } catch (e) {
      debugPrint('HOME KIDS MODE: $e');
    }
  }

  void _onHomeScroll() {
    if (!homeScrollController.hasClients) return;
    if (homeScrollController.position.extentAfter < 700) {
      loadMoreHomeVideos();
    }
  }

  Future<void> loadHomeVideos(String category) async {
    final request = ++requestId;
    loadedHomeVideoIds.clear();
    homePageTokens.clear();
    hasMoreHomeVideos = false;
    isLoadingMoreHomeVideos = false;

    setState(() {
      selected = category;
      loading = true;
      error = null;
      videos = [];
    });

    try {
      final responses = await Future.wait(
        selectedLanguageCodes.map((code) async {
          final uri = Uri.parse(
            '$apiBaseUrl/home-videos',
          ).replace(queryParameters: {'category': category, 'language': code});
          final response = await http
              .get(uri)
              .timeout(const Duration(seconds: 20));
          if (response.statusCode != 200) {
            throw Exception('Server error: ${response.statusCode}');
          }
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          homePageTokens[code] = data['nextPageToken']?.toString();
          return (data['videos'] as List? ?? []).map((item) {
            final video = Map<String, dynamic>.from(item);
            video['_languageCode'] = code;
            return video;
          }).toList();
        }),
      );

      final list = <Map<String, dynamic>>[];
      for (final rawList in responses) {
        for (final item in rawList) {
          final video = Map<String, dynamic>.from(item);
          final id = video['videoId']?.toString() ?? '';
          if (id.isNotEmpty && loadedHomeVideoIds.add(id)) {
            list.add(video);
          }
        }
      }
      list.shuffle();

      if (!mounted || request != requestId) return;

      setState(() {
        videos = list;
        hasMoreHomeVideos = homePageTokens.values.any(
          (token) => token != null && token.isNotEmpty,
        );
        loading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onHomeScroll();
      });
    } catch (e) {
      if (!mounted || request != requestId) return;
      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  List<String> get selectedLanguageCodes {
    const codes = {
      'English': 'en',
      'Marathi': 'mr',
      'Hindi': 'hi',
      'Gujarati': 'gu',
      'Tamil': 'ta',
      'Telugu': 'te',
      'Kannada': 'kn',
      'Bangla': 'bn',
      'Malayalam': 'ml',
      'Punjabi': 'pa',
      'Urdu': 'ur',
      'Nepali': 'ne',
      'Odia': 'or',
      'Assamese': 'as',
      'Sanskrit': 'sa',
      'Kashmiri': 'ks',
      'Sindhi': 'sd',
      'Konkani': 'kok',
      'Manipuri': 'mni',
      'Bodo': 'brx',
      'Dogri': 'doi',
      'Maithili': 'mai',
      'Santali': 'sat',
      'French': 'fr',
      'Spanish': 'es',
    };
    final names = widget.languages.isEmpty
        ? [widget.language]
        : widget.languages;
    return names.map((name) => codes[name] ?? 'en').toSet().toList();
  }

  Future<void> loadMoreHomeVideos() async {
    if (!mounted || loading || isLoadingMoreHomeVideos || !hasMoreHomeVideos) {
      return;
    }

    final request = requestId;
    final category = selected;
    final pendingCodes = homePageTokens.entries
        .where((entry) => entry.value != null && entry.value!.isNotEmpty)
        .toList();
    if (pendingCodes.isEmpty) return;

    setState(() => isLoadingMoreHomeVideos = true);

    try {
      final responses = await Future.wait(
        pendingCodes.map((entry) async {
          final code = entry.key;
          final uri = Uri.parse('$apiBaseUrl/home-videos').replace(
            queryParameters: {
              'category': category,
              'language': code,
              'pageToken': entry.value!,
            },
          );
          final response = await http
              .get(uri)
              .timeout(const Duration(seconds: 20));
          if (response.statusCode != 200) {
            throw Exception('Server error: ${response.statusCode}');
          }
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          homePageTokens[code] = data['nextPageToken']?.toString();
          return (data['videos'] as List? ?? []).map((item) {
            final video = Map<String, dynamic>.from(item);
            video['_languageCode'] = code;
            return video;
          }).toList();
        }),
      );

      final newVideos = <Map<String, dynamic>>[];
      for (final rawList in responses) {
        for (final item in rawList) {
          final video = Map<String, dynamic>.from(item);
          final id = video['videoId']?.toString() ?? '';
          if (id.isNotEmpty && loadedHomeVideoIds.add(id)) {
            newVideos.add(video);
          }
        }
      }
      newVideos.shuffle();

      if (!mounted || request != requestId || category != selected) return;

      setState(() {
        videos.addAll(newVideos);
        hasMoreHomeVideos = homePageTokens.values.any(
          (token) => token != null && token.isNotEmpty,
        );
        isLoadingMoreHomeVideos = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onHomeScroll();
      });
    } catch (e) {
      debugPrint('HOME LOAD MORE ERROR: $e');
      if (!mounted || request != requestId) return;
      setState(() => isLoadingMoreHomeVideos = false);
    }
  }

  @override
  void dispose() {
    requestId++;
    homeScrollController.removeListener(_onHomeScroll);
    homeScrollController.dispose();
    super.dispose();
  }

  Future<void> openParentControls() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ParentLoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFF101014),
        foregroundColor: Colors.white,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 30,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF4F91), Color(0xFF7651E8)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 25,
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              'KidzShorts',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Parent Controls',
            onPressed: openParentControls,
            icon: const Icon(Icons.lock_outline_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              scrollDirection: Axis.horizontal,
              itemCount: homeCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (context, i) {
                final c = homeCategories[i];
                final active = selected == c;
                return ChoiceChip(
                  label: Text(c),
                  selected: active,
                  onSelected: (_) => loadHomeVideos(c),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: active ? const Color(0xFF25183F) : Colors.white,
                  ),
                  selectedColor: const Color(0xFFFFD45E),
                  backgroundColor: const Color(0xFF303036),
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFFFD45E)),
                  )
                : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            color: Colors.white70,
                            size: 42,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Videos load nahi zale',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            error!,
                            style: const TextStyle(color: Colors.white60),
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: () => loadHomeVideos(selected),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : videos.isEmpty
                ? const Center(
                    child: Text(
                      'No videos found. Try another category.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                : RefreshIndicator(
                    color: const Color(0xFFFFD45E),
                    onRefresh: () => loadHomeVideos(selected),
                    child: ListView.builder(
                      controller: homeScrollController,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      itemCount: videos.length + (hasMoreHomeVideos ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= videos.length) {
                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: isLoadingMoreHomeVideos
                                  ? const CircularProgressIndicator(
                                      color: Color(0xFFFFD45E),
                                    )
                                  : const SizedBox(height: 24),
                            ),
                          );
                        }
                        final video = videos[index];
                        final thumb = video['thumbnail']?.toString() ?? '';
                        final title =
                            video['title']?.toString() ?? 'Kids video';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(17),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HomeVideoPlayerScreen(
                                  video: video,
                                  videos: videos,
                                  childId: widget.activeChildId,
                                  userId: widget.userId,
                                  category: selected,
                                  dailyLimitMinutes: widget.dailyLimitMinutes,
                                  noScreenTimeLimit: widget.noScreenTimeLimit,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(17),
                                  child: AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        thumb.isNotEmpty
                                            ? Image.network(
                                                thumb,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    Container(
                                                      color: const Color(
                                                        0xFF34313D,
                                                      ),
                                                      child: const Icon(
                                                        Icons
                                                            .video_library_rounded,
                                                        color: Colors.white54,
                                                        size: 45,
                                                      ),
                                                    ),
                                              )
                                            : Container(
                                                color: const Color(0xFF34313D),
                                              ),
                                        Align(
                                          alignment: Alignment.bottomRight,
                                          child: Container(
                                            margin: const EdgeInsets.all(10),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black87,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'PLAY',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xFFFF9CC5),
                                            Color(0xFF8D70F2),
                                          ],
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.child_friendly_rounded,
                                        color: Colors.white,
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${video['channelTitle'] ?? 'KidzShorts'} | Kids video',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.more_vert_rounded,
                                      color: Colors.white70,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _KidzBottomBar(
        selectedIndex: 0,
        onHome: () {},
        onShorts: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => KidsFeedScreen(
                language: widget.language,
                languages: widget.languages,
                categories: widget.categories,
                activeChildId: widget.activeChildId,
                userId: widget.userId,
                dailyLimitMinutes: widget.dailyLimitMinutes,
                noScreenTimeLimit: widget.noScreenTimeLimit,
              ),
            ),
          );
          if (mounted) loadHomeVideos(selected);
        },
      ),
    );
  }
}

Future<Map<String, int>> checkChildDailyScreenTime({
  required String userId,
  required String? childId,
  required int fallbackLimitMinutes,
  required bool fallbackUnlimited,
}) async {
  if (userId.isEmpty || childId == null || childId.isEmpty) {
    return {
      'limitMinutes': fallbackUnlimited ? 0 : fallbackLimitMinutes,
      'usedSeconds': 0,
    };
  }

  final settingsDoc = await parentSettingsRef(userId).get();
  final data = settingsDoc.data() ?? <String, dynamic>{};

  int limitMinutes = fallbackUnlimited
      ? 0
      : (data['screenTimeMinutes'] as num?)?.toInt() ?? fallbackLimitMinutes;

  final children = data['children'];
  if (children is List) {
    for (final item in children) {
      if (item is Map && item['id']?.toString() == childId) {
        final profileMinutes = item['screenTimeMinutes'];
        if (profileMinutes is num) {
          limitMinutes = profileMinutes.toInt();
        }
        break;
      }
    }
  }

  final now = DateTime.now();
  final dateKey =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  final usageDoc = await parentSettingsRef(userId)
      .collection('usage')
      .doc(childId)
      .collection('days')
      .doc(dateKey)
      .get();

  final usedSeconds =
      (usageDoc.data()?['screenTimeSeconds'] as num?)?.toInt() ?? 0;

  return {'limitMinutes': limitMinutes, 'usedSeconds': usedSeconds};
}

class ScreenTimeLimitScreen extends StatefulWidget {
  final String userId;
  final String? childId;

  const ScreenTimeLimitScreen({
    super.key,
    required this.userId,
    required this.childId,
  });

  @override
  State<ScreenTimeLimitScreen> createState() => _ScreenTimeLimitScreenState();
}

class _ScreenTimeLimitScreenState extends State<ScreenTimeLimitScreen>
    with RouteAware {
  ModalRoute<dynamic>? _subscribedRoute;
  bool _checkingSettings = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        kidzRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      kidzRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    _checkUpdatedLimit();
  }

  Future<void> _checkUpdatedLimit() async {
    if (_checkingSettings || !mounted) return;
    _checkingSettings = true;

    try {
      final settingsDoc = await parentSettingsRef(widget.userId).get();
      final data = settingsDoc.data() ?? <String, dynamic>{};

      int limitMinutes = (data['screenTimeMinutes'] as num?)?.toInt() ?? 30;

      final children = data['children'];
      if (children is List && widget.childId != null) {
        for (final item in children) {
          if (item is Map && item['id']?.toString() == widget.childId) {
            final profileMinutes = item['screenTimeMinutes'];
            if (profileMinutes is num) {
              limitMinutes = profileMinutes.toInt();
            }
            break;
          }
        }
      }

      int usedSeconds = 0;
      if (widget.childId != null && widget.childId!.isNotEmpty) {
        final now = DateTime.now();
        final dateKey =
            '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

        final usageDoc = await parentSettingsRef(widget.userId)
            .collection('usage')
            .doc(widget.childId)
            .collection('days')
            .doc(dateKey)
            .get();

        usedSeconds =
            (usageDoc.data()?['screenTimeSeconds'] as num?)?.toInt() ?? 0;
      }

      if (!mounted) return;

      if (limitMinutes == 0 || usedSeconds < limitMinutes * 60) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      debugPrint('Screen limit refresh failed: $error');
    } finally {
      _checkingSettings = false;
    }
  }

  Future<void> _openParentControl() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ParentLoginScreen()),
    );
  }

  @override
  void dispose() {
    kidzRouteObserver.unsubscribe(this);
    _subscribedRoute = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/screen_time_pastel_background.png',
              fit: BoxFit.cover,
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/teddy.png',
                          height: screenSize.height * 0.38,
                          width: screenSize.width * 0.92,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Today's Screen Time Limit Is Over",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF351477),
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          "You have used your screen time for today. Let's take a little break!",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF4B3973),
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 26),
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: ElevatedButton(
                            onPressed: _openParentControl,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF7043C7),
                              foregroundColor: Colors.black,
                              elevation: 5,
                              shadowColor: const Color(0x667043C7),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text(
                              'Parent Control',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeVideoPlayerScreen extends StatefulWidget {
  final Map<String, dynamic> video;
  final List<Map<String, dynamic>> videos;
  final String? childId;
  final String userId;
  final String category;
  final int dailyLimitMinutes;
  final bool noScreenTimeLimit;
  const HomeVideoPlayerScreen({
    super.key,
    required this.video,
    required this.videos,
    required this.childId,
    required this.userId,
    required this.category,
    required this.dailyLimitMinutes,
    required this.noScreenTimeLimit,
  });
  @override
  State<HomeVideoPlayerScreen> createState() => _HomeVideoPlayerScreenState();
}

class _HomeVideoPlayerScreenState extends State<HomeVideoPlayerScreen>
    with WidgetsBindingObserver {
  YoutubePlayerController? controller;
  bool _homePlayerReady = false;
  late Map<String, dynamic> _currentHomeVideo;
  List<Map<String, dynamic>> _homeSuggestionVideos = [];
  bool _isHomeBuffering = true;
  bool _isHomeFullscreen = false;
  bool _showHomeSuggestions = false;
  bool _showHomePlayPause = false;
  Timer? _homeOverlayTimer;

  void _refreshHomeSuggestions() {
    final currentId = _currentHomeVideo['videoId']?.toString();
    final language = _currentHomeVideo['_languageCode']?.toString();
    final candidates = widget.videos.where((video) {
      return video['videoId']?.toString() != currentId &&
          language != null &&
          video['_languageCode']?.toString() == language;
    }).map((video) => Map<String, dynamic>.from(video)).toList();
    candidates.shuffle();
    _homeSuggestionVideos = candidates.take(15).toList();
  }

  void _hideHomePlayerOverlays() {
    _homeOverlayTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _showHomePlayPause = false;
    });
  }

  void _handleHomePlayerTap(bool landscape) {
    if (!landscape && _showHomePlayPause && controller != null) {
      if (controller!.value.playerState == PlayerState.playing) {
        controller!.pauseVideo();
      } else {
        controller!.playVideo();
      }
    }

    setState(() {
      _showHomePlayPause = true;
      _showHomeSuggestions = landscape;
    });

    _homeOverlayTimer?.cancel();
    _homeOverlayTimer = Timer(
      const Duration(milliseconds: 800),
      _hideHomePlayerOverlays,
    );
  }

  DocumentReference<Map<String, dynamic>> _homeUsageDayRef() {
    final now = DateTime.now();
    final dateKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return parentSettingsRef(widget.userId)
        .collection('usage')
        .doc(widget.childId)
        .collection('days')
        .doc(dateKey);
  }

  Future<void> _flushHomeUsage({bool closeSession = false}) async {
    if (widget.childId == null || _homeUsageSaving) return;
    final seconds = _homeUsagePendingSeconds;
    final videoSeconds = _homeUsageVideoSeconds;
    final sessionSeconds = closeSession ? _homeUsageSessionSeconds : 0;
    final countVideo = !_homeUsageVideoCounted && videoSeconds >= 5;
    if (seconds == 0 && sessionSeconds == 0 && !countVideo) return;
    _homeUsageSaving = true;
    _homeUsagePendingSeconds = 0;
    if (closeSession) _homeUsageSessionSeconds = 0;
    if (countVideo) _homeUsageVideoCounted = true;
    try {
      final categoryKey = widget.category.replaceAll('.', '_');
      await _homeUsageDayRef().set({
        'date': DateTime.now().toIso8601String().substring(0, 10),
        'childId': widget.childId,
        'updatedAt': FieldValue.serverTimestamp(),
        if (seconds > 0) 'screenTimeSeconds': FieldValue.increment(seconds),
        if (seconds > 0)
          'categorySeconds': {categoryKey: FieldValue.increment(seconds)},
        if (countVideo)
          'watchedVideoIds': FieldValue.arrayUnion([
            _currentHomeVideo['videoId'].toString(),
          ]),
        if (countVideo)
          'watchedVideos': FieldValue.arrayUnion([
            {
              'videoId': _currentHomeVideo['videoId'].toString(),
              'title': _currentHomeVideo['title']?.toString() ?? '',
              'thumbnail': _currentHomeVideo['thumbnail']?.toString() ?? '',
              'category': widget.category,
            },
          ]),
        if (sessionSeconds > 0) ...{
          'totalSessionSeconds': FieldValue.increment(sessionSeconds),
          'sessionsCount': FieldValue.increment(1),
        },
      }, SetOptions(merge: true));
    } catch (error) {
      _homeUsagePendingSeconds += seconds;
      if (closeSession) _homeUsageSessionSeconds += sessionSeconds;
      if (countVideo) _homeUsageVideoCounted = false;
      debugPrint('Home usage save failed: $error');
    } finally {
      _homeUsageSaving = false;
    }
  }

  void _startHomeUsageTimer() {
    if (_homeUsageTickTimer?.isActive == true || _limitEnforcementInProgress)
      return;
    _homeUsageLastTick = DateTime.now();
    _homeUsageTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      final previous = _homeUsageLastTick;
      _homeUsageLastTick = now;
      if (!_homeUsageIsPlaying ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          previous == null)
        return;
      final elapsed = now.difference(previous).inSeconds;
      if (elapsed > 0 && elapsed <= 3) {
        _homeUsagePendingSeconds += elapsed;
        _homeUsageSessionSeconds += elapsed;
        _homeUsageVideoSeconds += elapsed;
        _homeUsedSeconds += elapsed;

        if (_homeDailyLimitMinutes > 0 &&
            _homeUsedSeconds >= _homeDailyLimitMinutes * 60) {
          _enforceHomeDailyLimit();
          return;
        }

        if (_homeUsagePendingSeconds >= 15) {
          _flushHomeUsage();
        }
      }
    });
  }

  void _stopHomeUsageTimer() {
    _homeUsageTickTimer?.cancel();
    _homeUsageTickTimer = null;
    _homeUsageLastTick = null;
  }

  StreamSubscription? _homePlayerSubscription;
  Timer? _homeUsageTickTimer;
  DateTime? _homeUsageLastTick;
  int _homeUsagePendingSeconds = 0;
  bool _homeUsageIsPlaying = false;
  int _homeUsageSessionSeconds = 0;
  int _homeUsageVideoSeconds = 0;
  bool _homeUsageSaving = false;
  bool _homeUsageVideoCounted = false;
  int _homeDailyLimitMinutes = 0;
  int _homeUsedSeconds = 0;
  bool _limitEnforcementInProgress = false;

  Future<void> _enforceHomeDailyLimit() async {
    if (_limitEnforcementInProgress || !mounted) return;
    _limitEnforcementInProgress = true;
    _homeUsageIsPlaying = false;
    _stopHomeUsageTimer();
    controller?.pauseVideo();

    while (_homeUsageSaving) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    await _flushHomeUsage();

    if (!mounted) return;

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScreenTimeLimitScreen(
          userId: widget.userId,
          childId: widget.childId,
        ),
      ),
    );

    if (!mounted) return;
    try {
      final status = await checkChildDailyScreenTime(
        userId: widget.userId,
        childId: widget.childId,
        fallbackLimitMinutes: widget.dailyLimitMinutes,
        fallbackUnlimited: widget.noScreenTimeLimit,
      );
      _homeDailyLimitMinutes =
          status['limitMinutes'] ?? widget.dailyLimitMinutes;
      _homeUsedSeconds = status['usedSeconds'] ?? _homeUsedSeconds;

      if (_homeDailyLimitMinutes == 0 ||
          _homeUsedSeconds < _homeDailyLimitMinutes * 60) {
        _limitEnforcementInProgress = false;
        controller?.playVideo();
      }
    } catch (error) {
      debugPrint('Home daily limit recheck failed: $error');
    }
  }

  Future<void> _initializeHomePlayer() async {
    try {
      final status = await checkChildDailyScreenTime(
        userId: widget.userId,
        childId: widget.childId,
        fallbackLimitMinutes: widget.dailyLimitMinutes,
        fallbackUnlimited: widget.noScreenTimeLimit,
      );

      final limitMinutes = status['limitMinutes'] ?? widget.dailyLimitMinutes;
      final usedSeconds = status['usedSeconds'] ?? 0;
      _homeDailyLimitMinutes = limitMinutes;
      _homeUsedSeconds = usedSeconds;

      if (limitMinutes > 0 && usedSeconds >= limitMinutes * 60) {
        if (!mounted) return;

        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScreenTimeLimitScreen(
              userId: widget.userId,
              childId: widget.childId,
            ),
          ),
        );
        if (!mounted) return;

        final updatedStatus = await checkChildDailyScreenTime(
          userId: widget.userId,
          childId: widget.childId,
          fallbackLimitMinutes: widget.dailyLimitMinutes,
          fallbackUnlimited: widget.noScreenTimeLimit,
        );
        final updatedLimit = updatedStatus['limitMinutes'] ?? limitMinutes;
        final updatedUsed = updatedStatus['usedSeconds'] ?? usedSeconds;
        if (updatedLimit > 0 && updatedUsed >= updatedLimit * 60) return;
      }

      if (!mounted) return;
      final id = _currentHomeVideo['videoId'].toString();
      final newController = YoutubePlayerController.fromVideoId(
        videoId: id,
        autoPlay: true,
        params: const YoutubePlayerParams(
          showControls: false,
          showFullscreenButton: false,
        ),
      );
      controller = newController;
      _homePlayerSubscription = newController.stream.listen((value) {
        if (value.playerState == PlayerState.buffering) {
          if (mounted && !_isHomeBuffering) {
            setState(() => _isHomeBuffering = true);
          }
        } else if (value.playerState == PlayerState.playing) {
          if (mounted) {
            setState(() {
              _isHomeBuffering = false;
            });
          }
          _homeUsageIsPlaying = true;
          _startHomeUsageTimer();
        } else if (value.playerState == PlayerState.paused ||
            value.playerState == PlayerState.ended) {
          if (mounted) setState(() => _isHomeBuffering = false);
          _homeUsageIsPlaying = false;
          _stopHomeUsageTimer();
          _flushHomeUsage();
        }
      });
      setState(() => _homePlayerReady = true);
    } catch (error) {
      debugPrint('Home daily limit check failed: $error');
      if (mounted) setState(() => _homePlayerReady = true);
    }
  }

  Future<void> _playHomeSuggestion(Map<String, dynamic> video) async {
    if (controller == null || !mounted) return;

    _homeUsageIsPlaying = false;
    _stopHomeUsageTimer();

    while (_homeUsageSaving) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    await _flushHomeUsage();

    _homeUsageVideoSeconds = 0;
    _homeUsageVideoCounted = false;
    _homeOverlayTimer?.cancel();

    if (!mounted) return;
    setState(() {
      _currentHomeVideo = Map<String, dynamic>.from(video);
      _isHomeBuffering = true;
      _showHomeSuggestions = false;
      _showHomePlayPause = false;
      _refreshHomeSuggestions();
    });

    controller!.loadVideoById(
      videoId: video['videoId'].toString(),
    );
  }
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentHomeVideo = Map<String, dynamic>.from(widget.video);
    _refreshHomeSuggestions();
    _initializeHomePlayer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _homeUsageIsPlaying = false;
      _stopHomeUsageTimer();
    }
  }

  @override
  void dispose() {
    _homeUsageIsPlaying = false;
    _stopHomeUsageTimer();
    _homeOverlayTimer?.cancel();
    _flushHomeUsage(closeSession: true);
    WidgetsBinding.instance.removeObserver(this);
    _homePlayerSubscription?.cancel();
    controller?.close();
    super.dispose();
  }

  Widget _buildPortraitHomeSuggestions() {
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: _homeSuggestionVideos.length,
      itemBuilder: (context, index) {
        final video = _homeSuggestionVideos[index];
        final thumbnail = video['thumbnail']?.toString() ?? '';
        return InkWell(
          onTap: () => _playHomeSuggestion(video),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: SizedBox(
                    width: 112,
                    height: 63,
                    child: thumbnail.isEmpty
                        ? Container(color: Colors.white12)
                        : Image.network(
                            thumbnail,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                Container(color: Colors.white12),
                          ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video['title']?.toString() ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        video['channelTitle']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLandscapeHomeSuggestions() {
    return SizedBox(
      height: 104,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        itemCount: _homeSuggestionVideos.length,
        itemBuilder: (context, index) {
          final video = _homeSuggestionVideos[index];
          final thumbnail = video['thumbnail']?.toString() ?? '';
          return InkWell(
            onTap: () => _playHomeSuggestion(video),
            child: Padding(
              padding: const EdgeInsets.only(right: 9),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 142,
                  height: 80,
                  child: thumbnail.isEmpty
                      ? Container(color: Colors.white12)
                      : Image.network(
                          thumbnail,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Container(color: Colors.white12),
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHomePlayerSurface(
    Widget player,
    bool landscape,
  ) {
    if (landscape) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerDown: (_) => _handleHomePlayerTap(true),
            child: player,
          ),
          if (_showHomePlayPause)
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Play/Pause',
                      color: Colors.white,
                      iconSize: 42,
                      onPressed: () {
                        if (controller == null) return;
                        if (controller!.value.playerState ==
                            PlayerState.playing) {
                          controller!.pauseVideo();
                        } else {
                          controller!.playVideo();
                        }
                        _homeOverlayTimer?.cancel();
                        _homeOverlayTimer = Timer(
                          const Duration(milliseconds: 800),
                          _hideHomePlayerOverlays,
                        );
                      },
                      icon: Icon(
                        controller?.value.playerState == PlayerState.playing
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                      ),
                    ),
                    Listener(
                      onPointerDown: (_) {
                        _homeOverlayTimer?.cancel();
                        _homeOverlayTimer = Timer(
                          const Duration(milliseconds: 800),
                          _hideHomePlayerOverlays,
                        );
                      },
                      child: const FullscreenButton(),
                    ),
                  ],
                ),
              ),
            ),
          if (_isHomeBuffering)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        player,
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _handleHomePlayerTap(false),
          ),
        ),
        if (_showHomePlayPause)
          Positioned(
            right: 8,
            bottom: 8,
            child: Listener(
              onPointerDown: (_) {
                _homeOverlayTimer?.cancel();
                _homeOverlayTimer = Timer(
                  const Duration(milliseconds: 800),
                  _hideHomePlayerOverlays,
                );
              },
              child: const FullscreenButton(),
            ),
          ),
        if (_isHomeBuffering)
          const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        if (_showHomePlayPause && controller != null)
          Center(
            child: Icon(
              controller!.value.playerState == PlayerState.playing
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_filled,
              color: Colors.white,
              size: 66,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: const Text('KidzShorts'),
    ),
    body: !_homePlayerReady
        ? const Center(child: CircularProgressIndicator())
        : controller == null
        ? const Center(
            child: Text(
              'Unable to verify screen time. Please try again.',
              style: TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          )
        : OrientationBuilder(
            builder: (context, orientation) {
              final landscape = orientation == Orientation.landscape;

              if (landscape) {
                return Column(
                  children: [
                    Expanded(
                      child: SizedBox.expand(
                        child: YoutubePlayer(
                          controller: controller!,
                          aspectRatio: 16 / 9,
                          onFullScreenChanged: (value) {
                            if (mounted) {
                              setState(() => _isHomeFullscreen = value);
                            }
                          },
                          builder: (context, player, ctrl) =>
                              _buildHomePlayerSurface(player, true),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 112,
                      child: _buildLandscapeHomeSuggestions(),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: YoutubePlayer(
                      controller: controller!,
                      aspectRatio: 16 / 9,
                      onFullScreenChanged: (value) {
                        if (mounted) {
                          setState(() => _isHomeFullscreen = value);
                        }
                      },
                      builder: (context, player, ctrl) =>
                          _buildHomePlayerSurface(player, false),
                    ),
                  ),
                  Expanded(child: _buildPortraitHomeSuggestions()),
                ],
              );
            },
          ),  );
}class _KidzBottomBar extends StatelessWidget {
  final int selectedIndex;
  final VoidCallback onHome;
  final VoidCallback onShorts;
  const _KidzBottomBar({
    required this.selectedIndex,
    required this.onHome,
    required this.onShorts,
  });
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF17171C),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 61,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onHome,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.home_rounded,
                      color: selectedIndex == 0
                          ? const Color(0xFFFFD45E)
                          : Colors.white60,
                    ),
                    Text(
                      'Home',
                      style: TextStyle(
                        color: selectedIndex == 0
                            ? const Color(0xFFFFD45E)
                            : Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: onShorts,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.smart_display_rounded,
                      color: selectedIndex == 1
                          ? const Color(0xFFFFD45E)
                          : Colors.white60,
                    ),
                    Text(
                      'Shorts',
                      style: TextStyle(
                        color: selectedIndex == 1
                            ? const Color(0xFFFFD45E)
                            : Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ============================================================
// KIDS SHORTS FEED
// ============================================================

class _ShortActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ShortActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.42),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 10,
              ),
            ],
          ),
          child: Icon(icon, color: color, size: 25),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            shadows: [Shadow(color: Colors.black, blurRadius: 5)],
          ),
        ),
      ],
    ),
  );
}

class KidsFeedScreen extends StatefulWidget {
  final List<String> categories;
  final String language;
  final List<String> languages;
  final String? activeChildId;
  final String userId;
  final int dailyLimitMinutes;
  final bool noScreenTimeLimit;

  const KidsFeedScreen({
    super.key,
    required this.categories,
    required this.language,
    this.languages = const [],
    this.activeChildId,
    required this.userId,
    required this.dailyLimitMinutes,
    required this.noScreenTimeLimit,
  });

  @override
  State<KidsFeedScreen> createState() => _KidsFeedScreenState();
}

class _KidsFeedScreenState extends State<KidsFeedScreen>
    with WidgetsBindingObserver, RouteAware {
  bool _accessibilityPromptShown = false;
  bool _resumeAfterParentControls = false;
  bool _resumeAfterAppBackground = false;
  ModalRoute<dynamic>? _subscribedRoute;
  final List<String> supportedCategories = [
    'Stories',
    'Learning',
    'Rhymes',
    'Dance',
    'Animals',
    'Drawing',
    'Science',
    'Good Habits',
  ];

  final PageController pageController = PageController();

  YoutubePlayerController? player;
  YoutubePlayerController? standbyPlayer;

  StreamSubscription? playerSubscription;
  Timer? controlsTimer;

  List<String> availableCategories = [];
  List<Map<String, dynamic>> videos = [];

  String selectedCategory = 'Rhymes';
  String? errorMessage;
  final Map<String, String?> feedPageTokens = {};
  String? standbyVideoId;

  int currentIndex = 0;
  int requestVersion = 0;

  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMoreVideos = true;
  bool isReplaying = false;
  bool showPlaybackControls = false;
  bool isPlaying = true;
  bool _isLiked = false;
  bool _isSaved = false;

  final Set<String> loadedVideoIds = {};

  Timer? _usageTickTimer;
  Timer? _usageSaveTimer;
  DateTime? _usageLastTick;
  int _usagePendingSeconds = 0;
  int _usageCurrentVideoSeconds = 0;
  int _usageSessionSeconds = 0;
  String? _usageCurrentVideoId;
  String? _usageCurrentVideoTitle;
  String? _usageCurrentCategory;
  bool _usageSessionClosed = false;
  final Set<String> _usageCountedVideoIds = {};
  final Set<String> _usagePendingWatchedVideoIds = {};
  final Map<String, Map<String, dynamic>> _usagePendingWatchedVideos = {};
  final Map<String, int> _usagePendingCategorySeconds = {};

  bool _usageSaving = false;
  bool _limitEnforcementInProgress = false;
  bool _feedLimitCheckInProgress = false;
  int _feedDailyLimitMinutes = 0;
  int _feedUsedSeconds = 0;

  DocumentReference<Map<String, dynamic>> _usageDayRef() {
    final now = DateTime.now();
    final dateKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    return parentSettingsRef(widget.userId)
        .collection('usage')
        .doc(widget.activeChildId)
        .collection('days')
        .doc(dateKey);
  }

  void _startUsageTracking() {
    if (widget.userId.isEmpty ||
        widget.activeChildId == null ||
        widget.activeChildId!.isEmpty) {
      return;
    }

    _usageLastTick = DateTime.now();
    _usageTickTimer?.cancel();
    _usageSaveTimer?.cancel();

    _usageTickTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _recordUsageTick(),
    );

    _usageSaveTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _flushUsageData(),
    );
  }

  void _recordUsageTick() {
    final now = DateTime.now();
    final previous = _usageLastTick;
    _usageLastTick = now;

    if (_limitEnforcementInProgress ||
        !isPlaying ||
        _subscribedRoute?.isCurrent != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        previous == null) {
      return;
    }

    final elapsed = now.difference(previous).inSeconds;
    if (elapsed <= 0 ||
        elapsed > 3 ||
        videos.isEmpty ||
        currentIndex < 0 ||
        currentIndex >= videos.length) {
      return;
    }

    final video = videos[currentIndex];
    final videoId = video['videoId']?.toString() ?? '';
    if (videoId.isEmpty) return;

    final category = selectedCategory;
    if (_usageCurrentVideoId != videoId) {
      _usageCurrentVideoId = videoId;
      _usageCurrentVideoTitle = video['title']?.toString() ?? '';
      _usageCurrentCategory = category;
      _usageCurrentVideoSeconds = 0;
    }

    _usagePendingSeconds += elapsed;
    _usageSessionSeconds += elapsed;
    _usageCurrentVideoSeconds += elapsed;
    _feedUsedSeconds += elapsed;
    _usagePendingCategorySeconds[category] =
        (_usagePendingCategorySeconds[category] ?? 0) + elapsed;

    if (_feedDailyLimitMinutes > 0 &&
        _feedUsedSeconds >= _feedDailyLimitMinutes * 60) {
      _enforceFeedDailyLimit();
      return;
    }

    if (_usageCurrentVideoSeconds >= 5 && _usageCountedVideoIds.add(videoId)) {
      _usagePendingWatchedVideoIds.add(videoId);
      _usagePendingWatchedVideos[videoId] = {
        'videoId': videoId,
        'title': _usageCurrentVideoTitle ?? '',
        'thumbnail': video['thumbnail']?.toString() ?? '',
        'category': _usageCurrentCategory ?? category,
      };
    }
  }

  Future<void> _flushUsageData({bool closeSession = false}) async {
    if (_usageSaving ||
        widget.userId.isEmpty ||
        widget.activeChildId == null ||
        widget.activeChildId!.isEmpty ||
        (closeSession && _usageSessionClosed)) {
      return;
    }

    final seconds = _usagePendingSeconds;
    final categorySeconds = Map<String, int>.from(_usagePendingCategorySeconds);
    final watchedIds = Set<String>.from(_usagePendingWatchedVideoIds);
    final watchedVideos = Map<String, Map<String, dynamic>>.from(
      _usagePendingWatchedVideos,
    );
    final sessionSeconds = closeSession ? _usageSessionSeconds : 0;

    if (seconds == 0 &&
        categorySeconds.isEmpty &&
        watchedIds.isEmpty &&
        sessionSeconds == 0) {
      if (closeSession) {
        _usageSessionClosed = true;
        _usageSessionSeconds = 0;
      }
      return;
    }

    _usageSaving = true;
    _usagePendingSeconds = 0;
    _usagePendingCategorySeconds.clear();
    _usagePendingWatchedVideoIds.clear();
    _usagePendingWatchedVideos.clear();

    try {
      final ref = _usageDayRef();
      final categoryUpdates = <String, dynamic>{};

      categorySeconds.forEach((key, value) {
        if (value > 0) {
          final safeKey = key.replaceAll('.', '_');
          categoryUpdates[safeKey] = FieldValue.increment(value);
        }
      });

      await ref.set({
        'date': DateTime.now().toIso8601String().substring(0, 10),
        'childId': widget.activeChildId,
        'updatedAt': FieldValue.serverTimestamp(),
        if (seconds > 0) 'screenTimeSeconds': FieldValue.increment(seconds),
        if (watchedIds.isNotEmpty)
          'watchedVideoIds': FieldValue.arrayUnion(watchedIds.toList()),
        if (watchedVideos.isNotEmpty)
          'watchedVideos': FieldValue.arrayUnion(watchedVideos.values.toList()),
        if (categoryUpdates.isNotEmpty) 'categorySeconds': categoryUpdates,
        if (sessionSeconds > 0) ...{
          'totalSessionSeconds': FieldValue.increment(sessionSeconds),
          'sessionsCount': FieldValue.increment(1),
        },
      }, SetOptions(merge: true));

      if (closeSession) {
        _usageSessionSeconds = 0;
        _usageSessionClosed = true;
      }
    } catch (error) {
      _usagePendingSeconds += seconds;
      categorySeconds.forEach((key, value) {
        _usagePendingCategorySeconds[key] =
            (_usagePendingCategorySeconds[key] ?? 0) + value;
      });
      _usagePendingWatchedVideoIds.addAll(watchedIds);
      _usagePendingWatchedVideos.addAll(watchedVideos);
      debugPrint('Usage tracking save failed: $error');
    } finally {
      _usageSaving = false;
    }
  }

  Future<void> _enforceFeedDailyLimit() async {
    if (_limitEnforcementInProgress || !mounted) return;

    _limitEnforcementInProgress = true;
    isPlaying = false;
    player?.pauseVideo();
    cancelControlsTimer();

    try {
      while (_usageSaving) {
        await Future.delayed(const Duration(milliseconds: 100));
      }

      for (int attempt = 0; attempt < 3; attempt++) {
        if (_usagePendingSeconds == 0 &&
            _usagePendingCategorySeconds.isEmpty &&
            _usagePendingWatchedVideoIds.isEmpty) {
          break;
        }

        await _flushUsageData();

        while (_usageSaving) {
          await Future.delayed(const Duration(milliseconds: 100));
        }

        if (_usagePendingSeconds > 0 ||
            _usagePendingCategorySeconds.isNotEmpty ||
            _usagePendingWatchedVideoIds.isNotEmpty) {
          await Future.delayed(const Duration(milliseconds: 300));
        }
      }

      if (!mounted) return;

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ScreenTimeLimitScreen(
            userId: widget.userId,
            childId: widget.activeChildId,
          ),
        ),
      );

      if (!mounted) return;

      final status = await checkChildDailyScreenTime(
        userId: widget.userId,
        childId: widget.activeChildId,
        fallbackLimitMinutes: widget.dailyLimitMinutes,
        fallbackUnlimited: widget.noScreenTimeLimit,
      );

      _feedDailyLimitMinutes =
          status['limitMinutes'] ?? widget.dailyLimitMinutes;
      _feedUsedSeconds = status['usedSeconds'] ?? _feedUsedSeconds;

      if (_feedDailyLimitMinutes == 0 ||
          _feedUsedSeconds < _feedDailyLimitMinutes * 60) {
        _limitEnforcementInProgress = false;
        if (player != null && mounted) {
          player!.playVideo();
          setState(() {
            isPlaying = true;
          });
        }
      }
    } catch (error) {
      debugPrint('Feed daily limit enforcement failed: $error');
    }
  }

  String get languageCode {
    const languageCodes = {
      'English': 'en',
      'Marathi': 'mr',
      'Hindi': 'hi',
      'Gujarati': 'gu',
      'Tamil': 'ta',
      'Telugu': 'te',
      'Kannada': 'kn',
      'Bangla': 'bn',
      'Malayalam': 'ml',
      'Punjabi': 'pa',
      'Urdu': 'ur',
      'Nepali': 'ne',
      'Odia': 'or',
      'Assamese': 'as',
      'Sanskrit': 'sa',
      'Kashmiri': 'ks',
      'Sindhi': 'sd',
      'Konkani': 'kok',
      'Manipuri': 'mni',
      'Bodo': 'brx',
      'Dogri': 'doi',
      'Maithili': 'mai',
      'Santali': 'sat',
      'French': 'fr',
      'Spanish': 'es',
    };

    return languageCodes[widget.language] ?? 'en';
  }

  Future<void> _initializeFeedWithDailyLimit() async {
    if (_feedLimitCheckInProgress || !mounted) return;
    _feedLimitCheckInProgress = true;

    try {
      if (widget.userId.isEmpty ||
          widget.activeChildId == null ||
          widget.activeChildId!.isEmpty) {
        throw Exception('Child profile is unavailable.');
      }

      var status = await checkChildDailyScreenTime(
        userId: widget.userId,
        childId: widget.activeChildId,
        fallbackLimitMinutes: widget.dailyLimitMinutes,
        fallbackUnlimited: widget.noScreenTimeLimit,
      );

      _feedDailyLimitMinutes =
          status['limitMinutes'] ?? widget.dailyLimitMinutes;
      _feedUsedSeconds = status['usedSeconds'] ?? 0;

      if (_feedDailyLimitMinutes > 0 &&
          _feedUsedSeconds >= _feedDailyLimitMinutes * 60) {
        if (!mounted) return;

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScreenTimeLimitScreen(
              userId: widget.userId,
              childId: widget.activeChildId,
            ),
          ),
        );

        if (!mounted) return;

        status = await checkChildDailyScreenTime(
          userId: widget.userId,
          childId: widget.activeChildId,
          fallbackLimitMinutes: widget.dailyLimitMinutes,
          fallbackUnlimited: widget.noScreenTimeLimit,
        );

        _feedDailyLimitMinutes =
            status['limitMinutes'] ?? widget.dailyLimitMinutes;
        _feedUsedSeconds = status['usedSeconds'] ?? 0;

        if (_feedDailyLimitMinutes > 0 &&
            _feedUsedSeconds >= _feedDailyLimitMinutes * 60) {
          return;
        }
      }

      if (!mounted) return;

      _startUsageTracking();
      fetchVideos(selectedCategory);
    } catch (error) {
      debugPrint('Feed initial daily limit check failed: $error');
      if (mounted) {
        setState(() {
          errorMessage = 'Unable to verify screen time. Ask a parent for help.';
          isLoading = false;
        });
      }
    } finally {
      _feedLimitCheckInProgress = false;
    }
  }

  List<String> get selectedLanguageCodes {
    const codes = {
      'English': 'en',
      'Marathi': 'mr',
      'Hindi': 'hi',
      'Gujarati': 'gu',
      'Tamil': 'ta',
      'Telugu': 'te',
      'Kannada': 'kn',
      'Bangla': 'bn',
      'Malayalam': 'ml',
      'Punjabi': 'pa',
      'Urdu': 'ur',
      'Nepali': 'ne',
      'Odia': 'or',
      'Assamese': 'as',
      'Sanskrit': 'sa',
      'Kashmiri': 'ks',
      'Sindhi': 'sd',
      'Konkani': 'kok',
      'Manipuri': 'mni',
      'Bodo': 'brx',
      'Dogri': 'doi',
      'Maithili': 'mai',
      'Santali': 'sat',
      'French': 'fr',
      'Spanish': 'es',
    };
    final names = widget.languages.isEmpty
        ? [widget.language]
        : widget.languages;
    return names.map((name) => codes[name] ?? 'en').toSet().toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _activateKidsModeProtection(showPermissionPrompt: false);
    });

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    availableCategories = widget.categories
        .where((category) => supportedCategories.contains(category))
        .toList();

    if (availableCategories.isEmpty) {
      availableCategories = ['Rhymes'];
    }

    selectedCategory = availableCategories.first;
    _initializeFeedWithDailyLimit();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final route = ModalRoute.of(context);
    if (route != null && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        kidzRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      kidzRouteObserver.subscribe(this, route);
    }
  }

  // A parent screen (PIN, dashboard, settings or child profile) covers the
  // feed without changing the app lifecycle. Pause BOTH YouTube players.
  @override
  void didPushNext() {
    _resumeAfterParentControls = isPlaying;
    _flushUsageData();
    pauseAllPlayers();
    if (mounted) {
      setState(() {
        isPlaying = false;
        showPlaybackControls = false;
      });
    }
  }

  Future<void> _recheckFeedLimitBeforeResume({
    required bool shouldResume,
  }) async {
    if (!mounted ||
        _limitEnforcementInProgress ||
        !shouldResume ||
        _feedLimitCheckInProgress) {
      return;
    }

    _feedLimitCheckInProgress = true;
    try {
      final status = await checkChildDailyScreenTime(
        userId: widget.userId,
        childId: widget.activeChildId,
        fallbackLimitMinutes: widget.dailyLimitMinutes,
        fallbackUnlimited: widget.noScreenTimeLimit,
      );

      if (!mounted) return;

      _feedDailyLimitMinutes =
          status['limitMinutes'] ?? widget.dailyLimitMinutes;
      _feedUsedSeconds = status['usedSeconds'] ?? _feedUsedSeconds;

      if (_feedDailyLimitMinutes > 0 &&
          _feedUsedSeconds >= _feedDailyLimitMinutes * 60) {
        _feedLimitCheckInProgress = false;
        await _enforceFeedDailyLimit();
        return;
      }

      if (_subscribedRoute?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          player != null) {
        player!.playVideo();
        setState(() => isPlaying = true);
      }
    } catch (error) {
      debugPrint('Feed resume limit check failed: $error');
    } finally {
      _feedLimitCheckInProgress = false;
    }
  }

  // Resume only after checking the latest saved daily limit.
  @override
  void didPopNext() {
    final shouldResume = _resumeAfterParentControls;
    _resumeAfterParentControls = false;
    _recheckFeedLimitBeforeResume(shouldResume: shouldResume);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _resumeAfterAppBackground = isPlaying;
      _flushUsageData();
      pauseAllPlayers();
      if (mounted && isPlaying) {
        setState(() => isPlaying = false);
      }
      return;
    }

    if (state == AppLifecycleState.resumed) {
      // Recheck daily limit before resuming after app background.
      final shouldResume =
          _resumeAfterAppBackground && _subscribedRoute?.isCurrent == true;
      _resumeAfterAppBackground = false;

      if (shouldResume) {
        _recheckFeedLimitBeforeResume(shouldResume: true);
      }

      _activateKidsModeProtection(showPermissionPrompt: false);
    }
  }

  void pauseAllPlayers() {
    player?.pauseVideo();
    standbyPlayer?.pauseVideo();
  }

  Future<void> _activateKidsModeProtection({
    bool showPermissionPrompt = true,
  }) async {
    try {
      final serviceEnabled =
          await kidsModeChannel.invokeMethod<bool>('isAccessibilityEnabled') ??
          false;

      if (serviceEnabled) {
        await kidsModeChannel.invokeMethod<void>('setProtectionEnabled', {
          'enabled': true,
        });
        return;
      }

      await kidsModeChannel.invokeMethod<void>('setProtectionEnabled', {
        'enabled': false,
      });

      if (!showPermissionPrompt || !mounted || _accessibilityPromptShown) {
        return;
      }

      _accessibilityPromptShown = true;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Enable Kids Mode Protection'),
            content: const Text(
              'To bring KidzShorts back when Home or another app is opened, '
              'enable the KidzShorts Accessibility Service in Android Settings. '
              'This permission is used only for Kids Mode protection.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Later'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    await kidsModeChannel.invokeMethod<void>(
                      'openAccessibilitySettings',
                    );
                  } catch (e) {
                    debugPrint('OPEN ACCESSIBILITY SETTINGS ERROR: $e');
                  }
                },
                child: const Text('Open Settings'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      debugPrint('KIDS MODE ACTIVATION ERROR: $e');
    }
  }

  void cancelControlsTimer() {
    controlsTimer?.cancel();
    controlsTimer = null;
  }

  void showControlsTemporarily() {
    if (!mounted) return;

    cancelControlsTimer();

    setState(() {
      showPlaybackControls = true;
    });

    controlsTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;

      setState(() {
        showPlaybackControls = false;
      });
    });
  }

  void togglePlayback() {
    if (_limitEnforcementInProgress) return;

    final currentPlayer = player;
    if (currentPlayer == null) return;

    if (isPlaying) {
      currentPlayer.pauseVideo();
    } else {
      currentPlayer.playVideo();
    }

    setState(() {
      isPlaying = !isPlaying;
    });

    showControlsTemporarily();
  }

  void closePlayers() {
    playerSubscription?.cancel();
    playerSubscription = null;

    cancelControlsTimer();

    player?.close();
    player = null;

    standbyPlayer?.close();
    standbyPlayer = null;
    standbyVideoId = null;
  }

  void listenToActivePlayer(YoutubePlayerController controller) {
    playerSubscription?.cancel();

    playerSubscription = controller.stream.listen((value) {
      if (!mounted) return;

      if (value.playerState == PlayerState.playing) {
        if (!isPlaying) {
          setState(() => isPlaying = true);
        }
      } else if (value.playerState == PlayerState.paused) {
        if (isPlaying) {
          setState(() => isPlaying = false);
        }
      }

      if (value.playerState == PlayerState.ended &&
          !isReplaying &&
          !_limitEnforcementInProgress) {
        replayCurrentVideo();
      }
    });
  }

  YoutubePlayerController createController(
    String videoId, {
    required bool autoPlay,
  }) {
    return YoutubePlayerController.fromVideoId(
      videoId: videoId,
      autoPlay: autoPlay,
      params: const YoutubePlayerParams(
        showControls: false,
        showFullscreenButton: false,
        mute: false,
      ),
    );
  }

  void createPlayer(String videoId) {
    closePlayers();

    final newPlayer = createController(videoId, autoPlay: true);

    player = newPlayer;
    isPlaying = true;

    listenToActivePlayer(newPlayer);

    if (mounted) {
      setState(() {});
    }

    prepareNextVideo(currentIndex);
  }

  void prepareNextVideo(int index) {
    if (!mounted) return;

    final nextIndex = index + 1;

    if (nextIndex >= videos.length) {
      return;
    }

    final nextId = videos[nextIndex]['videoId']?.toString() ?? '';

    if (nextId.isEmpty) return;
    if (standbyVideoId == nextId && standbyPlayer != null) return;

    standbyPlayer?.close();
    standbyPlayer = null;
    standbyVideoId = null;

    final preparedPlayer = createController(nextId, autoPlay: false);

    standbyPlayer = preparedPlayer;
    standbyVideoId = nextId;

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> fetchVideos(String category) async {
    if (_limitEnforcementInProgress) return;
    if (!mounted) return;

    _flushUsageData();
    final currentRequest = ++requestVersion;

    closePlayers();

    loadedVideoIds.clear();
    feedPageTokens.clear();
    hasMoreVideos = true;
    isLoadingMore = false;
    isReplaying = false;
    showPlaybackControls = false;

    setState(() {
      selectedCategory = category;
      isLoading = true;
      errorMessage = null;
      videos = [];
      currentIndex = 0;
    });

    try {
      final responses = await Future.wait(
        selectedLanguageCodes.map((code) async {
          final uri = Uri.parse(
            '$apiBaseUrl/videos',
          ).replace(queryParameters: {'category': category, 'language': code});
          final response = await http
              .get(uri)
              .timeout(const Duration(seconds: 20));
          if (response.statusCode != 200) {
            throw Exception('Server error: ${response.statusCode}');
          }
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          feedPageTokens[code] = data['nextPageToken']?.toString();
          return (data['videos'] as List? ?? []);
        }),
      );

      final result = <Map<String, dynamic>>[];
      for (final rawList in responses) {
        for (final item in rawList) {
          final video = Map<String, dynamic>.from(item);
          final id = video['videoId']?.toString() ?? '';
          if (id.isNotEmpty && loadedVideoIds.add(id)) {
            result.add(video);
          }
        }
      }
      result.shuffle();

      if (result.isEmpty) {
        throw Exception('No videos found');
      }

      if (!mounted || currentRequest != requestVersion) return;

      setState(() {
        videos = result;
        hasMoreVideos = feedPageTokens.values.any(
          (token) => token != null && token.isNotEmpty,
        );
        currentIndex = 0;
        isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || currentRequest != requestVersion) return;

        if (pageController.hasClients) {
          pageController.jumpToPage(0);
        }

        if (videos.isNotEmpty) {
          createPlayer(videos[0]['videoId'].toString());

          if (videos.length <= 5) {
            loadMoreVideos();
          }
        }
      });
    } catch (e) {
      debugPrint('FETCH VIDEO ERROR: $e');

      if (!mounted || currentRequest != requestVersion) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  Future<void> loadMoreVideos() async {
    if (_limitEnforcementInProgress ||
        !mounted ||
        isLoadingMore ||
        !hasMoreVideos) {
      return;
    }

    final currentRequest = requestVersion;
    final categoryAtRequest = selectedCategory;
    final pendingCodes = feedPageTokens.entries
        .where((entry) => entry.value != null && entry.value!.isNotEmpty)
        .toList();
    if (pendingCodes.isEmpty) return;

    setState(() => isLoadingMore = true);

    try {
      final responses = await Future.wait(
        pendingCodes.map((entry) async {
          final code = entry.key;
          final uri = Uri.parse('$apiBaseUrl/videos').replace(
            queryParameters: {
              'category': categoryAtRequest,
              'language': code,
              'pageToken': entry.value!,
            },
          );
          final response = await http
              .get(uri)
              .timeout(const Duration(seconds: 20));
          if (response.statusCode != 200) {
            throw Exception('Server error: ${response.statusCode}');
          }
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          feedPageTokens[code] = data['nextPageToken']?.toString();
          return (data['videos'] as List? ?? []);
        }),
      );

      final newVideos = <Map<String, dynamic>>[];
      for (final rawList in responses) {
        for (final item in rawList) {
          final video = Map<String, dynamic>.from(item);
          final id = video['videoId']?.toString() ?? '';
          if (id.isNotEmpty && loadedVideoIds.add(id)) {
            newVideos.add(video);
          }
        }
      }
      newVideos.shuffle();

      if (!mounted ||
          currentRequest != requestVersion ||
          categoryAtRequest != selectedCategory) {
        return;
      }

      setState(() {
        videos.addAll(newVideos);
        hasMoreVideos = feedPageTokens.values.any(
          (token) => token != null && token.isNotEmpty,
        );
        isLoadingMore = false;
      });

      prepareNextVideo(currentIndex);
    } catch (e) {
      debugPrint('LOAD MORE ERROR: $e');

      if (!mounted || currentRequest != requestVersion) return;

      setState(() => isLoadingMore = false);
    }
  }

  void replayCurrentVideo() {
    if (_limitEnforcementInProgress) return;

    final currentPlayer = player;

    if (currentPlayer == null || !mounted) return;

    isReplaying = true;

    currentPlayer.seekTo(seconds: 0);
    currentPlayer.playVideo();

    isPlaying = true;

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        isReplaying = false;
      }
    });
  }

  void _playVideoAfterSwipe(
    YoutubePlayerController targetPlayer,
    String expectedVideoId,
  ) {
    // The hidden preloaded YouTube iframe can need a short moment after it is
    // attached as the active widget. Retry playVideo so the swipe always
    // starts playback once the iframe is ready.
    const retryDelays = [
      Duration(milliseconds: 250),
      Duration(milliseconds: 700),
      Duration(milliseconds: 1300),
    ];

    if (_limitEnforcementInProgress) return;
    targetPlayer.playVideo();

    for (final delay in retryDelays) {
      Future.delayed(delay, () {
        if (_limitEnforcementInProgress ||
            !mounted ||
            !identical(player, targetPlayer) ||
            currentIndex < 0 ||
            currentIndex >= videos.length ||
            videos[currentIndex]['videoId'].toString() != expectedVideoId ||
            _subscribedRoute?.isCurrent == false ||
            WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed) {
          return;
        }
        targetPlayer.playVideo();
      });
    }
  }

  void changeVideo(int index) {
    if (_limitEnforcementInProgress) return;
    if (!mounted || index < 0 || index >= videos.length) return;
    if (index == currentIndex) return;

    final videoId = videos[index]['videoId'].toString();

    _flushUsageData();
    cancelControlsTimer();

    setState(() {
      currentIndex = index;
      isReplaying = false;
      showPlaybackControls = false;
      isPlaying = true;
      _isLiked = false;
      _isSaved = false;
    });

    if (standbyPlayer != null && standbyVideoId == videoId) {
      final oldPlayer = player;
      final newPlayer = standbyPlayer!;

      playerSubscription?.cancel();
      playerSubscription = null;

      // Stop the previous iframe before promoting the prepared iframe.
      oldPlayer?.pauseVideo();

      player = newPlayer;
      standbyPlayer = null;
      standbyVideoId = null;

      listenToActivePlayer(newPlayer);
      oldPlayer?.close();

      setState(() {});

      // Explicitly start the promoted preloaded video (it was created with
      // autoPlay:false). Retry after the widget/iframe is attached.
      _playVideoAfterSwipe(newPlayer, videoId);
      prepareNextVideo(index);
    } else {
      // Fallback: load the requested video into the current player, then
      // explicitly play it after the iframe receives the new video ID.
      final currentPlayer = player;
      if (currentPlayer != null) {
        currentPlayer.loadVideoById(videoId: videoId);
        _playVideoAfterSwipe(currentPlayer, videoId);
      } else {
        createPlayer(videoId);
      }

      setState(() {});
      prepareNextVideo(index);
    }

    if (videos.length - index <= 5) {
      loadMoreVideos();
    }
  }

  Future<void> openParentControls() async {
    // RouteAware.didPushNext pauses active + preloaded players.
    // Do not resume here: ParentLoginScreen replaces itself with the
    // ParentDashboard, so this Future may complete before the dashboard closes.
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ParentLoginScreen()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    kidzRouteObserver.unsubscribe(this);
    _subscribedRoute = null;
    requestVersion++;

    _usageTickTimer?.cancel();
    _usageSaveTimer?.cancel();
    _flushUsageData(closeSession: true);
    closePlayers();
    pageController.dispose();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) openParentControls();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF09090D),
        bottomNavigationBar: _KidzBottomBar(
          selectedIndex: 1,
          onHome: () => Navigator.pop(context),
          onShorts: () {},
        ),
        body: Column(
          children: [
            // Header is kept OUTSIDE the video viewport so it never covers
            // YouTube's own title overlay or the video content.
            Container(
              color: const Color(0xFF111116),
              padding: const EdgeInsets.fromLTRB(14, 7, 12, 7),
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 43,
                  child: Row(
                    children: [
                      Container(
                        width: 37,
                        height: 37,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF4F91), Color(0xFF7651E8)],
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'KidzShorts',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD45E),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Text(
                          'SHORTS',
                          style: TextStyle(
                            color: Color(0xFF39264F),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Material(
                        color: const Color(0xFF292936),
                        shape: const CircleBorder(),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Parent Controls',
                          onPressed: openParentControls,
                          icon: const Icon(
                            Icons.lock_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Category chips have their own row, not layered over the player.
            Container(
              height: 54,
              color: const Color(0xFF111116),
              alignment: Alignment.centerLeft,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                children: availableCategories.map((category) {
                  final selected = category == selectedCategory;
                  return Padding(
                    padding: const EdgeInsets.only(right: 9),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? const LinearGradient(
                                colors: [Color(0xFFFFD45E), Color(0xFFFFA94D)],
                              )
                            : null,
                        color: selected ? null : const Color(0xFF30303A),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: selected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          if (!selected) fetchVideos(category);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          child: Text(
                            category,
                            style: TextStyle(
                              color: selected
                                  ? const Color(0xFF39264F)
                                  : Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // The player and all overlays are constrained to this area only.
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFFFD45E),
                      ),
                    )
                  : errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(25),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Colors.white,
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Videos could not be loaded. Please try again.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => fetchVideos(selectedCategory),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : videos.isEmpty || player == null
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFFFD45E),
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: YoutubePlayer(
                            key: ValueKey(
                              'active_${videos[currentIndex]['videoId']}',
                            ),
                            controller: player!,
                            aspectRatio: screenSize.width / screenSize.height,
                            autoPlayWhenVisible: false,
                          ),
                        ),

                        if (standbyPlayer != null)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: 0,
                                child: YoutubePlayer(
                                  key: ValueKey('standby_$standbyVideoId'),
                                  controller: standbyPlayer!,
                                  aspectRatio:
                                      screenSize.width / screenSize.height,
                                  autoPlayWhenVisible: false,
                                ),
                              ),
                            ),
                          ),

                        Positioned.fill(
                          child: PageView.builder(
                            controller: pageController,
                            scrollDirection: Axis.vertical,
                            physics: const PageScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            itemCount: videos.length,
                            onPageChanged: changeVideo,
                            itemBuilder: (_, __) => const SizedBox.expand(),
                          ),
                        ),

                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: showControlsTemporarily,
                            child: const SizedBox.expand(),
                          ),
                        ),

                        // Bottom fade is limited to the video viewport.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 205,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.38),
                                    Colors.black.withValues(alpha: 0.86),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        if (showPlaybackControls)
                          Center(
                            child: GestureDetector(
                              onTap: togglePlayback,
                              child: Container(
                                width: 66,
                                height: 66,
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white70,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 42,
                                ),
                              ),
                            ),
                          ),

                        // Action rail sits above the details and bottom bar.
                        Positioned(
                          right: 10,
                          bottom: 150,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ShortActionButton(
                                icon: _isLiked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                label: _isLiked ? 'Liked' : 'Like',
                                color: _isLiked
                                    ? const Color(0xFFFF5B8A)
                                    : Colors.white,
                                onTap: () =>
                                    setState(() => _isLiked = !_isLiked),
                              ),
                              const SizedBox(height: 13),
                              _ShortActionButton(
                                icon: _isSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                label: _isSaved ? 'Saved' : 'Save',
                                color: _isSaved
                                    ? const Color(0xFFFFD45E)
                                    : Colors.white,
                                onTap: () =>
                                    setState(() => _isSaved = !_isSaved),
                              ),
                              const SizedBox(height: 13),
                              const _ShortActionButton(
                                icon: Icons.swipe_up_rounded,
                                label: 'Next',
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),

                        // Details are kept compact and clear of the action rail.
                        Positioned(
                          left: 14,
                          right: 82,
                          bottom: 20,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF7651E8),
                                      Color(0xFFFF4F91),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  '',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                videos[currentIndex]['title']?.toString() ??
                                    'Fun video for little explorers!',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black87,
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.verified_rounded,
                                    color: Color(0xFFFFD45E),
                                    size: 13,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      videos[currentIndex]['channelTitle']
                                              ?.toString() ??
                                          'KidzShorts',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
