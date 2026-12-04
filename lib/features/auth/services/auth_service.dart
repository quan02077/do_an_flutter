import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../models/user_model.dart';

class AuthService {
  final SupabaseClient _supabase = SupabaseService.client;

  User? get currentUser => _supabase.auth.currentUser;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Đăng nhập bằng Email và Mật khẩu
  Future<AuthResponse> signIn(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(email: email.trim(), password: password);
      return response;
    } catch (e) {
      debugPrint('Lỗi Backend khi đăng nhập: $e');
      rethrow;
    }
  }

  /// Đăng ký tài khoản mới và đồng bộ vào bảng users
  Future<AuthResponse> signUp(String email, String password, String fullname) async {
    try {
      final response = await _supabase.auth.signUp(email: email.trim(), password: password, data: {'full_name': fullname.trim()});

      // Đồng bộ thông tin người dùng vào bảng users để phục vụ Task và Project
      if (response.user != null) {
        try {
          await _supabase.from('users').upsert({
            'id': response.user!.id,
            'email': email.trim(),
            'full_name': fullname.trim(),
            'created_at': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          debugPrint('Lỗi Backend khi đồng bộ bảng users: $e');
        }
      }

      return response;
    } catch (e) {
      debugPrint('Lỗi Backend khi đăng ký: $e');
      rethrow;
    }
  }

  /// Đăng xuất khỏi hệ thống
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      debugPrint('Lỗi Backend khi đăng xuất: $e');
      rethrow;
    }
  }

  /// Gửi email đặt lại mật khẩu (chứa mã OTP)
  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email.trim());
    } catch (e) {
      debugPrint('Lỗi Backend khi reset mật khẩu: $e');
      rethrow;
    }
  }

  /// Xác thực mã OTP khôi phục và đặt mật khẩu mới, sau đó đăng xuất phiên tạm
  Future<void> verifyOtpAndResetPassword({required String email, required String otp, required String newPassword,}) async {
    try {
      // Nếu chưa có phiên recovery (lần thử đầu), xác thực mã OTP trước
      if (_supabase.auth.currentSession == null) {
        final res = await _supabase.auth.verifyOTP(
          email: email.trim(),
          token: otp.trim(),
          type: OtpType.recovery,
        );
        if (res.session == null) {
          throw const AuthException('Mã OTP không hợp lệ hoặc đã hết hạn');
        }
      }

      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );

      // Đăng xuất phiên recovery để người dùng đăng nhập lại bằng mật khẩu mới
      await _supabase.auth.signOut();
    } catch (e) {
      debugPrint('Lỗi Backend khi xác thực OTP đặt lại mật khẩu: $e');
      rethrow;
    }
  }

  /// Đổi mật khẩu trực tiếp khi người dùng đã đăng nhập
  Future<void> updatePassword(String newPassword) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } catch (e) {
      debugPrint('Lỗi Backend khi đổi mật khẩu: $e');
      rethrow;
    }
  }

  /// Chuyển thông báo lỗi AuthException sang tiếng Việt dễ hiểu
  String mapAuthError(AuthException e) {
    final msg = e.message;
    if (msg.contains('Invalid login credentials')) {
      return 'Email hoặc mật khẩu không chính xác';
    }
    if (msg.contains('Email not confirmed')) {
      return 'Vui lòng xác thực email trước khi đăng nhập';
    }
    if (msg.contains('different from the old password')) {
      return 'Mật khẩu mới phải khác mật khẩu cũ';
    }
    if (msg.contains('expired') || msg.contains('invalid')) {
      return 'Mã OTP không đúng hoặc đã hết hạn';
    }
    return msg;
  }

  /// Lấy thông tin chi tiết người dùng từ bảng users
  Future<UserModel?> getUserProfile(String userId) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response != null) {
        return UserModel.fromJson(response);
      }
      return null;
    } catch (e) {
      debugPrint('Lỗi Backend khi lấy profile user: $e');
      return null;
    }
  }

  /// Lấy danh sách toàn bộ thành viên trong bảng users từ Supabase
  Future<List<UserModel>> getAllUsers() async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .order('created_at', ascending: true);

      return (response as List)
          .map((json) => UserModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Lỗi Backend khi lấy danh sách thành viên: $e');
      return [];
    }
  }

  /// Cập nhật tên hiển thị lên cả Auth metadata và bảng public.users
  Future<void> updateDisplayName(String userId, String newName) async {
    final trimmed = newName.trim();
    try {
      await _supabase.auth.updateUser(
        UserAttributes(data: {'full_name': trimmed}),
      );
      await _supabase
          .from('users')
          .update({'full_name': trimmed})
          .eq('id', userId);
    } catch (e) {
      debugPrint('Lỗi Backend khi đổi tên hiển thị: $e');
      rethrow;
    }
  }
}
