import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:quizi_flutter/providers/auth_provider.dart';
import 'package:quizi_flutter/models/course.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/widgets/add_course_dialog.dart';
import 'package:quizi_flutter/widgets/bulk_upload_dialog.dart';
import 'package:quizi_flutter/widgets/add_quiz_dialog.dart';
import 'package:quizi_flutter/models/user_profile.dart';
import 'package:quizi_flutter/screens/teacher/course_quizzes_screen.dart';
import 'package:quizi_flutter/widgets/app_sidebar.dart';
import 'package:quizi_flutter/widgets/notification_bell.dart';
import 'package:quizi_flutter/core/theme.dart';
import 'package:quizi_flutter/screens/teacher/quiz_results_screen.dart';
import 'package:quizi_flutter/widgets/stat_card.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  String _activeTab = 'overview';

  final Map<String, Widget> _tabs = {
    'overview': const TeacherOverviewPage(),
    'courses': const TeacherCoursesPage(),
    'students': const TeacherStudentsPage(),
    'quizzes': const TeacherQuizzesPage(),
    'gradings': const TeacherGradingPage(),
    'analytics': const TeacherAnalyticsPage(),
    'profile': const TeacherProfilePage(),
  };

  void _onTabSelected(String tab) {
    setState(() => _activeTab = tab);
  }

  // Updated to include 'courses' in bottom nav
  final List<String> _bottomNavKeys = ['overview', 'courses', 'students', 'analytics', 'profile'];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final profile = context.watch<AuthProvider>().profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(_activeTab.toUpperCase()),
        actions: [
          if (user != null) NotificationBell(userId: user.id),
          const SizedBox(width: 8),
        ],
      ),
      drawer: AppSidebar(
        currentTab: _activeTab,
        onTabSelected: _onTabSelected,
        onLogout: () => context.read<AuthProvider>().signOut(),
        userName: profile?.fullName ?? 'Instructor',
        userType: 'teacher',
      ),
      body: _tabs[_activeTab] ?? const Center(child: Text('Page not found')),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _bottomNavKeys.contains(_activeTab) ? _bottomNavKeys.indexOf(_activeTab) : 0,
        onTap: (index) => _onTabSelected(_bottomNavKeys[index]),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.layers), label: 'My Course'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Students'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Analytics'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class TeacherStudentsPage extends StatefulWidget {
  const TeacherStudentsPage({super.key});

  @override
  State<TeacherStudentsPage> createState() => _TeacherStudentsPageState();
}

class _TeacherStudentsPageState extends State<TeacherStudentsPage> {
  final _supabaseService = SupabaseService();
  List<Map<String, dynamic>> _allStudents = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  List<Course> _courses = [];
  List<Quiz> _allQuizzes = [];
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = true;

  int? _selectedCourseId;
  int? _selectedQuizId;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final teacherId = context.read<AuthProvider>().user!.id;
      final students = await _supabaseService.getEnrolledStudents(teacherId);
      final courses = await _supabaseService.getCourses(teacherId: teacherId);
      
      final courseIds = courses.map((c) => c.id).toList();
      List<Quiz> quizzes = [];
      if (courseIds.isNotEmpty) {
        final allQuizzes = await _supabaseService.getQuizzes();
        quizzes = allQuizzes.where((q) => courseIds.contains(q.courseId)).toList();
      }

      // Fetch results for all teacher's quizzes to know who took what
      final List<Map<String, dynamic>> allResults = [];
      for (final quiz in quizzes) {
        final results = await _supabaseService.getResults(quiz.id);
        for (final res in results) {
           allResults.add({'quiz_id': quiz.id, 'student_id': res.studentId});
        }
      }

      if (mounted) {
        setState(() {
          _allStudents = students;
          _filteredStudents = students;
          _courses = courses;
          _allQuizzes = quizzes;
          _results = allResults;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching students data: $e');
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredStudents = _allStudents.where((student) {
        final profile = student['profile'] as UserProfile;
        final enrolledCourseIds = student['enrolled_course_ids'] as List<int>;

        bool matchesCourse = _selectedCourseId == null || enrolledCourseIds.contains(_selectedCourseId);
        
        bool matchesQuiz = true;
        if (_selectedQuizId != null) {
          matchesQuiz = _results.any((r) => r['quiz_id'] == _selectedQuizId && r['student_id'] == profile.id);
        }

        return matchesCourse && matchesQuiz;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Column(
      children: [
        _buildFilters(),
        Expanded(
          child: Container(
            color: AppTheme.getSectionBg(context),
            child: _filteredStudents.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filteredStudents.length,
                  itemBuilder: (context, index) {
                    final data = _filteredStudents[index];
                    final profile = data['profile'] as UserProfile;
                    final courses = data['enrolled_courses'] as List;

                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                          child: Text(profile.fullName[0].toUpperCase()),
                        ),
                        title: Text(profile.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(profile.email),
                            const SizedBox(height: 4),
                            Text('Enrolled in: ${courses.join(", ")}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    final filteredQuizzes = _selectedCourseId == null 
        ? _allQuizzes 
        : _allQuizzes.where((q) => q.courseId == _selectedCourseId).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int?>(
              value: _selectedCourseId,
              decoration: const InputDecoration(
                labelText: 'Course',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Courses')),
                ..._courses.map((c) => DropdownMenuItem(value: c.id, child: Text(c.title))),
              ],
              onChanged: (val) {
                setState(() {
                  _selectedCourseId = val;
                  _selectedQuizId = null; // Reset quiz if course changes
                });
                _applyFilters();
              },
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: DropdownButtonFormField<int?>(
              value: _selectedQuizId,
              decoration: const InputDecoration(
                labelText: 'Quiz',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Quizzes')),
                ...filteredQuizzes.map((q) => DropdownMenuItem(value: q.id, child: Text(q.title))),
              ],
              onChanged: (val) {
                setState(() => _selectedQuizId = val);
                _applyFilters();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 60, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _allStudents.isEmpty ? 'No students enrolled yet.' : 'No students match your filters.',
            style: const TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class TeacherStatsGrid extends StatelessWidget {
  final Map<String, dynamic>? stats;
  const TeacherStatsGrid({super.key, this.stats});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 1,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: MediaQuery.of(context).size.width > 600 ? 1.5 : 2.5,
      children: [
        StatCard(
          title: 'Total Students',
          value: stats?['total_students']?.toString() ?? '0',
          trend: 'Enrolled',
          icon: Icons.people,
        ),
        StatCard(
          title: 'Quizzes Held',
          value: stats?['total_quizzes']?.toString() ?? '0',
          trend: 'Live & Draft',
          icon: Icons.description,
          iconColor: AppTheme.warning,
        ),
        StatCard(
          title: 'Avg. Score',
          value: '${stats?['avg_score'] ?? 0}%',
          trend: 'Class Performance',
          icon: Icons.analytics,
          iconColor: AppTheme.success,
        ),
        StatCard(
          title: 'Total Violations',
          value: stats?['total_violations']?.toString() ?? '0',
          trend: 'Across all quizzes',
          icon: Icons.warning,
          iconColor: AppTheme.error,
        ),
      ],
    );
  }
}

class TeacherOverviewPage extends StatefulWidget {
  const TeacherOverviewPage({super.key});

  @override
  State<TeacherOverviewPage> createState() => _TeacherOverviewPageState();
}

class _TeacherOverviewPageState extends State<TeacherOverviewPage> {
  final _supabaseService = SupabaseService();
  Map<String, dynamic>? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    try {
      final teacherId = context.read<AuthProvider>().user!.id;
      final stats = await _supabaseService.getTeacherStats(teacherId);
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching teacher stats: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Container(
      color: AppTheme.getSectionBg(context),
      child: ListView(
        padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Overview',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),
        TeacherStatsGrid(stats: _stats),
        const SizedBox(height: 32),
        if (_stats != null) TeacherCharts(stats: _stats!),
      ],
    ),);
  }
}

class TeacherCharts extends StatelessWidget {
  final Map<String, dynamic> stats;

  const TeacherCharts({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final engagement = stats['engagement'] as Map<String, dynamic>? ?? {};
    final trends = stats['trends'] as Map<String, dynamic>? ?? {};
    final grades = stats['grades'] as Map<String, dynamic>? ?? {};

    final quizPerformance = stats['quiz_performance'] as Map<String, dynamic>? ?? {};

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('Performance Overview (Avg Score per Quiz)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                SizedBox(
                  height: 250,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 105,
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() < quizPerformance.keys.length) {
                                final title = quizPerformance.keys.elementAt(value.toInt());
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(title.length > 8 ? '${title.substring(0, 5)}...' : title, style: const TextStyle(fontSize: 10)),
                                );
                              }
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: quizPerformance.entries.toList().asMap().entries.map((e) {
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                              toY: (e.value.value as num).toDouble(),
                              color: AppTheme.primary,
                              width: 25,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
// ... (rest of the cards)
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('Enrollment Trends (Last 6 Months)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                SizedBox(
                  height: 250,
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: true, drawVerticalLine: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() < trends.keys.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(trends.keys.elementAt(value.toInt()), style: const TextStyle(fontSize: 10)),
                                );
                              }
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: trends.values.toList().asMap().entries.map((e) {
                            return FlSpot(e.key.toDouble(), e.value.toDouble());
                          }).toList(),
                          isCurved: true,
                          color: AppTheme.primary,
                          barWidth: 4,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppTheme.primary.withValues(alpha: 0.1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('Class Engagement (Students per Course)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                SizedBox(
                  height: 300,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: (engagement.values.isNotEmpty ? engagement.values.map((e) => e as int).reduce((a, b) => a > b ? a : b).toDouble() : 0) + 5,
                      barTouchData: BarTouchData(enabled: true),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() < engagement.keys.length) {
                                final title = engagement.keys.elementAt(value.toInt());
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(title.length > 8 ? '${title.substring(0, 5)}...' : title, style: const TextStyle(fontSize: 10)),
                                );
                              }
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: const FlGridData(show: true, drawVerticalLine: false),
                      borderData: FlBorderData(show: false),
                      barGroups: engagement.entries.toList().asMap().entries.map((e) {
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                              toY: e.value.value.toDouble(),
                              color: AppTheme.primary,
                              width: 30,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('Grade Distribution', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                SizedBox(
                  height: 300,
                  child: PieChart(
                    PieChartData(
                      sections: grades.entries.map((e) {
                        Color color = AppTheme.primary;
                        if (e.key == 'Pass' || e.key.contains('80') || e.key.contains('60')) {
                          color = AppTheme.success;
                        } else if (e.key == 'Fail' || e.key.contains('<60')) {
                          color = AppTheme.danger;
                        }
                        return PieChartSectionData(
                          value: e.value.toDouble(),
                          title: '${e.key}\n${e.value}',
                          color: color,
                          radius: 100,
                          titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

}

class TeacherCoursesPage extends StatefulWidget {
  const TeacherCoursesPage({super.key});

  @override
  State<TeacherCoursesPage> createState() => _TeacherCoursesPageState();
}

class _TeacherCoursesPageState extends State<TeacherCoursesPage> {
  final _supabaseService = SupabaseService();
  List<Course> _courses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    try {
      final teacherId = context.read<AuthProvider>().user!.id;
      final courses = await _supabaseService.getCourses(teacherId: teacherId);
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('Error fetching courses: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await showDialog(
            context: context,
            builder: (_) => const AddCourseDialog(),
          );
          if (result == true) _fetchCourses();
        },
        label: const Text('Add Course'),
        icon: const Icon(Icons.add),
      ),
      body: _courses.isEmpty
          ? const Center(child: Text('No courses created yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _courses.length,
              itemBuilder: (context, index) {
                final course = _courses[index];
                return Card(
                  child: ListTile(
                    title: Text(course.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${course.courseCode} • ${course.subject}'),
                    trailing: PopupMenuButton(
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                          value: 'delete', 
                          child: Text('Delete', style: TextStyle(color: AppTheme.getDeleteColor(context))),
                        ),
                      ],
                      onSelected: (value) async {
                        if (value == 'edit') {
                          final result = await showDialog(
                            context: context,
                            builder: (_) => AddCourseDialog(course: course),
                          );
                          if (result == true) _fetchCourses();
                        } else if (value == 'delete') {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Course'),
                              content: const Text('Are you sure you want to delete this course and all its quizzes?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true), 
                                  child: Text('Delete', style: TextStyle(color: AppTheme.getDeleteColor(context))),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _supabaseService.deleteCourse(course.id);
                            _fetchCourses();
                          }
                        }
                      },
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CourseQuizzesScreen(course: course),
                        ),
                      ).then((_) => _fetchCourses());
                    },
                  ),
                );
              },
            ),
    );
  }
}

class TeacherQuizzesPage extends StatefulWidget {
  const TeacherQuizzesPage({super.key});

  @override
  State<TeacherQuizzesPage> createState() => _TeacherQuizzesPageState();
}

class _TeacherQuizzesPageState extends State<TeacherQuizzesPage> {
  final _supabaseService = SupabaseService();
  List<Quiz> _quizzes = [];
  List<Course> _courses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final teacherId = context.read<AuthProvider>().user!.id;
      final courses = await _supabaseService.getCourses(teacherId: teacherId);
      final allQuizzes = await _supabaseService.getQuizzes();
      // Filter quizzes that belong to the teacher's courses
      final courseIds = courses.map((c) => c.id).toSet();
      final quizzes = allQuizzes.where((q) => courseIds.contains(q.courseId)).toList();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _quizzes = quizzes;
        _isLoading = false;
      });

      // Background auto-repair for consistency
      _repairTotalMarks(quizzes);
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching data: $e');
    }
  }

  Future<void> _repairTotalMarks(List<Quiz> quizzes) async {
    final supabaseService = SupabaseService();
    bool updated = false;
    for (var quiz in quizzes) {
      try {
        await supabaseService.updateQuizTotalMarks(quiz.id);
        updated = true;
      } catch (e) {
        debugPrint('Auto-repair failed for quiz ${quiz.id}: $e');
      }
    }
    if (updated && mounted) {
      // Re-fetch once to show corrected marks
      _fetchData();
    }
  }


  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await showDialog(
            context: context,
            builder: (_) => AddQuizDialog(courses: _courses),
          );
          if (result == true) _fetchData();
        },
        heroTag: 'add',
        label: const Text('Add Quiz'),
        icon: const Icon(Icons.add),
      ),
      body: _quizzes.isEmpty
          ? const Center(child: Text('No quizzes created yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _quizzes.length,
              itemBuilder: (context, index) {
                final quiz = _quizzes[index];
                return Card(
                  child: ListTile(
                    title: Text(quiz.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Duration: ${quiz.duration} mins • Marks: ${quiz.totalMarks}'),
                    trailing: PopupMenuButton(
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        const PopupMenuItem(value: 'results', child: Text('View Results')),
                        PopupMenuItem(
                          value: 'delete', 
                          child: Text('Delete', style: TextStyle(color: AppTheme.getDeleteColor(context))),
                        ),
                      ],
                      onSelected: (value) async {
                        if (value == 'edit') {
                          final result = await showDialog(
                            context: context,
                            builder: (_) => AddQuizDialog(courses: _courses, quiz: quiz),
                          );
                          if (result == true) _fetchData();
                        } else if (value == 'results') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuizResultsScreen(quizId: quiz.id, quizTitle: quiz.title),
                            ),
                          );
                        } else if (value == 'delete') {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Quiz'),
                              content: const Text('Are you sure you want to delete this quiz?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true), 
                                  child: Text('Delete', style: TextStyle(color: AppTheme.getDeleteColor(context))),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _supabaseService.deleteQuiz(quiz.id);
                            _fetchData();
                          }
                        }
                      },
                    ),
                    onTap: () {
                      // Navigate to quiz details/questions
                    },
                  ),
                );
              },
            ),
    );
  }
}

class TeacherAnalyticsPage extends StatefulWidget {
  const TeacherAnalyticsPage({super.key});

  @override
  State<TeacherAnalyticsPage> createState() => _TeacherAnalyticsPageState();
}

class _TeacherAnalyticsPageState extends State<TeacherAnalyticsPage> {
  final _supabaseService = SupabaseService();
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _violations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final teacherId = context.read<AuthProvider>().user!.id;
      final stats = await _supabaseService.getTeacherStats(teacherId);
      final violations = await _supabaseService.getRecentViolations(teacherId);
      
      if (mounted) {
        setState(() {
          _stats = stats;
          _violations = violations;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching analytics: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildStatCard('Total Quizzes', _stats?['total_quizzes']?.toString() ?? '0', Icons.quiz, AppTheme.info),
        _buildStatCard('Avg Score', '${_stats?['avg_score'] ?? 0}%', Icons.analytics, AppTheme.success),
        _buildStatCard('Total Violations', _stats?['total_violations']?.toString() ?? '0', Icons.remove_red_eye, AppTheme.error, subtitle: 'Eye Tracking Alerts'),
        const SizedBox(height: 24),
        const Text('Recent Eye Tracking Violations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (_violations.isEmpty) const Text('No recent violations reported.', style: TextStyle(color: Colors.grey)),
        ..._violations.map((v) => _buildViolationTile(v)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, {String? subtitle}) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color, size: 32),
        title: Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.redAccent)) : null,
        trailing: Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildViolationTile(Map<String, dynamic> data) {
    final date = DateTime.parse(data['date'] as String);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.error.withValues(alpha: 0.1), 
          child: const Icon(Icons.warning, color: AppTheme.error),
        ),
        title: Text(data['student_name'] ?? 'Unknown Student'),
        subtitle: Text('${data['quiz_title']} • ${date.day}/${date.month}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${data['violation_count']} Violations', style: const TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class TeacherProfilePage extends StatefulWidget {
  const TeacherProfilePage({super.key});

  @override
  State<TeacherProfilePage> createState() => _TeacherProfilePageState();
}

class _TeacherProfilePageState extends State<TeacherProfilePage> {
  final _profileFormKey = GlobalKey<FormState>();
  final _emailFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _mobileController;
  late TextEditingController _universityController;
  late TextEditingController _departmentController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  late TextEditingController _oldPasswordController;
  late TextEditingController _confirmPasswordController;


  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    _nameController = TextEditingController(text: profile?.fullName);
    _mobileController = TextEditingController(text: profile?.mobile);
    _universityController = TextEditingController(text: profile?.university);
    _departmentController = TextEditingController(text: profile?.department);
    _emailController = TextEditingController(text: profile?.email);
    _passwordController = TextEditingController();
    _oldPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();

  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _universityController.dispose();
    _departmentController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _oldPasswordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final profile = authProvider.profile;

    if (profile == null) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: CircleAvatar(radius: 50, child: Icon(Icons.person, size: 50))),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                Text(
                  profile.fullName,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  profile.email,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _profileFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Personal Details', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    _buildTextField(_nameController, 'Full Name', Icons.person, validator: (v) => v!.isEmpty ? 'Required' : null),
                    const SizedBox(height: 12),
                    _buildTextField(_mobileController, 'Mobile', Icons.phone),
                    const SizedBox(height: 12),
                    _buildTextField(_universityController, 'University', Icons.school, validator: (v) => v!.isEmpty ? 'Required' : null),
                    const SizedBox(height: 12),
                    _buildTextField(_departmentController, 'Department', Icons.work, validator: (v) => v!.isEmpty ? 'Required' : null),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: authProvider.isLoading ? null : _updateProfile,
                      child: const Text('Update Profile'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _emailFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Change Email', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    _buildTextField(_emailController, 'New Email', Icons.email, validator: (v) => v!.contains('@') ? null : 'Invalid email'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: authProvider.isLoading ? null : _updateEmail,
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.getEditColor(context)),
                      child: Text('Change Email', style: TextStyle(color: Theme.of(context).brightness == Brightness.light ? Colors.white : Colors.black)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _passwordFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Change Password', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    _buildTextField(_oldPasswordController, 'Old Password', Icons.lock_outline, obscureText: true, validator: (v) => v!.isEmpty ? 'Required' : null),
                    const SizedBox(height: 12),
                    _buildTextField(_passwordController, 'New Password', Icons.lock, obscureText: true, validator: (v) => v!.length >= 6 ? null : 'Min 6 characters'),
                    const SizedBox(height: 12),
                    _buildTextField(_confirmPasswordController, 'Confirm New Password', Icons.lock_reset, obscureText: true, validator: (v) {
                      if (v!.isEmpty) return 'Required';
                      if (v != _passwordController.text) return 'Passwords do not match';
                      return null;
                    }),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: authProvider.isLoading ? null : _updatePassword,
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.getDeleteColor(context)),
                      child: const Text('Change Password'),
                    ),
                  ],
                ),

              ),
            ),
          ),
          const SizedBox(height: 40),
          ElevatedButton.icon(
            onPressed: () => context.read<AuthProvider>().signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.getDeleteColor(context),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool obscureText = false, String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _updateProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    final authProvider = context.read<AuthProvider>();
    final currentProfile = authProvider.profile!;
    final updatedProfile = UserProfile(
      id: currentProfile.id,
      fullName: _nameController.text.trim(),
      email: currentProfile.email,
      mobile: _mobileController.text.trim(),
      userType: currentProfile.userType,
      studentId: currentProfile.studentId,
      degree: currentProfile.degree,
      department: _departmentController.text.trim(),
      university: _universityController.text.trim(),
    );

    try {
      await authProvider.updateProfile(updatedProfile);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error));
    }
  }

  void _updateEmail() async {
    if (!_emailFormKey.currentState!.validate()) return;
    try {
      await context.read<AuthProvider>().updateEmail(_emailController.text.trim());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email updated! Please check your new email for verification.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error));
    }
  }

  void _updatePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    final authProvider = context.read<AuthProvider>();
    try {
      // 1. Verify old password
      final isVerified = await authProvider.verifyOldPassword(_oldPasswordController.text.trim());
      if (!isVerified) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('Old password is incorrect'), backgroundColor: AppTheme.error),
          );
        }
        return;
      }

      // 2. Update to new password
      await authProvider.updatePassword(_passwordController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated successfully!')));
        _passwordController.clear();
        _oldPasswordController.clear();
        _confirmPasswordController.clear();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error));
    }
  }

}

class TeacherGradingPage extends StatefulWidget {
  const TeacherGradingPage({super.key});

  @override
  State<TeacherGradingPage> createState() => _TeacherGradingPageState();
}

class _TeacherGradingPageState extends State<TeacherGradingPage> {
  final _supabaseService = SupabaseService();
  List<Course> _courses = [];
  List<Quiz> _quizzes = [];
  List<Map<String, dynamic>> _results = [];
  
  Course? _selectedCourse;
  Quiz? _selectedQuiz;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    try {
      final teacherId = context.read<AuthProvider>().user!.id;
      final courses = await _supabaseService.getCourses(teacherId: teacherId);
      if (mounted) setState(() { _courses = courses; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchQuizzes(int courseId) async {
    setState(() => _isLoading = true);
    try {
      final allQuizzes = await _supabaseService.getQuizzes();
      final quizzes = allQuizzes.where((q) => q.courseId == courseId).toList();
      if (mounted) setState(() { _quizzes = quizzes; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchResults(int quizId) async {
    setState(() => _isLoading = true);
    try {
      final results = await _supabaseService.getQuizResultsForTeacher(quizId);
      if (mounted) setState(() { _results = results; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              DropdownButtonFormField<Course>(
                initialValue: _selectedCourse,
                hint: const Text('Select Course'),
                items: _courses.map((c) => DropdownMenuItem(value: c, child: Text(c.title))).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedCourse = val;
                    _selectedQuiz = null;
                    _quizzes = [];
                    _results = [];
                  });
                  if (val != null) _fetchQuizzes(val.id);
                },
                decoration: InputDecoration(
                  labelText: 'Course',
                  prefixIcon: const Icon(Icons.school),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Quiz>(
                initialValue: _selectedQuiz,
                hint: const Text('Select Quiz'),
                items: _quizzes.map((q) => DropdownMenuItem(value: q, child: Text(q.title))).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedQuiz = val;
                    _results = [];
                  });
                  if (val != null) _fetchResults(val.id);
                },
                decoration: InputDecoration(
                  labelText: 'Quiz',
                  prefixIcon: const Icon(Icons.quiz),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : _results.isEmpty 
              ? const Center(child: Text('No submissions found or select a quiz.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final res = _results[index];
                    final profile = UserProfile.fromJson(res['profile']);
                    return Card(
                      child: ListTile(
                        title: Text(profile.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Score: ${res['score']} / ${res['total_marks']}'),
                        trailing: ElevatedButton(
                          onPressed: () async {
                            final result = await showDialog<bool>(
                              context: context,
                              builder: (context) => GradeSubmissionDialog(
                                submission: res,
                                quizId: _selectedQuiz!.id,
                              ),
                            );
                            if (result == true && _selectedQuiz != null) {
                              _fetchResults(_selectedQuiz!.id);
                            }
                          },
                          child: const Text('Review & Grade'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
