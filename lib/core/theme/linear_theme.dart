import 'package:flutter/material.dart';
import 'package:do_an_flutter/features/tasks/models/task_model.dart';

class LinearTheme {
  // Bảng màu Midnight Aurora dịu mắt, hiện đại
  static const Color background = Color(0xFF0B0F1A);
  static const Color surface = Color(0xFF131927);
  static const Color surfaceRaised = Color(0xFF1A2234);
  static const Color surfaceBorder = Color(0xFF28324A);
  static const Color surfaceHighlight = Color(0xFF2E3A54);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const Color accent = Color(0xFF6366F1);
  static const Color accentLight = Color(0xFF818CF8);

  static const Color priorityUrgent = Color(0xFFEB5757);
  static const Color priorityHigh = Color(0xFFF2994A);
  static const Color priorityMedium = Color(0xFFF2C94C);
  static const Color priorityLow = Color(0xFF56CCF2);
  static const Color priorityNone = Color(0xFF6E7681);

  static const Color statusBacklog = Color(0xFF8A8F98);
  static const Color statusTodo = Color(0xFFE2E8F0);
  static const Color statusInProgress = Color(0xFFF2C94C);
  static const Color statusDone = Color(0xFF7C3AED);
  static const Color statusCanceled = Color(0xFF6E7681);

  static String getStatusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.backlog:
        return 'Chờ xử lý';
      case TaskStatus.todo:
        return 'Cần làm';
      case TaskStatus.inProgress:
        return 'Đang làm';
      case TaskStatus.done:
        return 'Hoàn thành';
      case TaskStatus.canceled:
        return 'Đã huỷ';
    }
  }

  static String getPriorityLabel(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
        return 'Khẩn cấp';
      case TaskPriority.high:
        return 'Cao';
      case TaskPriority.medium:
        return 'Trung bình';
      case TaskPriority.low:
        return 'Thấp';
      case TaskPriority.none:
        return 'Không ưu tiên';
    }
  }

  static Color getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
        return priorityUrgent;
      case TaskPriority.high:
        return priorityHigh;
      case TaskPriority.medium:
        return priorityMedium;
      case TaskPriority.low:
        return priorityLow;
      case TaskPriority.none:
        return priorityNone;
    }
  }

  static Color getStatusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.backlog:
        return statusBacklog;
      case TaskStatus.todo:
        return statusTodo;
      case TaskStatus.inProgress:
        return statusInProgress;
      case TaskStatus.done:
        return statusDone;
      case TaskStatus.canceled:
        return statusCanceled;
    }
  }

  /// Dùng các Icon mặc định có sẵn của Flutter cho Mức độ ưu tiên
  static Widget buildPriorityIcon(TaskPriority priority, {double size = 16}) {
    final IconData icon;
    switch (priority) {
      case TaskPriority.urgent:
        icon = Icons.error_outline_rounded;
      case TaskPriority.high:
        icon = Icons.keyboard_double_arrow_up_rounded;
      case TaskPriority.medium:
        icon = Icons.drag_handle_rounded;
      case TaskPriority.low:
        icon = Icons.keyboard_arrow_down_rounded;
      case TaskPriority.none:
        icon = Icons.remove_rounded;
    }
    return Icon(icon, color: getPriorityColor(priority), size: size);
  }

  /// Dùng các Icon mặc định có sẵn của Flutter cho Trạng thái công việc
  static Widget buildStatusIcon(TaskStatus status, {double size = 16}) {
    final IconData icon;
    switch (status) {
      case TaskStatus.backlog:
        icon = Icons.pending_outlined;
      case TaskStatus.todo:
        icon = Icons.radio_button_unchecked;
      case TaskStatus.inProgress:
        icon = Icons.timelapse_rounded;
      case TaskStatus.done:
        icon = Icons.check_circle_rounded;
      case TaskStatus.canceled:
        icon = Icons.cancel_outlined;
    }
    return Icon(icon, color: getStatusColor(status), size: size);
  }
}
