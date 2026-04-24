// lib/Screens/auth/login_page.dart
// VELORA Login Page - MongoDB Authentication

import 'package:flutter/material.dart';
import '../../widgets/backgrounds/glitter_star_background.dart';
import '../../services/api_service.dart';
import '../../utils/navigation_service.dart';
import '../main/home_page.dart';
import 'signup_page.dart';
import 'forgot_password_page.dart';

class LoginPage extends StatefulWidget {
  // ── Testability hooks (all optional — production callers pass nothing) ────
  //
  // [onForgotPassword]: called instead of Navigator.push(ForgotPasswordPage).
  //   In tests, pass a simple callback so no real page is pushed.
  //
  // [onSignUp]: called instead of Navigator.pushReplacement(SignupPage).
  //   Same idea.
  //
  // [loginOverride]: replaces ApiService.login() when provided.
  //   In tests, pass a Completer-backed stub to freeze the loading state
  //   without any real network call.
  //   Must return the same shape ApiService.login() returns:
  //     { 'success': bool, 'message': String }
  //
  final VoidCallback? onForgotPassword;
  final VoidCallback? onSignUp;
  final Future<Map<String, dynamic>> Function(String email, String password)?
      loginOverride;

  const LoginPage({
    super.key,
    this.onForgotPassword,
    this.onSignUp,
    this.loginOverride,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email);
  }

  Future<void> _performLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Please fill in all fields', isError: true);
      return;
    }
    if (!_isValidEmail(email)) {
      _showSnackBar('Please enter a valid email', isError: true);
      return;
    }
    if (password.length < 6) {
      _showSnackBar('Password must be at least 6 characters', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Use the injected override in tests; real ApiService in production.
      final result = await (widget.loginOverride?.call(email, password) ??
          ApiService.login(email: email, password: password));

      setState(() => _isLoading = false);
      if (!mounted) return;

      if (result['success'] == true) {
        _showSnackBar(result['message'] as String, isError: false);
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            Navigator.of(context).pushReplacement(
              veloraRoute(HomePage(email: email)),
            );
          }
        });
      } else {
        _showSnackBar(result['message'] as String, isError: true);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        _showSnackBar('An unexpected error occurred', isError: true);
      }
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlitterStarBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: MediaQuery.of(context).size.height * 0.08,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                _buildLogo(),
                const SizedBox(height: 16),
                const Text(
                  'Login to Your Account',
                  style: TextStyle(
                    color: Color(0xFFda70d6),
                    fontSize: 14,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 50),
                _buildEmailField(),
                const SizedBox(height: 20),
                _buildPasswordField(),
                const SizedBox(height: 20),

                // Forgot Password
                Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isLoading
                          ? null
                          : () {
                              // Use injected callback in tests; real nav in prod.
                              if (widget.onForgotPassword != null) {
                                widget.onForgotPassword!();
                              } else {
                                Navigator.push(
                                  context,
                                  veloraRoute(const ForgotPasswordPage()),
                                );
                              }
                            },
                      splashColor:
                          const Color(0xFFda70d6).withValues(alpha: 0.2),
                      highlightColor: Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 8),
                        child: Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: _isLoading
                                ? Colors.grey
                                : const Color(0xFFda70d6),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                _buildLoginButton(),
                const SizedBox(height: 20),

                // Sign Up link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account? ",
                      style: TextStyle(color: Color(0xFF8b8b9a), fontSize: 14),
                    ),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _isLoading
                            ? null
                            : () {
                                // Use injected callback in tests; real nav in prod.
                                if (widget.onSignUp != null) {
                                  widget.onSignUp!();
                                } else {
                                  Navigator.pushReplacement(
                                    context,
                                    veloraRoute(const SignupPage()),
                                  );
                                }
                              },
                        splashColor:
                            const Color(0xFFda70d6).withValues(alpha: 0.2),
                        highlightColor: Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          child: Text(
                            'Sign Up',
                            style: TextStyle(
                              color: _isLoading
                                  ? Colors.grey
                                  : const Color(0xFFda70d6),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return ShaderMask(
      shaderCallback: (bounds) {
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFe6b8ff),
            Color(0xFFda70d6),
            Color(0xFF3a1f47),
          ],
          stops: [0.0, 0.5, 1.0],
        ).createShader(bounds);
      },
      child: const Text(
        'VELORA',
        style: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          color: Colors.white,
          letterSpacing: 3,
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return TextField(
      controller: _emailController,
      enabled: !_isLoading,
      keyboardType: TextInputType.emailAddress,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Enter your email',
        hintStyle: const TextStyle(color: Color(0xFF8b8b9a)),
        prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFFda70d6)),
        filled: true,
        fillColor: const Color(0xFF1a1a2e),
        border: _buildBorder(),
        enabledBorder: _buildBorder(isEnabled: true),
        focusedBorder: _buildBorder(isFocused: true),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextField(
      controller: _passwordController,
      enabled: !_isLoading,
      obscureText: _obscurePassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Enter your password',
        hintStyle: const TextStyle(color: Color(0xFF8b8b9a)),
        prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFFda70d6)),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off : Icons.visibility,
            color: const Color(0xFFda70d6),
          ),
          splashColor: const Color(0xFFda70d6).withValues(alpha: 0.2),
          highlightColor: Colors.transparent,
          onPressed: _isLoading
              ? null
              : () => setState(() => _obscurePassword = !_obscurePassword),
        ),
        filled: true,
        fillColor: const Color(0xFF1a1a2e),
        border: _buildBorder(),
        enabledBorder: _buildBorder(isEnabled: true),
        focusedBorder: _buildBorder(isFocused: true),
      ),
    );
  }

  OutlineInputBorder _buildBorder(
      {bool isEnabled = false, bool isFocused = false}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: isFocused ? const Color(0xFFda70d6) : const Color(0xFF3a1f47),
        width: isFocused ? 2 : 1.5,
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [Color(0xFFda70d6), Color(0xFFa855f7)],
          ),
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _performLogin,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            splashFactory: InkRipple.splashFactory,
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Login',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}
