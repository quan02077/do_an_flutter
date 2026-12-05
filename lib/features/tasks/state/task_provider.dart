import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../auth/state/auth_provider.dart';
import '../../inbox/services/notify_service.dart';
import '../../inbox/state/notify_provider.dart';
import '../../projects/state/project_provider.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class TaskProvider extends ChangeNotifier {
  static final TaskProvider _instance = TaskProvider._internal();
  factory TaskProvider() => _instance;

  final TaskService _taskService = TaskService();
  StreamSubscription<List<TaskModel>>? _tasksSub;
  Timer? _deadlineCheckTimer;
  final Set<String> _notifiedDeadlineKeys = {};
  String? _lastUserId;
  Set<String> _lastProjectIds = {};

  TaskProvider._internal() {
    _syncStreams();
    // Khi đổi tài khoản hoặc danh sách dự án tham gia thay đổi -> kết nối lại / lọc lại công việc
    AuthProvider().addListener(_syncStreams);
    ProjectProvider().addListener(_onProjectsChanged);
  }

  void _syncStreams() {
    final userId = AuthProvider().currentUser?.id;
    if (userId == _lastUserId) return;
    _lastUserId = userId;

    _tasksSub?.cancel();
    _deadlineCheckTimer?.cancel();
    _notifiedDeadlineKeys.clear();
    _allTasks.clear();
    _onlyMyTasks = false;
    _lastProjectIds = ProjectProvider().projects.map((p) => p.id).toSet();

    if (userId != null) {
      _listenToTasksRealtime();
    }
    notifyListeners();
  }

  void _onProjectsChanged() {
    final currentProjectIds = ProjectProvider().projects.map((p) => p.id).toSet();
    final hasAddedProject = currentProjectIds.difference(_lastProjectIds).isNotEmpty;
    _lastProjectIds = currentProjectIds;

    if (hasAddedProject && AuthProvider().currentUser != null) {
      _listenToTasksRealtime();
    } else {
      notifyListeners();
    }
  }

  final List<TaskModel> _allTasks = [];

  TaskStatus? _selectedStatusFilter;
  TaskPriority? _selectedPriorityFilter;
  bool _onlyMyTasks = false;
  String _searchQuery = '';
  DateTime _selectedCalendarDate = DateTime.now();

  /// Chỉ hiển thị các công việc giao cho user hiện tại HOẶC thuộc dự án mà user đang tham gia
  List<TaskModel> get tasks {
    final userId = AuthProvider().currentUser?.id;
    if (userId == null) return [];

    final myProjectIds = ProjectProvider().projects.map((p) => p.id).toSet();

    final visible = _allTasks.where((task) {
      final isAssignedToMe = task.assignedTo == userId;
      final isInMyProject = task.projectId != null && myProjectIds.contains(task.projectId);
      return isAssignedToMe || isInMyProject;
    }).toList();

    return List.unmodifiable(visible);
  }

  TaskStatus? get selectedStatusFilter => _selectedStatusFilter;
  TaskPriority? get selectedPriorityFilter => _selectedPriorityFilter;
  bool get onlyMyTasks => _onlyMyTasks;
  String get searchQuery => _searchQuery;
  DateTime get selectedCalendarDate => _selectedCalendarDate;

  int get myTaskCount {
    final userId = AuthProvider().currentUser?.id;
    if (userId == null) return 0;
    return tasks.where((t) => t.assignedTo == userId).length;
  }

  void toggleOnlyMyTasks() {
    _onlyMyTasks = !_onlyMyTasks;
    notifyListeners();
  }

  void setStatusFilter(TaskStatus? status) {
    _selectedStatusFilter = status;
    notifyListeners();
  }

  void setPriorityFilter(TaskPriority? priority) {
    _selectedPriorityFilter = priority;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCalendarDate(DateTime date) {
    _selectedCalendarDate = date;
    notifyListeners();
  }

  List<TaskModel> get filteredTasks {
    final query = _searchQuery.trim().toLowerCase();
    final userId = AuthProvider().currentUser?.id;

    return tasks.where((task) {
      final matchMine = !_onlyMyTasks || (userId != null && task.assignedTo == userId);
      final matchStatus = _selectedStatusFilter == null || task.status == _selectedStatusFilter;
      final matchPriority = _selectedPriorityFilter == null || task.priority == _selectedPriorityFilter;
      final matchSearch = query.isEmpty ||
          task.title.toLowerCase().contains(query) ||
          task.displayCode.toLowerCase().contains(query) ||
          task.description.toLowerCase().contains(query);

      return matchMine && matchStatus && matchPriority && matchSearch;
    }).toList();
  }

  List<TaskModel> getTasksByStatus(TaskStatus status) {
    return tasks.where((task) => task.status == status).toList();
  }

  List<TaskModel> getTasksForDate(DateTime date) {
    return tasks.where((task) {
      if (task.dueDate == null) return false;
      return task.dueDate!.year == date.year &&
          task.dueDate!.month == date.month &&
          task.dueDate!.day == date.day;
    }).toList();
  }

  void _listenToTasksRealtime() {
    _tasksSub?.cancel();
    _tasksSub = _taskService.getTasksStream().listen(
      (taskList) {
        _allTasks.clear();
        _allTasks.addAll(taskList);
        notifyListeners();
        _scheduleDeadlineCheck();
      },
      onError: (err) {
        debugPrint('Lỗi Realtime Stream: $err');
      },
    );
  }

  void _scheduleDeadlineCheck() {
    _deadlineCheckTimer?.cancel();
    _deadlineCheckTimer = Timer(const Duration(seconds: 2), _checkDeadlineNotifications);
  }

  /// Tự động gửi thông báo vào Inbox nếu có công việc sắp đến hạn hoặc quá hạn
  Future<void> _checkDeadlineNotifications() async {
    final userId = AuthProvider().currentUser?.id;
    if (userId == null) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateTag = DateFormat('yyyy-MM-dd').format(today);
    final existingNotifications = NotifyProvider().notifications;

    for (final task in tasks) {
      if (task.assignedTo != userId) continue;
      if (task.dueDate == null) continue;
      if (task.status == TaskStatus.done || task.status == TaskStatus.canceled) continue;
      if (task.id.startsWith('temp-')) continue;

      final due = task.dueDate!;
      final dueDay = DateTime(due.year, due.month, due.day);
      final diffDays = dueDay.difference(today).inDays;
      if (diffDays > 1) continue;

      final isOverdue = diffDays < 0;
      final dedupKey = '${task.id}_${isOverdue ? 'overdue' : 'soon'}_$dateTag';
      if (_notifiedDeadlineKeys.contains(dedupKey)) continue;

      final title = isOverdue ? 'Công việc đã quá hạn' : 'Công việc sắp đến hạn';
      final dueText = DateFormat('dd/MM').format(due);
      final body = isOverdue
          ? '${task.displayCode} "${task.title}" đã quá hạn ($dueText).'
          : '${task.displayCode} "${task.title}" sẽ đến hạn ${diffDays == 0 ? 'hôm nay' : 'ngày mai'} ($dueText).';

      final alreadySentToday = existingNotifications.any(
        (n) =>
            n.title == title &&
            n.body.contains(task.displayCode) &&
            n.createdAt.year == today.year &&
            n.createdAt.month == today.month &&
            n.createdAt.day == today.day,
      );

      _notifiedDeadlineKeys.add(dedupKey);
      if (alreadySentToday) continue;

      await NotifyService().createNotification(
        title: title,
        body: body,
        userId: userId,
      );
    }
  }

  /// Thêm công việc (Cập nhật tức thì + nhận UUID thật từ Supabase)
  Future<void> addTask(TaskModel task) async {
    _allTasks.insert(0, task);
    notifyListeners();
    try {
      final created = await _taskService.createTask(task);
      final idx = _allTasks.indexWhere((t) => t.id == task.id);
      if (idx != -1) {
        _allTasks[idx] = created;
        notifyListeners();
      }
      _scheduleDeadlineCheck();
    } catch (e) {
      _allTasks.removeWhere((t) => t.id == task.id);
      notifyListeners();
      rethrow;
    }
  }

  /// Sửa công việc (Cập nhật tức thì)
  Future<void> updateTask(TaskModel updatedTask) async {
    final index = _allTasks.indexWhere((t) => t.id == updatedTask.id);
    if (index != -1) {
      _allTasks[index] = updatedTask;
      notifyListeners();
    }
    await _taskService.updateTask(updatedTask);
    _scheduleDeadlineCheck();
  }

  /// Kéo thả đổi trạng thái công việc (Cập nhật tức thì)
  Future<void> moveTask(String taskId, TaskStatus newStatus) async {
    final index = _allTasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      _allTasks[index] = _allTasks[index].copyWith(status: newStatus);
      notifyListeners();
    }
    await _taskService.updateTaskStatus(taskId, newStatus);
  }

  /// Xoá công việc (Xoá tức thì khỏi màn hình)
  Future<void> deleteTask(String taskId) async {
    _allTasks.removeWhere((t) => t.id == taskId);
    notifyListeners();
    await _taskService.deleteTask(taskId);
  }
}
