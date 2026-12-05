import 'package:flutter/material.dart';
import 'core/services/local_notify_service.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/linear_theme.dart';
import 'core/theme/app_theme.dart';
import 'core/layout/main_layout.dart';
import 'features/auth/state/auth_provider.dart';
import 'features/auth/views/login_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo kết nối Supabase tập trung
  await SupabaseService.initialize();
  await LocalNotifyService().initialize();

  runApp(const LinearApp());
}

class LinearApp extends StatelessWidget {
  const LinearApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Linear Task Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme.copyWith(
        scaffoldBackgroundColor: LinearTheme.background,
        colorScheme: const ColorScheme.dark(
          primary: LinearTheme.accent,
          surface: LinearTheme.surface,
        ),
      ),
      home: ListenableBuilder(
        listenable: AuthProvider(),
        builder: (context, _) {
          return AuthProvider().isAuthenticated
              ? const MainLayout()
              : const LoginPage();
        },
      ),
    );
  }
}
