import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  static final AuthProvider _instance = AuthProvider._internal();
  factory AuthProvider() => _instance;

  final AuthService _authService = AuthService();

  AuthProvider._internal() {
    _currentUser = _authService.currentUser;
    _listenToAuthChanges();
    loadTeamMembers();
  }

  User? _currentUser;
  UserModel? _userProfile;
  final List<UserModel> _teamMembers = [];
  bool _isLoading = false;
  bool _isResettingPassword = false;

  User? get currentUser => _currentUser;
  UserModel? get userProfile => _userProfile;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;

  /// Danh sách tất cả thành viên đã đăng ký (từ Supabase bảng users + user hiện tại)
  List<UserModel> get allMembers {
    final result = <UserModel>[..._teamMembers];
    if (_currentUser != null) {
      final exists = result.any(
        (m) => m.id == _currentUser!.id || m.email.toLowerCase() == email.toLowerCase(),
      );
      if (!exists) {
        result.insert(
          0,
          UserModel(
            id: _currentUser!.id,
            email: email,
            fullname: displayName,
          ),
        );
      }
    }
    return List.unmodifiable(result);
  }

  String get displayName {
    if (_userProfile?.fullname.isNotEmpty == true) return _userProfile!.fullname;
    final metaName = _currentUser?.userMetadata?['full_name'] as String?;
    if (metaName != null && metaName.isNotEmpty) return metaName;
    return _currentUser?.email?.split('@').first ?? 'Khách';
  }

  String get email => _currentUser?.email ?? 'Chưa đăng nhập';

  void _listenToAuthChanges() {
    _authService.authStateChanges.listen(
      (data) async {
        // Không chuyển màn hình chính trong lúc đang thực hiện luồng OTP đặt lại mật khẩu
        if (_isResettingPassword) return;

        _currentUser = data.session?.user;
        if (_currentUser != null) {
          await loadUserProfile();
          await loadTeamMembers();
        } else {
          _userProfile = null;
        }
        notifyListeners();
      },
      onError: (err) {
        debugPrint('Lỗi Realtime Auth Stream: $err');
      },
    );
  }

  Future<void> loadUserProfile() async {
    if (_currentUser == null) return;
    final profile = await _authService.getUserProfile(_currentUser!.id);
    if (profile != null) {
      _userProfile = profile;
      notifyListeners();
    }
  }

  /// Tải danh sách thành viên nhóm từ bảng users trên Supabase
  Future<void> loadTeamMembers() async {
    final users = await _authService.getAllUsers();
    _teamMembers
      ..clear()
      ..addAll(users);
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _authService.signIn(email, password);
      _currentUser = res.user;
      await loadUserProfile();
      await loadTeamMembers();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signUp(String email, String password, String fullname) async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _authService.signUp(email, password, fullname);
      _currentUser = res.user;
      await loadTeamMembers();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    _userProfile = null;
    notifyListeners();
  }

  Future<void> resetPassword(String email) async {
    await _authService.resetPassword(email);
  }

  /// Hoàn tất đặt lại mật khẩu bằng mã OTP từ email
  Future<void> completePasswordReset({required String email, required String otp, required String newPassword,}) async {
    _isResettingPassword = true;
    try {
      await _authService.verifyOtpAndResetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
      _isResettingPassword = false;
      _currentUser = null;
      _userProfile = null;
      notifyListeners();
    } catch (_) {
      if (_authService.currentUser == null) {
        _isResettingPassword = false;
      }
      rethrow;
    }
  }

  /// Dọn phiên khôi phục tạm nếu người dùng thoát giữa chừng
  Future<void> cancelPasswordReset() async {
    if (!_isResettingPassword) return;
    try {
      await _authService.signOut();
    } catch (_) {}
    _isResettingPassword = false;
    _currentUser = null;
    _userProfile = null;
    notifyListeners();
  }

  /// Đổi mật khẩu trực tiếp khi đã đăng nhập
  Future<void> updatePassword(String newPassword) async {
    await _authService.updatePassword(newPassword);
  }

  String mapAuthError(AuthException e) => _authService.mapAuthError(e);

  /// Đổi tên hiển thị của tài khoản hiện tại
  Future<void> updateDisplayName(String newName) async {
    if (_currentUser == null) return;
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    await _authService.updateDisplayName(_currentUser!.id, trimmed);
    if (_userProfile != null) {
      _userProfile = _userProfile!.copyWith(fullname: trimmed);
    } else {
      await loadUserProfile();
    }
    await loadTeamMembers();
    notifyListeners();
  }
}
