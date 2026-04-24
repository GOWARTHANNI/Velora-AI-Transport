// lib/Screens/auth/forgot_password_page.dart
// VELORA Forgot Password Page

import 'package:flutter/material.dart';
import '../../widgets/backgrounds/glitter_star_background.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email);
  }

  Future<void> _sendResetEmail() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showSnackBar('Please enter your email', isError: true);
      return;
    }
    if (!_isValidEmail(email)) {
      _showSnackBar('Please enter a valid email address', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    setState(() {
      _isLoading = false;
      _emailSent = true;
    });

    if (!mounted) return;
    _showSnackBar('Password reset link sent to $email', isError: false);
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          splashColor: const Color(0xFFda70d6).withValues(alpha: 0.2),
          highlightColor: Colors.transparent,
          // Navigator.pop is fine here — goes back to LoginPage
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: GlitterStarBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 60),
                _buildHeader(),
                const SizedBox(height: 40),
                _buildInstructions(),
                const SizedBox(height: 30),
                _buildEmailField(),
                const SizedBox(height: 30),
                _buildSendButton(),
                if (_emailSent) ...[
                  const SizedBox(height: 20),
                  _buildSuccessMessage(),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShaderMask(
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
            'Reset Password',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "We'll help you get back in",
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF8b8b9a),
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildInstructions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x20da70d6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3a1f47)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFda70d6), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Enter your email address and we'll send you a link to reset your password.",
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailField() {
    return TextField(
      controller: _emailController,
      enabled: !_isLoading && !_emailSent,
      keyboardType: TextInputType.emailAddress,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Enter your email address',
        hintStyle: const TextStyle(color: Color(0xFF8b8b9a)),
        prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFFda70d6)),
        filled: true,
        fillColor: const Color(0xFF1a1a2e),
        border: _buildBorder(),
        enabledBorder: _buildBorder(isEnabled: true),
        focusedBorder: _buildBorder(isFocused: true),
        disabledBorder: _buildBorder(isDisabled: true),
      ),
    );
  }

  OutlineInputBorder _buildBorder({
    bool isEnabled = false,
    bool isFocused = false,
    bool isDisabled = false,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: isFocused
            ? const Color(0xFFda70d6)
            : isDisabled
                ? const Color(0xFF2a2a3e)
                : const Color(0xFF3a1f47),
        width: isFocused ? 2 : 1.5,
      ),
    );
  }

  Widget _buildSendButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: _emailSent
              ? const LinearGradient(
                  colors: [Color(0xFF4ade80), Color(0xFF22c55e)])
              : const LinearGradient(
                  colors: [Color(0xFFda70d6), Color(0xFFa855f7)]),
        ),
        child: ElevatedButton(
          onPressed: (_isLoading || _emailSent) ? null : _sendResetEmail,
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
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _emailSent ? 'Email Sent!' : 'Send Reset Link',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_emailSent) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.check_circle,
                          color: Colors.white, size: 20),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildSuccessMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x20059669),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF22c55e)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_outline,
                  color: Color(0xFF4ade80), size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Check your inbox',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Text(
              "We've sent a password reset link to ${_emailController.text.trim()}. Please check your email and follow the instructions.",
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Text(
              "Didn't receive it? Check your spam folder or try again.",
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
