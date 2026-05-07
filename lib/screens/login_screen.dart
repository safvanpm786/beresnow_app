import 'package:flutter/material.dart';
import 'package:beresnow_app/services/supabase_service.dart';
import 'package:beresnow_app/services/firebase_auth_service.dart';
import 'package:beresnow_app/models/user_profile.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final SupabaseService _supabase = SupabaseService();
  final FirebaseAuthService _firebaseAuth = FirebaseAuthService();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  String _completePhoneNumber = '';
  String? _verificationId;
  
  bool isProUser = false;
  bool isLoginMode = true;
  bool isLoading = false;
  bool otpSent = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendOTP() async {
    if (_phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phone number')),
      );
      return;
    }

    try {
      if (_completePhoneNumber.isEmpty) {
         ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid phone number')),
        );
        setState(() => isLoading = false);
        return;
      }
      setState(() => isLoading = true);
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: _completePhoneNumber,
        codeSent: (verificationId) {
          setState(() {
            _verificationId = verificationId;
            otpSent = true;
            isLoading = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('OTP sent successfully via Firebase')),
            );
          }
        },
        verificationFailed: (message) {
          setState(() => isLoading = false);
          String userFriendlyMessage = message;
          if (message.contains('configuration-not-found') || message.contains('not-enabled')) {
            userFriendlyMessage = 'Authentication provider not enabled in Firebase Console. Please enable Phone Auth in the console.';
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Verification Failed: $userFriendlyMessage'),
                backgroundColor: Colors.redAccent,
                duration: const Duration(seconds: 5),
                action: SnackBarAction(label: 'Help', textColor: Colors.white, onPressed: () {}),
              ),
            );
          }
        },
      );
    } on FirebaseAuthException catch (e) {
      setState(() => isLoading = false);
      String errorMsg = e.message ?? 'Unknown error';
      if (e.code == 'configuration-not-found') {
        errorMsg = 'Phone Auth is not enabled in your Firebase Console.';
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Firebase Error: $errorMsg'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    }
  }

  Future<void> _handlePostSignIn(UserCredential userCredential) async {
    final user = userCredential.user;
    if (user == null) throw Exception("Firebase user is null");

    // Fetch or create profile using Supabase as our DB, keyed by Firebase UID
    UserProfile? profile = await _supabase.getCurrentProfileByUid(user.uid);

    if (profile == null) {
      // First time user, create profile
      profile = UserProfile(
        id: user.uid, // Map Firebase UID to Supabase Profile ID
        email: user.email ?? _emailController.text,
        fullName: user.displayName ?? _nameController.text,
        role: isProUser ? UserRole.pro : UserRole.customer,
        phoneNumber: user.phoneNumber ?? _completePhoneNumber,
        createdAt: DateTime.now(),
      );
      await _supabase.upsertProfile(profile);
    }

    if (!mounted) return;

    // Conditional Navigation
    if (profile.role == UserRole.pro) {
      if (!isLoginMode) {
        Navigator.pushReplacementNamed(context, '/pro_register');
      } else {
        Navigator.pushReplacementNamed(context, '/pro_dashboard');
      }
    } else {
      Navigator.pushReplacementNamed(context, '/customer_home');
    }
  }

  Future<void> _verifyAndLogin() async {
    if (_otpController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid 6-digit OTP')),
      );
      return;
    }

    if (_verificationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification ID missing. Try sending OTP again.')),
      );
      return;
    }

    setState(() => isLoading = true);
    try {
      final userCredential = await _firebaseAuth.verifyOtp(_verificationId!, _otpController.text);
      await _handlePostSignIn(userCredential);
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Verification failed: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 48.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
              // Logo Area
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF004AC6).withValues(alpha: 0.2),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const Icon(Icons.bolt, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 16),
              const Text(
                'BeresNow',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF004AC6),
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 40),

              // Role Selection
              const Text(
                'CHOOSE YOUR ROLE',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF434655), letterSpacing: 1.5),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F4F6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFC3C6D7).withValues(alpha: 0.1)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => isProUser = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !isProUser ? const Color(0xFF004AC6) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: !isProUser ? [
                              BoxShadow(color: const Color(0xFF004AC6).withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))
                            ] : null,
                          ),
                          alignment: Alignment.center,
                          child: Text('Normal User', style: TextStyle(fontWeight: FontWeight.bold, color: !isProUser ? Colors.white : const Color(0xFF434655))),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => isProUser = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isProUser ? const Color(0xFF004AC6) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: isProUser ? [
                              BoxShadow(color: const Color(0xFF004AC6).withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))
                            ] : null,
                          ),
                          alignment: Alignment.center,
                          child: Text('PRO User', style: TextStyle(fontWeight: FontWeight.bold, color: isProUser ? Colors.white : const Color(0xFF434655))),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Auth Mode Toggle
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F4F6),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => isLoginMode = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isLoginMode ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: isLoginMode ? [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                            ] : null,
                          ),
                          alignment: Alignment.center,
                          child: Text('Login', style: TextStyle(fontWeight: FontWeight.bold, color: isLoginMode ? const Color(0xFF004AC6) : const Color(0xFF434655))),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => isLoginMode = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !isLoginMode ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: !isLoginMode ? [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                            ] : null,
                          ),
                          alignment: Alignment.center,
                          child: Text('Sign Up', style: TextStyle(fontWeight: FontWeight.bold, color: !isLoginMode ? const Color(0xFF004AC6) : const Color(0xFF434655))),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Social Logins
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isLoading ? null : () async {
                        try {
                          setState(() => isLoading = true);
                          final userCredential = await _firebaseAuth.signInWithGoogle();
                          if (userCredential != null) {
                            await _handlePostSignIn(userCredential);
                          } else {
                            setState(() => isLoading = false);
                          }
                        } catch (e) {
                          setState(() => isLoading = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Google Sign-in error: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.g_mobiledata, size: 24, color: Colors.black87),
                      label: const Text('Google', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.white,
                        side: BorderSide(color: const Color(0xFFC3C6D7).withValues(alpha: 0.2)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isLoading ? null : () async {
                        try {
                          setState(() => isLoading = true);
                          final userCredential = await _firebaseAuth.signInWithApple();
                          if (userCredential != null) {
                            await _handlePostSignIn(userCredential);
                          } else {
                            setState(() => isLoading = false);
                          }
                        } catch (e) {
                          setState(() => isLoading = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Apple Sign-in error: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.apple, size: 24, color: Colors.black87),
                      label: const Text('Apple', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.white,
                        side: BorderSide(color: const Color(0xFFC3C6D7).withValues(alpha: 0.2)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Divider
              Row(
                children: [
                  Expanded(child: Container(height: 1, color: const Color(0xFFC3C6D7).withValues(alpha: 0.3))),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('OR PHONE NUMBER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF737686), letterSpacing: 1.2)),
                  ),
                  Expanded(child: Container(height: 1, color: const Color(0xFFC3C6D7).withValues(alpha: 0.3))),
                ],
              ),
              const SizedBox(height: 32),

              // Auth Fields Container
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                child: Column(
                  children: [
                    if (!isLoginMode) ...[
                      // Full Name
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 4.0, bottom: 8.0, top: 16.0),
                          child: Text('FULL NAME', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF434655), letterSpacing: 1.5)),
                        ),
                      ),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          hintText: 'Enter your full name',
                          prefixIcon: const Icon(Icons.person_outline, size: 20),
                          filled: true,
                          fillColor: const Color(0xFFE0E3E5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        ),
                      ),
                      // Email
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 4.0, bottom: 8.0, top: 16.0),
                          child: Text('EMAIL ADDRESS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF434655), letterSpacing: 1.5)),
                        ),
                      ),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          hintText: 'name@example.com',
                          prefixIcon: const Icon(Icons.alternate_email, size: 20),
                          filled: true,
                          fillColor: const Color(0xFFE0E3E5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        ),
                      ),
                    ],
                    // Phone Number
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(left: 4.0, bottom: 8.0, top: 16.0),
                        child: Text('PHONE NUMBER', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF434655), letterSpacing: 1.5)),
                      ),
                    ),
                    IntlPhoneField(
                      controller: _phoneController,
                      decoration: InputDecoration(
                        hintText: 'Phone Number',
                        hintStyle: TextStyle(color: const Color(0xFF737686).withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: const Color(0xFFE0E3E5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      ),
                      initialCountryCode: 'MY',
                      disableLengthCheck: true, // Prevents over-aggressive UI validation
                      onChanged: (phone) {
                        String num = phone.number;
                        if (num.startsWith('0')) {
                          num = num.substring(1);
                        }
                        _completePhoneNumber = '${phone.countryCode}$num';
                      },
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    if (!isLoginMode) ...[
                      // Password
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 4.0, bottom: 8.0, top: 16.0),
                          child: Text('PASSWORD', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF434655), letterSpacing: 1.5)),
                        ),
                      ),
                      TextField(
                        obscureText: true,
                        decoration: InputDecoration(
                          hintText: '••••••••',
                          prefixIcon: const Icon(Icons.lock_outline, size: 20),
                          filled: true,
                          fillColor: const Color(0xFFE0E3E5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Send OTP Button
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF004AC6), Color(0xFF2563EB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF004AC6).withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8)),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: isLoading ? null : _sendOTP,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isLoading)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      else ...[
                        Text(isLoginMode ? 'Send OTP' : 'Start Registering', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              const Divider(color: Color(0xFFC3C6D7)),
              const SizedBox(height: 32),

              // OTP Section
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(left: 4.0, bottom: 8.0),
                  child: Text('ENTER OTP', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF434655), letterSpacing: 1.5)),
                ),
              ),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16, letterSpacing: 8.0),
                decoration: InputDecoration(
                  counterText: "",
                  prefixIcon: const Icon(Icons.lock_open, color: Color(0xFF434655)),
                  hintText: '••••••',
                  hintStyle: TextStyle(color: const Color(0xFF737686).withValues(alpha: 0.5), letterSpacing: 8.0),
                  filled: true,
                  fillColor: const Color(0xFFE0E3E5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Haven't received it?", style: TextStyle(fontSize: 11, color: Color(0xFF434655), fontWeight: FontWeight.w500)),
                  TextButton(
                    onPressed: isLoading ? null : _sendOTP,
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    child: const Text('Resend', style: TextStyle(fontSize: 11, color: Color(0xFF004AC6), fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Verify & Login
              ElevButtonCustom(
                text: isLoginMode ? 'Verify & Login' : 'Create Account',
                icon: isLoginMode ? Icons.login : Icons.person_add,
                isLoading: isLoading,
                onPressed: isLoading ? () {} : _verifyAndLogin,
              ),
              const SizedBox(height: 32),

              // Email & Password Link
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.mail, color: Color(0xFF004AC6), size: 20),
                label: const Text('Login with Email & Password', style: TextStyle(color: Color(0xFF004AC6), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 48),

              // Footer
              Text.rich(
                TextSpan(
                  text: 'By continuing, you agree to our ',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF434655)),
                  children: [
                    const TextSpan(text: 'Terms of Service', style: TextStyle(fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
                    const TextSpan(text: ' and '),
                    const TextSpan(text: 'Privacy Policy', style: TextStyle(fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
                    const TextSpan(text: '.'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
          ),
        ),
      ),
    );
  }
}

class ElevButtonCustom extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isLoading;

  const ElevButtonCustom({
    super.key,
    required this.text,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: const Color(0xFF004AC6),
        boxShadow: [
          BoxShadow(color: const Color(0xFF004AC6).withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8)),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            else ...[
              Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(width: 8),
              Icon(icon, color: Colors.white, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
