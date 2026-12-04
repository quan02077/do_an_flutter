import 'package:do_an_flutter/core/theme/linear_theme.dart';
import 'package:do_an_flutter/features/auth/models/user_model.dart';
import 'package:do_an_flutter/features/inbox/models/notify_model.dart';
import 'package:do_an_flutter/features/projects/models/project_model.dart';
import 'package:do_an_flutter/features/tasks/models/task_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Unit test - TaskModel', () {
    test('displayCode rút gọn UUID và ưu tiên code sẵn có', () {
      expect(TaskModel(id: '123', code: 'LIN-999', title: 'A').displayCode, 'LIN-999');
      expect(TaskModel(id: 'TASK-42', title: 'B').displayCode, 'TASK-42');
      expect(TaskModel(id: 'abcd1234-56', title: 'C').displayCode, 'LIN-ABCD');
      expect(TaskModel(id: '', title: 'D').displayCode, 'LIN-NEW');
    });

    test('fromJson và toJson đọc/ghi đúng dữ liệu', () {
      final task = TaskModel.fromJson({
        'id': '12345678-uuid',
        'code': 'LIN-101',
        'title': 'Thiết kế UI',
        'description': 'Màn hình công việc',
        'status': 'inProgress',
        'priority': 'high',
        'assigned_to': 'u1',
        'project_id': 'p1',
        'users': {'full_name': 'Minh Quân'},
        'projects': {'name': 'Đồ án Flutter'},
        'labels': ['Design', 'UI'],
        'due_date': '2026-12-10T10:00:00.000',
      });

      expect(task.title, 'Thiết kế UI');
      expect(task.status, TaskStatus.inProgress);
      expect(task.priority, TaskPriority.high);
      expect(task.assignee, 'Minh Quân');
      expect(task.project, 'Đồ án Flutter');
      expect(task.labels, ['Design', 'UI']);

      final json = task.toJson();
      expect(json['status'], 'inProgress');
      expect(json['priority'], 'high');
      expect(json['assigned_to'], 'u1');
      expect(json['project_id'], 'p1');
    });

    test('fromJson dùng giá trị mặc định khi thiếu hoặc sai enum', () {
      final task = TaskModel.fromJson({'status': 'khong_ton_tai', 'priority': 'sai'});

      expect(task.title, 'Chưa có tiêu đề');
      expect(task.status, TaskStatus.todo);
      expect(task.priority, TaskPriority.medium);
    });

    test('copyWith chỉ cập nhật trường được truyền vào', () {
      final origin = TaskModel(id: 't1', title: 'Task A', status: TaskStatus.todo);
      final updated = origin.copyWith(status: TaskStatus.done);

      expect(updated.title, 'Task A');
      expect(updated.status, TaskStatus.done);
    });
  });

  group('Unit test - ProjectModel, NotifyModel, UserModel', () {
    test('ProjectModel tạo displayCode và parse JSON đúng', () {
      final project = ProjectModel.fromJson({
        'id': 'abcd-1234',
        'name': 'Quản lý nhóm',
        'owner_id': 'u1',
        'users': {'full_name': 'Trưởng nhóm'},
      });

      expect(project.displayCode, 'PRJ-ABCD');
      expect(project.name, 'Quản lý nhóm');
      expect(project.ownerName, 'Trưởng nhóm');
      expect(project.toJson()['owner_id'], 'u1');
    });

    test('NotifyModel copyWith đánh dấu đã đọc đúng', () {
      final notify = NotifyModel.fromJson({
        'id': 'n1',
        'title': 'Thông báo mới',
        'body': 'Bạn có công việc mới',
        'is_read': false,
      });

      expect(notify.isRead, isFalse);
      final readNotify = notify.copyWith(isRead: true);
      expect(readNotify.isRead, isTrue);
      expect(readNotify.toJson()['is_read'], isTrue);
    });

    test('UserModel đọc đúng full_name từ Supabase JSON', () {
      final user = UserModel.fromJson({
        'id': 'u1',
        'email': 'quan@example.com',
        'full_name': 'Minh Quân',
      });

      expect(user.fullname, 'Minh Quân');
      expect(user.toJson()['full_name'], 'Minh Quân');
    });
  });

  group('Unit test - LinearTheme', () {
    test('trả về đúng nhãn tiếng Việt cho trạng thái và mức ưu tiên', () {
      expect(LinearTheme.getStatusLabel(TaskStatus.backlog), 'Chờ xử lý');
      expect(LinearTheme.getStatusLabel(TaskStatus.todo), 'Cần làm');
      expect(LinearTheme.getStatusLabel(TaskStatus.inProgress), 'Đang làm');
      expect(LinearTheme.getStatusLabel(TaskStatus.done), 'Hoàn thành');
      expect(LinearTheme.getStatusLabel(TaskStatus.canceled), 'Đã huỷ');

      expect(LinearTheme.getPriorityLabel(TaskPriority.urgent), 'Khẩn cấp');
      expect(LinearTheme.getPriorityLabel(TaskPriority.high), 'Cao');
      expect(LinearTheme.getPriorityLabel(TaskPriority.none), 'Không ưu tiên');
    });
  });
}
