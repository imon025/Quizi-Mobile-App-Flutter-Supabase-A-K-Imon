import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quizi_flutter/core/supabase_config.dart';
import 'package:quizi_flutter/core/theme.dart';
import 'package:quizi_flutter/providers/auth_provider.dart';
import 'package:quizi_flutter/screens/onboarding/onboarding_screen.dart';
import 'package:quizi_flutter/screens/student/student_dashboard.dart';
import 'package:quizi_flutter/screens/teacher/teacher_dashboard.dart';

import 'package:quizi_flutter/providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await SupabaseConfig.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const QuiziApp(),
    ),
  );
}

class QuiziApp extends StatelessWidget {
  const QuiziApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    
    return MaterialApp(
      title: 'Quizi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    
    if (authProvider.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!authProvider.isAuthenticated) {
      return const OnboardingScreen();
    }

    final userType = authProvider.profile?.userType;
    if (userType == 1) {
      return const TeacherDashboard();
    } else if (userType == 0) {
      return const StudentDashboard();
    }

    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
