import 'package:flutter/material.dart';
import 'package:do_an_flutter/core/theme/linear_theme.dart';
import 'package:do_an_flutter/features/dashboard/views/dashboard_view.dart';
import 'package:do_an_flutter/features/inbox/views/inbox_page.dart';
import 'package:do_an_flutter/features/projects/views/projects_page.dart';
import 'package:do_an_flutter/features/settings/views/settings_page.dart';
import 'package:do_an_flutter/features/tasks/task_main_page.dart';
import 'widgets/floating_toolbar.dart';
import 'widgets/main_app_bar.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int currentIndex = 1; // Mặc định mở tab Công việc

  static const List<Widget> _pages = [
    InboxPage(),
    TaskMainPage(),
    ProjectsPage(),
    DashboardView(),
    SettingsPage(),
  ];

  static const List<String> _titles = [
    'Thông báo',
    'Công việc',
    'Dự án',
    'Thống kê',
    'Cài đặt',
  ];

  @override
  Widget build(BuildContext context) {
    final safeIndex = currentIndex.clamp(0, _pages.length - 1);

    return Scaffold(
      backgroundColor: LinearTheme.background,
      appBar: MainAppBar(
        title: _titles[safeIndex],
        currentIndex: safeIndex,
      ),
      body: _pages[safeIndex],
      bottomNavigationBar: FloatingToolbar(
        currentIndex: safeIndex,
        onTabSelected: (index) => setState(() => currentIndex = index),
      ),
    );
  }
}
