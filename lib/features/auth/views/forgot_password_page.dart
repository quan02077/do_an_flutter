import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/linear_theme.dart';
import '../state/auth_provider.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _otpSent = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;

  void _showSnack(String message, {Color backgroundColor = Colors.redAccent}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: backgroundColor),
    );
  }

  Future<void> _sendOtp() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showSnack('Vui lòng nhập địa chỉ email');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await AuthProvider().resetPassword(email);
      if (!mounted) return;
      setState(() => _otpSent = true);
      _showSnack('Đã gửi mã OTP về email của bạn!', backgroundColor: Colors.green);
    } on AuthException catch (e) {
      _showSnack(AuthProvider().mapAuthError(e));
    } catch (e) {
      _showSnack('Đã xảy ra lỗi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmResetPassword() async {
    final otp = _otpController.text.trim();
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (otp.isEmpty) {
      _showSnack('Vui lòng nhập mã OTP trong email');
      return;
    }
    if (newPassword.length < 6) {
      _showSnack('Mật khẩu mới phải có ít nhất 6 ký tự');
      return;
    }
    if (newPassword != confirmPassword) {
      _showSnack('Mật khẩu nhập lại không khớp');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await AuthProvider().completePasswordReset(
        email: _emailController.text.trim(),
        otp: otp,
        newPassword: newPassword,
      );
      if (!mounted) return;
      _showSnack('Đổi mật khẩu thành công! Vui lòng đăng nhập lại.', backgroundColor: Colors.green);
      Navigator.pop(context);
    } on AuthException catch (e) {
      _showSnack(AuthProvider().mapAuthError(e));
    } catch (e) {
      _showSnack('Đã xảy ra lỗi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeEmail() async {
    await AuthProvider().cancelPasswordReset();
    if (!mounted) return;
    _otpController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    setState(() => _otpSent = false);
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: LinearTheme.surfaceBorder),
    );
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: LinearTheme.textMuted),
      prefixIcon: Icon(prefixIcon, color: LinearTheme.textSecondary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: LinearTheme.surface,
      border: border,
      enabledBorder: border,
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    required bool visible,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: !visible,
      style: const TextStyle(color: Colors.white),
      decoration: _inputDecoration(
        hintText: hintText,
        prefixIcon: prefixIcon,
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            visible ? Icons.visibility : Icons.visibility_off,
            color: LinearTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: LinearTheme.accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: LinearTheme.accent.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  List<Widget> _buildEmailStep() {
    return [
      TextField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        style: const TextStyle(color: Colors.white),
        decoration: _inputDecoration(
          hintText: 'Địa chỉ email',
          prefixIcon: Icons.email_outlined,
        ),
      ),
      const SizedBox(height: 24),
      _buildSubmitButton('Gửi mã OTP', _sendOtp),
    ];
  }

  List<Widget> _buildResetStep() {
    return [
      TextField(
        controller: _otpController,
        keyboardType: TextInputType.number,
        style: const TextStyle(color: Colors.white, letterSpacing: 2),
        decoration: _inputDecoration(
          hintText: 'Mã OTP từ email',
          prefixIcon: Icons.pin_outlined,
        ),
      ),
      const SizedBox(height: 16),
      _buildPasswordField(
        controller: _newPasswordController,
        hintText: 'Mật khẩu mới (tối thiểu 6 ký tự)',
        prefixIcon: Icons.lock_outline,
        visible: _showNewPassword,
        onToggle: () => setState(() => _showNewPassword = !_showNewPassword),
      ),
      const SizedBox(height: 16),
      _buildPasswordField(
        controller: _confirmPasswordController,
        hintText: 'Nhập lại mật khẩu mới',
        prefixIcon: Icons.lock_reset_outlined,
        visible: _showConfirmPassword,
        onToggle: () => setState(() => _showConfirmPassword = !_showConfirmPassword),
      ),
      const SizedBox(height: 24),
      _buildSubmitButton('Xác nhận đổi mật khẩu', _confirmResetPassword),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: _isLoading ? null : _changeEmail,
            child: const Text('Đổi email khác', style: TextStyle(color: LinearTheme.textSecondary)),
          ),
          TextButton(
            onPressed: _isLoading ? null : _sendOtp,
            child: const Text('Gửi lại mã OTP', style: TextStyle(color: LinearTheme.accentLight)),
          ),
        ],
      ),
    ];
  }

  @override
  void dispose() {
    AuthProvider().cancelPasswordReset();
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LinearTheme.background,
      appBar: AppBar(
        backgroundColor: LinearTheme.background,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text(
              _otpSent ? 'Đặt lại mật khẩu' : 'Quên mật khẩu?',
              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              _otpSent
                  ? 'Nhập mã OTP vừa gửi tới ${_emailController.text.trim()} và mật khẩu mới'
                  : 'Nhập email để nhận mã OTP đặt lại mật khẩu',
              style: const TextStyle(color: LinearTheme.textSecondary),
            ),
            const SizedBox(height: 28),
            if (!_otpSent) ..._buildEmailStep() else ..._buildResetStep(),
          ],
        ),
      ),
    );
  }
}
