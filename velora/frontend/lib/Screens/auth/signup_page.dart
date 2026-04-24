// lib/screens/auth/signup_page.dart
// VELORA Signup Page - Fixed back button splash color (NO RED!)

import 'package:flutter/material.dart';
import '../../widgets/backgrounds/glitter_star_background.dart';
import 'login_page.dart';
import '../../utils/navigation_service.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email);
  }

  bool _isStrongPassword(String password) {
    final hasUppercase = password.contains(RegExp(r'[A-Z]'));
    final hasLowercase = password.contains(RegExp(r'[a-z]'));
    final hasDigits = password.contains(RegExp(r'[0-9]'));
    final hasSpecialChar = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    return hasUppercase && hasLowercase && hasDigits && hasSpecialChar;
  }

  Future<void> _performSignup() async {
    final email = _emailController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (email.isEmpty || username.isEmpty || password.isEmpty) {
      _showSnackBar('Please fill in all fields', isError: true);
      return;
    }

    if (!_isValidEmail(email)) {
      _showSnackBar('Please enter a valid email', isError: true);
      return;
    }

    if (username.length < 3) {
      _showSnackBar('Username must be at least 3 characters', isError: true);
      return;
    }

    if (password.length < 8) {
      _showSnackBar('Password must be at least 8 characters', isError: true);
      return;
    }

    if (password != confirmPassword) {
      _showSnackBar('Passwords do not match', isError: true);
      return;
    }

    if (!_isStrongPassword(password)) {
      _showSnackBar(
        'Password must include uppercase, lowercase, number, and special character',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    setState(() => _isLoading = false);

    if (!mounted) return;

    _showSnackBar('Signup successful!', isError: false);
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(veloraRoute(const LoginPage()));
      }
    });
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // FIXED: Back button with purple splash
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          splashColor: const Color(0xFFda70d6).withValues(alpha: 0.2),
          highlightColor: Colors.transparent,
          onPressed: () => Navigator.of(context)
              .pushReplacement(veloraRoute(const LoginPage())),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: GlitterStarBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            children: [
              const SizedBox(height: 60),
              _buildHeader(),
              const SizedBox(height: 40),
              _buildTextField(
                controller: _emailController,
                hintText: 'Email',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _usernameController,
                hintText: 'Username',
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 16),
              _buildPasswordField(
                controller: _passwordController,
                hintText: 'Password',
                obscureText: _obscurePassword,
                onToggle: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              const SizedBox(height: 16),
              _buildPasswordField(
                controller: _confirmPasswordController,
                hintText: 'Confirm Password',
                obscureText: _obscureConfirmPassword,
                onToggle: () => setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword),
              ),
              const SizedBox(height: 20),
              _buildPasswordRequirements(),
              const SizedBox(height: 30),
              _buildSignupButton(),
              const SizedBox(height: 20),
              _buildLoginRedirect(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) {
            return const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFe6b8ff), Color(0xFFda70d6), Color(0xFF3a1f47)],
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
        ),
        const SizedBox(height: 8),
        const Text(
          'Innovation & Elegance',
          style: TextStyle(
            fontSize: 12,
            fontStyle: FontStyle.italic,
            color: Color(0xFFfbbf24),
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      enabled: !_isLoading,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0xFF8b8b9a)),
        prefixIcon: Icon(icon, color: const Color(0xFFda70d6)),
        filled: true,
        fillColor: const Color(0xFF1a1a2e),
        border: _buildBorder(),
        enabledBorder: _buildBorder(isEnabled: true),
        focusedBorder: _buildBorder(isFocused: true),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required bool obscureText,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      enabled: !_isLoading,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0xFF8b8b9a)),
        prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFFda70d6)),
        // FIXED: Eye icon with purple splash
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? Icons.visibility_off : Icons.visibility,
            color: const Color(0xFFda70d6),
          ),
          splashColor: const Color(0xFFda70d6).withValues(alpha: 0.2),
          highlightColor: Colors.transparent,
          onPressed: _isLoading ? null : onToggle,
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

  Widget _buildPasswordRequirements() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x40FFFFFF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF3a1f47)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Password requirements:',
            style: TextStyle(color: Color(0xFF8b8b9a), fontSize: 12),
          ),
          const SizedBox(height: 8),
          _buildRequirement('At least 8 characters'),
          _buildRequirement('Uppercase letter (A-Z)'),
          _buildRequirement('Lowercase letter (a-z)'),
          _buildRequirement('Number (0-9)'),
          _buildRequirement('Special character (!@#\$%^&*)'),
        ],
      ),
    );
  }

  Widget _buildRequirement(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          const Text('•', style: TextStyle(color: Color(0xFFda70d6))),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Color(0xFF8b8b9a), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignupButton() {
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
          onPressed: _isLoading ? null : _performSignup,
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
                  'Sign Up',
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

  Widget _buildLoginRedirect() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Already have an account? ',
          style: TextStyle(color: Color(0xFF8b8b9a)),
        ),
        // FIXED: Login link with purple splash
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _isLoading
                ? null
                : () {
                    Navigator.of(context).pushReplacement(
                      veloraRoute(const LoginPage()),
                    );
                  },
            splashColor: const Color(0xFFda70d6).withValues(alpha: 0.2),
            highlightColor: Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                'Login',
                style: TextStyle(
                  color: Color(0xFFda70d6),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
