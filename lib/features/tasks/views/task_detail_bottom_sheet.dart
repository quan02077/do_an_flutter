import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/linear_theme.dart';
import '../../auth/models/user_model.dart';
import '../../auth/state/auth_provider.dart';
import '../../inbox/services/notify_service.dart';
import '../../projects/state/project_provider.dart';
import '../models/task_model.dart';
import '../state/task_provider.dart';

class TaskDetailBottomSheet extends StatefulWidget {
  final TaskModel? task;
  final String? initialProjectId;
  final String? initialProjectName;

  const TaskDetailBottomSheet({
    super.key,
    this.task,
    this.initialProjectId,
    this.initialProjectName,
  });

  static Future<void> show(
    BuildContext context, {
    TaskModel? task,
    String? initialProjectId,
    String? initialProjectName,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskDetailBottomSheet(
        task: task,
        initialProjectId: initialProjectId,
        initialProjectName: initialProjectName,
      ),
    );
  }

  @override
  State<TaskDetailBottomSheet> createState() => _TaskDetailBottomSheetState();
}

class _TaskDetailBottomSheetState extends State<TaskDetailBottomSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late TaskStatus _status;
  late TaskPriority _priority;
  String? _assignedTo;
  late String _assignee;
  late List<String> _labels;
  late String _project;
  String? _projectId;
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _titleController = TextEditingController(text: t?.title ?? '');
    _descController = TextEditingController(text: t?.description ?? '');
    _status = t?.status ?? TaskStatus.backlog;
    _priority = t?.priority ?? TaskPriority.none;
    _assignedTo = t?.assignedTo ?? AuthProvider().currentUser?.id;
    _assignee = t?.assignee ?? AuthProvider().displayName;
    _labels = List.from(t?.labels ?? []);
    _project = t?.project ?? widget.initialProjectName ?? '';
    _projectId = t?.projectId ?? widget.initialProjectId;
    _dueDate = t?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _saveTask() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tiêu đề công việc'), backgroundColor: LinearTheme.priorityUrgent),
      );
      return;
    }

    final provider = TaskProvider();
    final currentUserId = AuthProvider().currentUser?.id;

    if (widget.task == null) {
      provider.addTask(
        TaskModel(
          id: 'temp-${DateTime.now().millisecondsSinceEpoch}',
          code: 'LIN-${100 + provider.tasks.length + 1}',
          title: title,
          description: _descController.text.trim(),
          status: _status,
          priority: _priority,
          assignedTo: _assignedTo,
          assignee: _assignee,
          labels: _labels,
          project: _project,
          projectId: _projectId,
          dueDate: _dueDate,
        ),
      );
      if (_assignedTo != null && _assignedTo != currentUserId) {
        NotifyService().createNotification(
          title: 'Bạn được giao công việc mới',
          body: '${AuthProvider().displayName} đã giao "$title" cho bạn.',
          userId: _assignedTo,
        );
      }
    } else {
      provider.updateTask(
        widget.task!.copyWith(
          title: title,
          description: _descController.text.trim(),
          status: _status,
          priority: _priority,
          assignedTo: _assignedTo,
          assignee: _assignee,
          labels: _labels,
          project: _project,
          projectId: _projectId,
          dueDate: _dueDate,
        ),
      );
    }
    Navigator.pop(context);
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16171B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Xác nhận xoá', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: Text('Bạn có chắc muốn xoá "${widget.task?.displayCode}" không?', style: const TextStyle(color: LinearTheme.textSecondary, fontSize: 13.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Huỷ', style: TextStyle(color: LinearTheme.textMuted))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              TaskProvider().deleteTask(widget.task!.id);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: LinearTheme.priorityUrgent, foregroundColor: Colors.white),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
  }

  void _showPickerSheet(List<Widget> items, {String? emptyText}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16171B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(
        child: items.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(emptyText ?? 'Không có dữ liệu', style: const TextStyle(color: LinearTheme.textSecondary))),
              )
            : Column(mainAxisSize: MainAxisSize.min, children: items),
      ),
    );
  }

  Widget _pickerTile({required Widget leading, required String title, String? subtitle, required bool selected, required VoidCallback onTap}) {
    return ListTile(
      dense: true,
      leading: leading,
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(color: LinearTheme.textMuted, fontSize: 11)) : null,
      trailing: selected ? const Icon(Icons.check, color: LinearTheme.accent, size: 18) : null,
      onTap: () {
        onTap();
        Navigator.pop(context);
      },
    );
  }

  void _showStatusPicker() => _showPickerSheet(
        TaskStatus.values
            .map((s) => _pickerTile(
                  leading: LinearTheme.buildStatusIcon(s, size: 18),
                  title: LinearTheme.getStatusLabel(s),
                  selected: _status == s,
                  onTap: () => setState(() => _status = s),
                ))
            .toList(),
      );

  void _showPriorityPicker() => _showPickerSheet(
        TaskPriority.values
            .map((p) => _pickerTile(
                  leading: LinearTheme.buildPriorityIcon(p, size: 18),
                  title: LinearTheme.getPriorityLabel(p),
                  selected: _priority == p,
                  onTap: () => setState(() => _priority = p),
                ))
            .toList(),
      );

  void _showAssigneePicker() {
    final List<UserModel> members = (_projectId != null && _projectId!.isNotEmpty)
        ? ProjectProvider().getUsersForProject(_projectId!)
        : [
            if (AuthProvider().currentUser != null)
              UserModel(id: AuthProvider().currentUser!.id, email: AuthProvider().email, fullname: AuthProvider().displayName),
          ];

    _showPickerSheet(
      emptyText: 'Chưa có thành viên để giao việc',
      members.map((u) {
        final name = u.fullname.isNotEmpty ? u.fullname : u.email.split('@').first;
        return _pickerTile(
          leading: CircleAvatar(radius: 12, backgroundColor: LinearTheme.accent, child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 11))),
          title: name,
          subtitle: u.email,
          selected: _assignedTo == u.id || _assignee == name,
          onTap: () => setState(() {
            _assignedTo = u.id;
            _assignee = name;
          }),
        );
      }).toList(),
    );
  }

  void _showLabelPicker() => _showPickerSheet(
        ['Feature', 'Bug', 'Design', 'Kanban', 'Calendar', 'System']
            .map((lbl) => _pickerTile(
                  leading: const Icon(Icons.local_offer_outlined, color: LinearTheme.textSecondary, size: 18),
                  title: '#$lbl',
                  selected: _labels.contains(lbl),
                  onTap: () => setState(() => _labels.contains(lbl) ? _labels.remove(lbl) : _labels.add(lbl)),
                ))
            .toList(),
      );

  void _showProjectPicker() {
    final projects = ProjectProvider().projects;
    _showPickerSheet(
      emptyText: 'Chưa có dự án nào',
      [
        _pickerTile(
          leading: const Icon(Icons.person_outline, color: LinearTheme.textSecondary, size: 18),
          title: 'Việc cá nhân (không thuộc dự án)',
          selected: _projectId == null,
          onTap: () => setState(() {
            _projectId = null;
            _project = '';
          }),
        ),
        ...projects.map((p) => _pickerTile(
              leading: const Icon(Icons.view_in_ar_rounded, color: Color(0xFFEB5757), size: 18),
              title: p.name,
              selected: _projectId == p.id,
              onTap: () => setState(() {
                _projectId = p.id;
                _project = p.name;
              }),
            )),
      ],
    );
  }

  Future<void> _showDatePicker() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 2)),
      builder: (_, child) => Theme(
        data: ThemeData.dark().copyWith(colorScheme: const ColorScheme.dark(primary: LinearTheme.accent, surface: Color(0xFF16171B))),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Widget _chip(Widget icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: LinearTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: LinearTheme.surfaceBorder, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [icon, const SizedBox(width: 5), Text(label, style: const TextStyle(color: LinearTheme.textPrimary, fontSize: 11.5, fontWeight: FontWeight.w500))],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isEditing = widget.task != null;

    return Container(
      height: mq.size.height * 0.85,
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      decoration: const BoxDecoration(color: Color(0xFF0F1013), borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(top: 8, bottom: 6),
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const CircleAvatar(radius: 15, backgroundColor: LinearTheme.surfaceRaised, child: Icon(Icons.close, color: LinearTheme.textSecondary, size: 18)),
                ),
                const SizedBox(width: 12),
                Text(isEditing ? widget.task!.displayCode : 'Tạo mới công việc', style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w600)),
                const Spacer(),
                if (isEditing) IconButton(icon: const Icon(Icons.delete_outline, color: LinearTheme.priorityUrgent, size: 20), onPressed: _confirmDelete),
                ElevatedButton(
                  onPressed: _saveTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LinearTheme.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(isEditing ? 'Lưu' : 'Tạo', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const Divider(color: LinearTheme.surfaceBorder, height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(
                      hintText: 'Tiêu đề công việc...',
                      hintStyle: TextStyle(color: Color(0xFF4C505C), fontSize: 18, fontWeight: FontWeight.w600),
                      border: InputBorder.none,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _chip(LinearTheme.buildStatusIcon(_status, size: 13), LinearTheme.getStatusLabel(_status), _showStatusPicker),
                        _chip(LinearTheme.buildPriorityIcon(_priority, size: 13), _priority == TaskPriority.none ? 'Mức ưu tiên' : LinearTheme.getPriorityLabel(_priority), _showPriorityPicker),
                        _chip(const Icon(Icons.person_outline, size: 13, color: LinearTheme.textSecondary), _assignee.isNotEmpty ? _assignee.split(' ').last : 'Người làm', _showAssigneePicker),
                        _chip(const Icon(Icons.calendar_today_outlined, size: 12, color: LinearTheme.textSecondary), _dueDate != null ? DateFormat('dd/MM/yyyy').format(_dueDate!) : 'Hạn chót', _showDatePicker),
                        _chip(const Icon(Icons.view_in_ar_rounded, size: 12, color: Color(0xFFEB5757)), _projectId != null ? _project : 'Dự án', _showProjectPicker),
                        _chip(const Icon(Icons.local_offer_outlined, size: 12, color: LinearTheme.textSecondary), _labels.isNotEmpty ? _labels.first : 'Nhãn', _showLabelPicker),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: LinearTheme.surfaceBorder, height: 1),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _descController,
                    maxLines: null,
                    minLines: 5,
                    style: const TextStyle(color: LinearTheme.textPrimary, fontSize: 13.5, height: 1.5),
                    decoration: const InputDecoration(hintText: 'Thêm mô tả chi tiết...', hintStyle: TextStyle(color: Color(0xFF4C505C), fontSize: 13.5), border: InputBorder.none),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
