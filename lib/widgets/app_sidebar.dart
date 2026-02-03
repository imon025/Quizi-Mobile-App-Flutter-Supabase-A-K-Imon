import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quizi_flutter/providers/theme_provider.dart';
import 'package:quizi_flutter/core/theme.dart';

class AppSidebar extends StatelessWidget {
  final String currentTab;
  final Function(String) onTabSelected;
  final VoidCallback onLogout;
  final String userName;
  final String userType;
  final String? studentId;

  const AppSidebar({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
    required this.onLogout,
    required this.userName,
    required this.userType,
    this.studentId,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Drawer(
      backgroundColor: isDark ? AppTheme.darkAppBg : AppTheme.lightPageBg,
      child: Column(
        children: [
          /// ================= PROFILE HEADER =================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark 
                  ? [AppTheme.primary, AppTheme.primarySoft] 
                  : [AppTheme.primary, AppTheme.secondary],
              ),
              borderRadius: const BorderRadius.only(
                bottomRight: Radius.circular(32),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person_rounded, color: AppTheme.primary, size: 40),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                if (studentId != null && studentId!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'ID: $studentId',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    userType.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// ================= MENU =================
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildItem(context, 'overview', Icons.home, 'Overview'),

                if (userType == 'teacher') ...[
                  _buildItem(context, 'courses', Icons.layers, 'My Courses'),
                  _buildItem(context, 'students', Icons.people, 'Students'),
                  _buildItem(context, 'quizzes', Icons.description, 'Quizzes'),
                  _buildItem(context, 'gradings', Icons.check_circle, 'Check Answer'),
                  _buildItem(context, 'analytics', Icons.bar_chart, 'Analytics'),
                ] else ...[
                  _buildItem(context, 'my-courses', Icons.layers, 'My Courses'),
                  _buildItem(context, 'browse', Icons.search, 'Browse Courses'),
                  _buildItem(context, 'quizzes', Icons.book, 'Quizzes'),
                  _buildItem(context, 'reports', Icons.bar_chart, 'Answered History'),
                ],

                const Divider(),
                _buildItem(context, 'profile', Icons.person, 'Profile'),
              ],
            ),
          ),

          /// ================= THEME =================
          _buildItem(
            context,
            'theme',
            isDark ? Icons.light_mode : Icons.dark_mode,
            isDark ? 'Light Mode' : 'Dark Mode',
            onTap: () {
              final provider = context.read<ThemeProvider>();
              provider.toggleTheme(provider.themeMode == ThemeMode.light);
            },
          ),

          /// ================= LOGOUT =================
          _buildItem(
            context,
            'logout',
            Icons.logout,
            'Logout',
            color: AppTheme.getDeleteColor(context),
            onTap: onLogout,
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    String tab,
    IconData icon,
    String label, {
    Color? color,
    VoidCallback? onTap,
  }) {
    final bool isActive = currentTab == tab;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      leading: Icon(
        icon,
        color: isActive 
          ? AppTheme.primary 
          : (color ?? (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
      ),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isActive 
            ? AppTheme.primary 
            : (color ?? (isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isActive,
      onTap: onTap ??
          () {
            onTabSelected(tab);
            Navigator.pop(context);
          },
    );
  }
}
