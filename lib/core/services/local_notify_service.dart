import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotifyService {
  static final LocalNotifyService _instance = LocalNotifyService._internal();
  factory LocalNotifyService() => _instance;
  LocalNotifyService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _isRequestingPermission = false;

  static const String _channelId = 'task_alerts';
  static const String _channelName = 'Thông báo công việc';
  static const String _channelDesc = 'Nhắc hạn chót và cập nhật công việc nhóm';

  /// Khởi tạo plugin, tạo kênh Android và đăng ký callback khi bấm thông báo
  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (_initialized) return;
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (details) {
          onNotificationTap?.call(details.payload);
        },
      );

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ),
      );

      await requestPermission();
      _initialized = true;
    } catch (e) {
      debugPrint('Lỗi khởi tạo LocalNotifyService: $e');
    }
  }

  /// Kiểm tra quyền thông báo hiện tại trên thiết bị
  Future<bool> isPermissionGranted() async {
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await androidPlugin?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Xin quyền thông báo
  Future<bool> requestPermission() async {
    if (_isRequestingPermission) return false;
    _isRequestingPermission = true;
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await androidPlugin?.requestNotificationsPermission() ?? true;
    } catch (e) {
      debugPrint('Lỗi xin quyền thông báo: $e');
      return false;
    } finally {
      _isRequestingPermission = false;
    }
  }

  /// Đẩy thông báo lên thanh trạng thái điện thoại
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.high,
            priority: Priority.high,
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Lỗi hiển thị thông báo hệ thống: $e');
    }
  }

  /// Hủy thông báo trên thanh trạng thái theo ID
  Future<void> cancel(int id) async {
    if (!_initialized) return;
    await _plugin.cancel(id: id);
  }
}
