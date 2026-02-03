import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quizi_flutter/providers/auth_provider.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/screens/student/quiz_details_screen.dart';
import 'package:quizi_flutter/core/theme.dart';

class StudentCourseDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> courseData; // Contains course fields + teacher_name
  const StudentCourseDetailsScreen({super.key, required this.courseData});

  @override
  State<StudentCourseDetailsScreen> createState() => _StudentCourseDetailsScreenState();
}

class _StudentCourseDetailsScreenState extends State<StudentCourseDetailsScreen> {
  final _supabaseService = SupabaseService();
  List<Quiz> _quizzes = [];
  Set<int> _attemptedQuizIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQuizzes();
  }

  Future<void> _fetchQuizzes() async {
    try {
      final studentId = context.read<AuthProvider>().profile!.id;
      final courseId = widget.courseData['id'];
      
      final results = await Future.wait([
        _supabaseService.getQuizzes(courseId: courseId),
        _supabaseService.getAttemptedQuizIds(studentId),
      ]);

      if (mounted) {
        setState(() {
          _quizzes = results[0] as List<Quiz>;
          _attemptedQuizIds = results[1] as Set<int>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching quizzes: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.courseData['title'];
    final code = widget.courseData['course_code'];
    final teacher = widget.courseData['teacher_name'];

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            width: double.infinity,
            color: AppTheme.primary.withValues(alpha: 0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                const SizedBox(height: 8),
                Text('Course Code: $code', style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.person, size: 18, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text('Instructor: $teacher', style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _quizzes.isEmpty
                    ? const Center(child: Text('No quizzes available for this course.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _quizzes.length,
                        itemBuilder: (context, index) {
                          final quiz = _quizzes[index];
                          final isCompleted = _attemptedQuizIds.contains(quiz.id);
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isCompleted ? AppTheme.success.withValues(alpha: 0.1) : null,
                                child: Icon(isCompleted ? Icons.check : Icons.quiz, color: isCompleted ? AppTheme.success : null),
                              ),
                              title: Text(quiz.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${quiz.totalMarks} Marks • ${quiz.duration} mins'),
                              trailing: isCompleted 
                                ? const Text('Completed', style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold))
                                : const Icon(Icons.arrow_forward_ios, size: 16),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => QuizDetailsScreen(quiz: quiz, isCompleted: isCompleted)),
                                );
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
