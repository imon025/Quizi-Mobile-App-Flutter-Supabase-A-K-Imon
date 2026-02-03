import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:quizi_flutter/providers/auth_provider.dart';
import 'package:quizi_flutter/models/course.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/models/user_profile.dart';
import 'package:quizi_flutter/widgets/app_sidebar.dart';
import 'package:quizi_flutter/widgets/notification_bell.dart';
import 'package:quizi_flutter/widgets/stat_card.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/screens/student/quiz_attempt_detail_screen.dart';
import 'package:quizi_flutter/screens/student/quiz_details_screen.dart';
import 'package:quizi_flutter/models/result.dart';
import 'package:quizi_flutter/screens/student/student_course_details_screen.dart';
import 'package:quizi_flutter/core/theme.dart';


class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  String _activeTab = 'overview';

  final Map<String, Widget> _tabs = {
    'overview': const StudentOverviewPage(),
    'my-courses': const StudentMyQuizzesPage(),
    'browse': const StudentDiscoverPage(),
    'quizzes': const StudentAllQuizzesPage(),
    'reports': const StudentResultsPage(),
    'profile': const StudentProfilePage(),
  };


  void _onTabSelected(String tab) {
    setState(() => _activeTab = tab);
  }

  final List<String> _tabKeys = ['overview', 'my-courses', 'browse', 'reports', 'profile'];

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
        userName: profile?.fullName ?? 'Student',
        userType: 'student',
        studentId: profile?.studentId,
      ),
      body: _tabs[_activeTab] ?? const Center(child: Text('Page not found')),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabKeys.contains(_activeTab) ? _tabKeys.indexOf(_activeTab) : 0,
        onTap: (index) => _onTabSelected(_tabKeys[index]),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.layers), label: 'Courses'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Browse'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class StudentOverviewPage extends StatefulWidget {
  const StudentOverviewPage({super.key});

  @override
  State<StudentOverviewPage> createState() => _StudentOverviewPageState();
}

class _StudentOverviewPageState extends State<StudentOverviewPage> {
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
      final studentId = context.read<AuthProvider>().user!.id;
      final stats = await _supabaseService.getStudentStats(studentId);
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching student stats: $e');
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
          'Student Dashboard',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 1,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.5,
          children: [
            StatCard(
              title: 'Active Courses',
              value: _stats?['active_courses']?.toString() ?? '0',
              trend: 'Enrolled',
              icon: Icons.book,
              iconColor: AppTheme.primary,
            ),
            StatCard(
              title: 'Quizzes Taken',
              value: _stats?['total_quizzes']?.toString() ?? '0',
              trend: 'Lifetime',
              icon: Icons.quiz,
              iconColor: AppTheme.warning,
            ),
            StatCard(
              title: 'Average Score',
              value: '${_stats?['avg_score'] ?? 0}%',
              trend: 'Performance',
              icon: Icons.stars,
              iconColor: AppTheme.success,
            ),
          ],
        ),
        const SizedBox(height: 32),
        if (_stats != null) ProductivityChart(stats: _stats!),
      ],
    ),);
  }
}

class ProductivityChart extends StatelessWidget {
  final Map<String, dynamic> stats;
  const ProductivityChart({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final productivity = stats['productivity'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('Productivity (Quizzes in last 7 days)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: (productivity.values.isNotEmpty ? productivity.values.map((e) => (e as int)).reduce((a, b) => a > b ? a : b).toDouble() : 0) + 2,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => FlLine(color: AppTheme.lightDivider, strokeWidth: 1),
                  ),
                  barTouchData: BarTouchData(enabled: true),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() < productivity.keys.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(productivity.keys.elementAt(value.toInt()), style: const TextStyle(fontSize: 10)),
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
                  barGroups: productivity.entries.toList().asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value.value.toDouble(),
                          color: AppTheme.primary,
                          width: 20,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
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
    );
  }
}

class StudentDiscoverPage extends StatefulWidget {
  const StudentDiscoverPage({super.key});

  @override
  State<StudentDiscoverPage> createState() => _StudentDiscoverPageState();
}

class _StudentDiscoverPageState extends State<StudentDiscoverPage> {
  final _supabaseService = SupabaseService();
  List<Course> _allCourses = [];
  Set<int> _enrolledCourseIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    try {
      final studentId = context.read<AuthProvider>().user!.id;
      final courses = await _supabaseService.getCourses();
      final enrolledIds = await _supabaseService.getEnrolledCourseIds(studentId);
      
      if (!mounted) return;
      setState(() {
        _allCourses = courses.where((c) => c.isActive).toList();
        _enrolledCourseIds = enrolledIds;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('Error fetching courses: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Container(
      color: AppTheme.getSectionBg(context),
      child: _allCourses.isEmpty
        ? const Center(child: Text('No courses available to join.'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _allCourses.length,
            itemBuilder: (context, index) {
              final course = _allCourses[index];
              final isEnrolled = _enrolledCourseIds.contains(course.id);
              
              return Card(
                child: ListTile(
                  title: Text(course.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${course.courseCode} • ${course.subject}'),
                  trailing: ElevatedButton(
                    onPressed: isEnrolled ? null : () => _enroll(course),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isEnrolled ? Colors.grey[300] : null,
                      foregroundColor: isEnrolled ? Colors.grey[600] : null,
                    ),
                    child: Text(isEnrolled ? 'Enrolled' : 'Join'),
                  ),
                ),
              );
            },
          ),
    );
  }

  void _enroll(Course course) async {
    String? accessKey;
    if (course.accessKey != null && course.accessKey!.isNotEmpty) {
      accessKey = await _showKeyDialog('Course Access Key');
      if (accessKey == null) return;
    }

    try {
      if (!mounted) return;
      final studentId = context.read<AuthProvider>().user!.id;
      await _supabaseService.enrollCourse(studentId, course.id, accessKey);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enrolled in ${course.title}')));
        _fetchCourses(); // Refresh list to update status
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
      }
    }
  }

  Future<String?> _showKeyDialog(String title) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Enter Key')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Submit')),
        ],
      ),
    );
  }
}

class StudentMyQuizzesPage extends StatefulWidget {
  const StudentMyQuizzesPage({super.key});

  @override
  State<StudentMyQuizzesPage> createState() => _StudentMyQuizzesPageState();
}

class _StudentMyQuizzesPageState extends State<StudentMyQuizzesPage> {
  final _supabaseService = SupabaseService();
  List<Map<String, dynamic>> _enrolledCoursesData = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    try {
      final studentId = context.read<AuthProvider>().user!.id;
      final coursesData = await _supabaseService.getEnrolledCoursesWithTeacher(studentId);
      if (mounted) {
        setState(() {
          _enrolledCoursesData = coursesData;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching courses: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Container(
      color: AppTheme.getSectionBg(context),
      child: _enrolledCoursesData.isEmpty
        ? const Center(child: Text('You are not enrolled in any courses.'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _enrolledCoursesData.length,
            itemBuilder: (context, index) {
              final data = _enrolledCoursesData[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StudentCourseDetailsScreen(courseData: data),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              data['title'],
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primary),
                            ),
                            const Icon(Icons.arrow_forward, color: Colors.grey),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Code: ${data['course_code']}', style: const TextStyle(color: Colors.black87)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.person, size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              'Instructor: ${data['teacher_name']}',
                              style: const TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }
}

class StudentAllQuizzesPage extends StatefulWidget {
  const StudentAllQuizzesPage({super.key});

  @override
  State<StudentAllQuizzesPage> createState() => _StudentAllQuizzesPageState();
}

class _StudentAllQuizzesPageState extends State<StudentAllQuizzesPage> {
  final _supabaseService = SupabaseService();
  List<Quiz> _allQuizzes = [];
  List<Quiz> _filteredQuizzes = [];
  List<Map<String, dynamic>> _enrolledCourses = [];
  Set<int> _attemptedQuizIds = {};
  int? _selectedCourseId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final studentId = context.read<AuthProvider>().user!.id;

      final courses = await _supabaseService.getEnrolledCoursesWithTeacher(studentId);
      final courseIds = courses.map((c) => c['id'] as int).toList();
      
      final results = await Future.wait([
        _supabaseService.getQuizzesByCourseIds(courseIds),
        _supabaseService.getAttemptedQuizIds(studentId),
      ]);

      if (mounted) {
        setState(() {
          _enrolledCourses = courses;
          _allQuizzes = results[0] as List<Quiz>;
          _filteredQuizzes = _allQuizzes;
          _attemptedQuizIds = results[1] as Set<int>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error loading all quizzes: $e');
    }
  }

  void _filterQuizzes(int? courseId) {
    setState(() {
      _selectedCourseId = courseId;
      if (courseId == null) {
        _filteredQuizzes = _allQuizzes;
      } else {
        _filteredQuizzes = _allQuizzes.where((q) => q.courseId == courseId).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Container(
      color: AppTheme.getSectionBg(context),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: DropdownButtonFormField<int>(
              value: _selectedCourseId,
              decoration: InputDecoration(
                labelText: 'Filter by Course',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.filter_list),
                filled: true,
                fillColor: Theme.of(context).cardColor,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Courses')),
                ..._enrolledCourses.map((c) => DropdownMenuItem(
                      value: c['id'] as int,
                      child: Text(c['title'], overflow: TextOverflow.ellipsis),
                    )),
              ],
              onChanged: _filterQuizzes,
            ),
          ),
          Expanded(
            child: _filteredQuizzes.isEmpty
                ? const Center(child: Text('No quizzes found for this selection.'))
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredQuizzes.length,
                      itemBuilder: (context, index) {
                        final quiz = _filteredQuizzes[index];
                        final isCompleted = _attemptedQuizIds.contains(quiz.id);
                        final course = _enrolledCourses.firstWhere((c) => c['id'] == quiz.courseId, orElse: () => {});

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: isCompleted 
                                  ? AppTheme.success.withValues(alpha: 0.1) 
                                  : AppTheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isCompleted ? Icons.check_circle : Icons.quiz_outlined, 
                                color: isCompleted ? AppTheme.success : AppTheme.primary,
                                size: 30,
                              ),
                            ),
                            title: Text(
                              quiz.title, 
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.assignment_outlined, size: 14, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${quiz.totalMarks} Marks • ${quiz.duration} mins',
                                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  if (course.isNotEmpty)
                                    Row(
                                      children: [
                                        const Icon(Icons.school_outlined, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            course['title'],
                                            style: TextStyle(
                                              fontSize: 13, 
                                              color: AppTheme.primary, 
                                              fontWeight: FontWeight.w500,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                            trailing: isCompleted 
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.success.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'COMPLETED',
                                    style: TextStyle(
                                      color: AppTheme.success, 
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                )
                              : Icon(Icons.chevron_right, color: Colors.grey[400]),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => QuizDetailsScreen(
                                    quiz: quiz, 
                                    isCompleted: isCompleted,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class StudentResultsPage extends StatefulWidget {

  const StudentResultsPage({super.key});

  @override
  State<StudentResultsPage> createState() => _StudentResultsPageState();
}

class _StudentResultsPageState extends State<StudentResultsPage> {
  final _supabaseService = SupabaseService();
  List<QuizResult> _allResults = [];
  List<QuizResult> _filteredResults = [];
  List<Map<String, dynamic>> _courses = [];
  int? _selectedCourseId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final studentId = context.read<AuthProvider>().user!.id;
      final results = await _supabaseService.getMyResults(studentId);
      final courses = await _supabaseService.getEnrolledCoursesWithTeacher(studentId);
      if (mounted) {
        setState(() {
          _allResults = results;
          _filteredResults = results;
          _courses = courses;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error loading results data: $e');
    }
  }

  void _filterResults(int? courseId) {
    setState(() {
      _selectedCourseId = courseId;
      if (courseId == null) {
        _filteredResults = _allResults;
      } else {
        _filteredResults = _allResults.where((r) => r.courseId == courseId).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Container(
      color: AppTheme.getSectionBg(context),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: DropdownButtonFormField<int>(
              initialValue: _selectedCourseId,
              decoration: InputDecoration(
                labelText: 'Filter by Course',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.filter_list),
                filled: true,
                fillColor: Theme.of(context).cardColor,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Courses')),
                ..._courses.map((c) => DropdownMenuItem(
                      value: c['id'] as int,
                      child: Text(c['title'], overflow: TextOverflow.ellipsis),
                    )),
              ],
              onChanged: _filterResults,
            ),
          ),
          Expanded(
            child: _filteredResults.isEmpty
                ? const Center(child: Text('No quiz results found for this selection.'))
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredResults.length,
                      itemBuilder: (context, index) {
                        final res = _filteredResults[index];
                        final percentage = (res.score / res.totalMarks) * 100;
                        final isPassed = percentage >= 40;

                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => QuizAttemptDetailScreen(
                                  result: res,
                                  quizTitle: res.quizTitle ?? 'Quiz Attempt',
                                ),
                              ),
                            );
                          },
                          child: Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: AppTheme.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${percentage.round()}%',
                                        style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary, fontSize: 14),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          res.quizTitle ?? 'Quiz Attempt',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        Text(
                                          '${res.completedAt.day}/${res.completedAt.month}/${res.completedAt.year} • ${res.score} / ${res.totalMarks}',
                                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isPassed ? AppTheme.success.withValues(alpha: 0.1) : AppTheme.danger.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      isPassed ? 'Passed' : 'Failed',
                                      style: TextStyle(
                                        color: isPassed ? AppTheme.success : AppTheme.danger,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),

        ],
      ),
    );
  }
}

class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({super.key});

  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  final _profileFormKey = GlobalKey<FormState>();
  final _emailFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _mobileController;
  late TextEditingController _universityController;
  late TextEditingController _studentIdController;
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
    _studentIdController = TextEditingController(text: profile?.studentId);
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
    _studentIdController.dispose();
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
                    _buildTextField(_studentIdController, 'Student ID', Icons.badge, validator: (v) => v!.isEmpty ? 'Required' : null),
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

          const SizedBox(height: 24),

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
      studentId: _studentIdController.text.trim(),
      degree: currentProfile.degree,
      department: currentProfile.department,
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
