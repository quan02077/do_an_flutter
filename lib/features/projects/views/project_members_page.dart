import 'package:flutter/material.dart';
import '../../../core/theme/linear_theme.dart';
import '../../auth/models/user_model.dart';
import '../../auth/state/auth_provider.dart';
import '../../tasks/models/task_model.dart';
import '../../tasks/state/task_provider.dart';
import '../models/project_model.dart';
import '../state/project_provider.dart';

class ProjectMembersPage extends StatelessWidget {
  final ProjectModel project;

  const ProjectMembersPage({super.key, required this.project});

  Future<void> _showInviteDialog(BuildContext context) async {
    await AuthProvider().loadTeamMembers();
    if (!context.mounted) return;

    final addedName = await showDialog<String>(
      context: context,
      builder: (_) => _InviteMemberDialog(project: project),
    );
    if (addedName != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã thêm "$addedName" vào "${project.name}"'),
          backgroundColor: LinearTheme.accent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LinearTheme.background,
      appBar: AppBar(
        backgroundColor: LinearTheme.background,
        elevation: 0,
        leading: const BackButton(color: Colors.white),
        title: Text(
          'Thành viên • ${project.name}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: LinearTheme.textSecondary),
            onPressed: () => AuthProvider().loadTeamMembers(),
          ),
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined, color: LinearTheme.accentLight),
            onPressed: () => _showInviteDialog(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([AuthProvider(), ProjectProvider(), TaskProvider()]),
        builder: (context, _) {
          final auth = AuthProvider();
          final projectProvider = ProjectProvider();
          final members = projectProvider.getUsersForProject(project.id);
          final projectTasks = TaskProvider().tasks.where((t) {
            return t.projectId == project.id || (t.projectId == null && t.project == project.name);
          }).toList();
          final doneCount = projectTasks.where((t) => t.status == TaskStatus.done).length;

          return Column(
            children: [
              // Tóm tắt nhanh
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                decoration: BoxDecoration(
                  color: LinearTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LinearTheme.surfaceBorder, width: 0.8),
                ),
                child: Row(
                  children: [
                    _stat('Thành viên', '${members.length}', Icons.group_outlined),
                    _stat('Việc dự án', '${projectTasks.length}', Icons.assignment_outlined),
                    _stat('Hoàn thành', '$doneCount', Icons.check_circle_outline),
                  ],
                ),
              ),
              Expanded(
                child: members.isEmpty
                    ? const Center(
                        child: Text('Chưa có thành viên nào', style: TextStyle(color: LinearTheme.textMuted)),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: members.length,
                        itemBuilder: (context, index) => _buildMemberCard(
                          members[index],
                          index,
                          auth,
                          projectProvider,
                          projectTasks,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMemberCard(
    UserModel member,
    int index,
    AuthProvider auth,
    ProjectProvider projectProvider,
    List<TaskModel> projectTasks,
  ) {
    final name = member.fullname.isNotEmpty ? member.fullname : member.email.split('@').first;
    final isLeader = project.ownerId == member.id || (project.ownerId == null && index == 0);
    final isMe = auth.currentUser?.id == member.id;
    final roleLabel = isLeader ? 'Trưởng nhóm' : (isMe ? 'Bạn' : 'Thành viên');
    final highlight = isLeader || isMe;

    final memberTasks = projectTasks.where((t) {
      return t.assignedTo == member.id ||
          (t.assignedTo == null && t.assignee.toLowerCase() == name.toLowerCase());
    }).toList();
    final memberDone = memberTasks.where((t) => t.status == TaskStatus.done).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LinearTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LinearTheme.surfaceBorder, width: 0.8),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: highlight ? LinearTheme.accent : const Color(0xFF2D313B),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: highlight ? LinearTheme.accent.withValues(alpha: 0.2) : LinearTheme.surfaceRaised,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        roleLabel,
                        style: TextStyle(
                          color: highlight ? LinearTheme.accentLight : LinearTheme.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(member.email, style: const TextStyle(color: LinearTheme.textMuted, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${memberTasks.length} việc', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              Text('$memberDone xong', style: const TextStyle(color: Color(0xFF10B981), fontSize: 11)),
            ],
          ),
          if (!isLeader && project.ownerId == auth.currentUser?.id)
            IconButton(
              icon: const Icon(Icons.close, color: LinearTheme.textMuted, size: 18),
              onPressed: () => projectProvider.removeMember(projectId: project.id, userId: member.id),
            ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: LinearTheme.accentLight, size: 18),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: LinearTheme.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }
}

class _InviteMemberDialog extends StatefulWidget {
  final ProjectModel project;
  const _InviteMemberDialog({required this.project});

  @override
  State<_InviteMemberDialog> createState() => _InviteMemberDialogState();
}

class _InviteMemberDialogState extends State<_InviteMemberDialog> {
  final _searchController = TextEditingController();
  bool _isAdding = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _invite(UserModel user, String name) async {
    setState(() => _isAdding = true);
    try {
      await ProjectProvider().addMember(
        projectId: widget.project.id,
        user: user,
        projectName: widget.project.name,
      );
      if (mounted) Navigator.pop(context, name);
    } catch (e) {
      if (mounted) {
        setState(() => _isAdding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi thêm thành viên: $e'), backgroundColor: LinearTheme.priorityUrgent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final memberIds = ProjectProvider().getUsersForProject(widget.project.id).map((u) => u.id).toSet();
    final query = _searchController.text.trim().toLowerCase();
    final results = query.isEmpty
        ? <UserModel>[]
        : AuthProvider().allMembers.where((u) => u.email.toLowerCase().contains(query) || u.fullname.toLowerCase().contains(query)).toList();

    return AlertDialog(
      backgroundColor: const Color(0xFF1E2025),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: const Text('Mời thành viên', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Tìm theo email hoặc tên...',
                hintStyle: const TextStyle(color: LinearTheme.textMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: LinearTheme.textSecondary, size: 18),
                filled: true,
                fillColor: LinearTheme.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: LinearTheme.surfaceBorder)),
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: query.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Nhập email thành viên để mời vào dự án.', style: TextStyle(color: LinearTheme.textSecondary, fontSize: 12.5)),
                    )
                  : results.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text('Không tìm thấy "$query"', style: const TextStyle(color: LinearTheme.textMuted, fontSize: 13)),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: results.length,
                          itemBuilder: (_, i) {
                            final user = results[i];
                            final name = user.fullname.isNotEmpty ? user.fullname : user.email.split('@').first;
                            final joined = memberIds.contains(user.id);
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: joined ? const Color(0xFF2D313B) : LinearTheme.accent,
                                child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                              title: Text(name, style: const TextStyle(color: Colors.white, fontSize: 14)),
                              subtitle: Text(user.email, style: const TextStyle(color: LinearTheme.textMuted, fontSize: 12)),
                              trailing: joined
                                  ? const Text('Đã tham gia', style: TextStyle(color: Color(0xFF10B981), fontSize: 11.5))
                                  : ElevatedButton(
                                      onPressed: _isAdding ? null : () => _invite(user, name),
                                      style: ElevatedButton.styleFrom(backgroundColor: LinearTheme.accent, foregroundColor: Colors.white),
                                      child: const Text('Mời', style: TextStyle(fontSize: 12)),
                                    ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng', style: TextStyle(color: LinearTheme.textMuted))),
      ],
    );
  }
}
