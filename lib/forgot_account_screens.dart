import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

import 'firebase_options.dart';

const String _forgotApiUrl =
    'https://cloudflare-otp.kidzshortsapp.workers.dev';

const Color _forgotPurple = Color(0xFF7652D6);
const Color _forgotDark = Color(0xFF30234F);

void _forgotMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
InputDecoration _forgotInput(String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: _forgotPurple),
    filled: true,
    fillColor: const Color(0xFFF6F3FF),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide.none,
    ),
  );
}

Widget _forgotButton({
  required String label,
  required VoidCallback? onPressed,
  bool loading = false,
}) {
  return SizedBox(
    width: double.infinity,
    height: 55,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: _forgotPurple,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      child: loading
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
    ),
  );
}

Widget _forgotPage({
  required String title,
  required String subtitle,
  required List<Widget> children,
}) {
  return Scaffold(
    backgroundColor: const Color(0xFFF8F5FF),
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: _forgotDark,
      title: Text(title),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: _forgotPurple.withValues(alpha: 0.08),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.lock_reset_rounded,
                color: _forgotPurple,
                size: 55,
              ),
              const SizedBox(height: 15),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _forgotDark,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 26),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

// ============================================================
// FORGOT PASSWORD
// ============================================================

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final emailController = TextEditingController();
  final otpController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  String? challengeId;
  String? verificationToken;

  bool otpSent = false;
  bool otpVerified = false;
  bool isLoading = false;
  bool hidePassword = true;
  bool hideConfirmPassword = true;

  @override
  void dispose() {
    emailController.dispose();
    otpController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> sendOtp() async {
    final email = emailController.text.trim().toLowerCase();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _forgotMessage(context, 'Please enter a valid email address.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_forgotApiUrl/otp/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['challengeId'] != null) {
        setState(() {
          challengeId = data['challengeId'].toString();
          otpSent = true;
          otpVerified = false;
          verificationToken = null;
        });
        if (mounted) {
          _forgotMessage(context, 'OTP sent to your email. Please check your inbox.');
        }
      } else {
        _forgotMessage(
          context,
          data['error']?.toString() ?? 'Could not send OTP. Please try again.',
        );
      }
    } catch (e) {
      debugPrint('FORGOT PASSWORD SEND OTP ERROR: $e');
      if (mounted) {
        _forgotMessage(context, 'Could not send OTP. Check your internet and try again.');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> verifyOtp() async {
    final email = emailController.text.trim().toLowerCase();
    final otp = otpController.text.trim();

    if (challengeId == null ||
        !RegExp(r'^\d{6}$').hasMatch(otp)) {
      _forgotMessage(context, 'Please enter the valid 6-digit OTP.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_forgotApiUrl/otp/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'challengeId': challengeId,
          'otp': otp,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['verificationToken'] != null) {
        setState(() {
          verificationToken = data['verificationToken'].toString();
          otpVerified = true;
        });
        if (mounted) {
          _forgotMessage(context, 'Email OTP verified successfully.');
        }
      } else {
        _forgotMessage(
          context,
          data['error']?.toString() ?? 'OTP verification failed.',
        );
      }
    } catch (e) {
      debugPrint('FORGOT PASSWORD VERIFY OTP ERROR: $e');
      if (mounted) {
        _forgotMessage(context, 'Could not verify OTP. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> updatePassword() async {
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (!otpVerified || verificationToken == null) {
      _forgotMessage(context, 'Please verify your email OTP first.');
      return;
    }

    if (password.length < 6 || password.length > 128) {
      _forgotMessage(context, 'Password must contain 6 to 128 characters.');
      return;
    }

    if (password != confirmPassword) {
      _forgotMessage(context, 'Passwords do not match.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_forgotApiUrl/account/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': emailController.text.trim().toLowerCase(),
          'verificationToken': verificationToken,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true) {
        if (!mounted) return;
        _forgotMessage(
          context,
          data['message']?.toString() ??
              'Password updated successfully. Please log in.',
        );
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted) Navigator.of(context).pop();
      } else {
        _forgotMessage(
          context,
          data['error']?.toString() ?? 'Unable to update password. Please try again.',
        );
      }
    } catch (e) {
      debugPrint('FORGOT PASSWORD UPDATE ERROR: $e');
      if (mounted) {
        _forgotMessage(context, 'Unable to update password. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _forgotPage(
      title: 'Forgot Password?',
      subtitle: 'Verify your registered email and create a new password.',
      children: [
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          enabled: !otpVerified && !isLoading,
          decoration: _forgotInput('Registered Email', Icons.email_rounded),
        ),
        const SizedBox(height: 15),
        if (!otpSent)
          _forgotButton(
            label: 'Send Email OTP',
            loading: isLoading,
            onPressed: isLoading ? null : sendOtp,
          ),
        if (otpSent && !otpVerified) ...[
          TextField(
            controller: otpController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _forgotInput('6-Digit OTP', Icons.verified_user_rounded),
          ),
          const SizedBox(height: 10),
          _forgotButton(
            label: 'Verify OTP',
            loading: isLoading,
            onPressed: isLoading ? null : verifyOtp,
          ),
          TextButton(
            onPressed: isLoading ? null : sendOtp,
            child: const Text('Resend OTP'),
          ),
        ],
        if (otpVerified) ...[
          const Text(
            'Email verified successfully.',
            style: TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: passwordController,
            obscureText: hidePassword,
            decoration: _forgotInput('New Password', Icons.lock_rounded).copyWith(
              suffixIcon: IconButton(
                onPressed: () => setState(() => hidePassword = !hidePassword),
                icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
              ),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: confirmPasswordController,
            obscureText: hideConfirmPassword,
            decoration: _forgotInput('Re-enter New Password', Icons.lock_outline).copyWith(
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => hideConfirmPassword = !hideConfirmPassword,
                ),
                icon: Icon(
                  hideConfirmPassword ? Icons.visibility : Icons.visibility_off,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _forgotButton(
            label: 'Update Password',
            loading: isLoading,
            onPressed: isLoading ? null : updatePassword,
          ),
        ],
      ],
    );
  }
}

// ============================================================
// FORGOT EMAIL
// ============================================================

class ForgotEmailScreen extends StatefulWidget {
  const ForgotEmailScreen({super.key});

  @override
  State<ForgotEmailScreen> createState() => _ForgotEmailScreenState();
}

class _ForgotEmailScreenState extends State<ForgotEmailScreen> {
  final mobileController = TextEditingController();
  final otpController = TextEditingController();

  FirebaseAuth? phoneAuth;
  String? verificationId;
  String? retrievedEmail;

  bool otpSent = false;
  bool isLoading = false;
  bool isVerifying = false;

  @override
  void dispose() {
    mobileController.dispose();
    otpController.dispose();
    super.dispose();
  }

  Future<FirebaseAuth> _getSecondaryPhoneAuth() async {
    FirebaseApp phoneApp;

    try {
      phoneApp = Firebase.app('kidzshorts-phone-auth');
    } catch (_) {
      phoneApp = await Firebase.initializeApp(
        name: 'kidzshorts-phone-auth',
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    return FirebaseAuth.instanceFor(app: phoneApp);
  }

  Future<void> _sendPhoneOtp() async {
    final mobile = mobileController.text.trim();

    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile)) {
      _forgotMessage(context, 'Enter a valid 10-digit mobile number.');
      return;
    }

    setState(() {
      isLoading = true;
      retrievedEmail = null;
      otpSent = false;
      verificationId = null;
    });

    try {
      final auth = await _getSecondaryPhoneAuth();
      phoneAuth = auth;

      await auth.verifyPhoneNumber(
        phoneNumber: '+91$mobile',
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _completePhoneSignIn(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() => isLoading = false);
          _forgotMessage(
            context,
            e.message ?? 'Could not send SMS OTP. Please try again.',
          );
        },
        codeSent: (String id, int? resendToken) {
          if (!mounted) return;
          setState(() {
            verificationId = id;
            otpSent = true;
            isLoading = false;
          });
          _forgotMessage(context, 'SMS OTP sent to your mobile number.');
        },
        codeAutoRetrievalTimeout: (String id) {
          verificationId = id;
        },
      );
    } on FirebaseException catch (e) {
      debugPrint('FORGOT EMAIL PHONE AUTH ERROR: ${e.code} ${e.message}');
      if (mounted) {
        setState(() => isLoading = false);
        _forgotMessage(context, e.message ?? 'Phone verification failed.');
      }
    } catch (e) {
      debugPrint('FORGOT EMAIL SEND OTP ERROR: $e');
      if (mounted) {
        setState(() => isLoading = false);
        _forgotMessage(context, 'Could not send SMS OTP. Please try again.');
      }
    }
  }

  Future<void> _verifyPhoneOtp() async {
    final id = verificationId;
    final code = otpController.text.trim();

    if (id == null || !RegExp(r'^\d{6}$').hasMatch(code)) {
      _forgotMessage(context, 'Please enter the valid 6-digit SMS OTP.');
      return;
    }

    final auth = phoneAuth;
    if (auth == null) {
      _forgotMessage(context, 'Please request OTP again.');
      return;
    }

    setState(() => isVerifying = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: id,
        smsCode: code,
      );
      await _completePhoneSignIn(credential);
    } on FirebaseAuthException catch (e) {
      debugPrint('FORGOT EMAIL VERIFY ERROR: ${e.code} ${e.message}');
      if (mounted) {
        _forgotMessage(
          context,
          e.code == 'invalid-verification-code'
              ? 'Incorrect OTP. Please enter the correct OTP.'
              : e.message ?? 'Phone verification failed.',
        );
      }
    } catch (e) {
      debugPrint('FORGOT EMAIL VERIFY ERROR: $e');
      if (mounted) {
        _forgotMessage(context, 'Phone verification failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isVerifying = false);
    }
  }

  Future<void> _completePhoneSignIn(
    PhoneAuthCredential credential,
  ) async {
    final auth = phoneAuth;
    if (auth == null) return;

    if (mounted) {
      setState(() {
        isVerifying = true;
        isLoading = true;
      });
    }

    try {
      final userCredential = await auth.signInWithCredential(credential);
      final idToken = await userCredential.user?.getIdToken(true);

      if (idToken == null || idToken.isEmpty) {
        throw Exception('Phone verification token unavailable.');
      }

      final response = await http.post(
        Uri.parse('$_forgotApiUrl/account/forgot-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idToken': idToken}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true &&
          data['email'] != null) {
        if (!mounted) return;
        setState(() {
          retrievedEmail = data['email'].toString();
          otpSent = false;
        });
        _forgotMessage(context, 'Your registered email was found.');
      } else {
        _forgotMessage(
          context,
          data['error']?.toString() ?? 'Enter a valid mobile number.',
        );
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('FORGOT EMAIL AUTH ERROR: ${e.code} ${e.message}');
      if (mounted) {
        _forgotMessage(
          context,
          e.message ?? 'Mobile verification failed. Please try again.',
        );
      }
    } catch (e) {
      debugPrint('FORGOT EMAIL LOOKUP ERROR: $e');
      if (mounted) {
        _forgotMessage(context, 'Unable to retrieve email. Please try again.');
      }
    } finally {
      try {
        await auth.signOut();
      } catch (e) {
        debugPrint('SECONDARY PHONE AUTH SIGNOUT ERROR: $e');
      }
      if (mounted) {
        setState(() {
          isLoading = false;
          isVerifying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _forgotPage(
      title: 'Forgot Email?',
      subtitle: 'Verify your registered mobile number to find your email.',
      children: [
        TextField(
          controller: mobileController,
          keyboardType: TextInputType.phone,
          maxLength: 10,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          enabled: !otpSent && retrievedEmail == null && !isLoading,
          decoration: _forgotInput('Registered Mobile Number', Icons.phone_android_rounded),
        ),
        const SizedBox(height: 10),
        if (!otpSent && retrievedEmail == null)
          _forgotButton(
            label: 'Send SMS OTP',
            loading: isLoading,
            onPressed: isLoading ? null : _sendPhoneOtp,
          ),
        if (otpSent && retrievedEmail == null) ...[
          TextField(
            controller: otpController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _forgotInput('6-Digit SMS OTP', Icons.sms_rounded),
          ),
          const SizedBox(height: 10),
          _forgotButton(
            label: 'Verify & Find Email',
            loading: isVerifying || isLoading,
            onPressed: isVerifying || isLoading ? null : _verifyPhoneOtp,
          ),
          TextButton(
            onPressed: isLoading ? null : _sendPhoneOtp,
            child: const Text('Resend SMS OTP'),
          ),
        ],
        if (retrievedEmail != null) ...[
          const Icon(
            Icons.check_circle_rounded,
            color: Colors.green,
            size: 42,
          ),
          const SizedBox(height: 12),
          const Text(
            'Your registered email address:',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          SelectableText(
            retrievedEmail!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _forgotPurple,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 20),
          _forgotButton(
            label: 'Back to Login',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ],
    );
  }
}
