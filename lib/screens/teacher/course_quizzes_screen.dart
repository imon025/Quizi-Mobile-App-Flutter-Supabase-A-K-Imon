import 'package:flutter/material.dart';
import 'package:quizi_flutter/models/course.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/widgets/add_quiz_dialog.dart';
import 'package:quizi_flutter/widgets/bulk_upload_dialog.dart';
import 'package:quizi_flutter/screens/teacher/question_management_screen.dart';

class CourseQuizzesScreen extends StatefulWidget {
  final Course course;
  const CourseQuizzesScreen({super.key, required this.course});

  @override
  State<CourseQuizzesScreen> createState() => _CourseQuizzesScreenState();
}

class _CourseQuizzesScreenState extends State<CourseQuizzesScreen> {
  final _supabaseService = SupabaseService();
  List<Quiz> _quizzes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQuizzes();
  }

  Future<void> _fetchQuizzes() async {
    try {
      final quizzes = await _supabaseService.getQuizzes(courseId: widget.course.id);
      if (!mounted) return;
      setState(() {
        _quizzes = quizzes;
        _isLoading = false;
      });

      // Background auto-repair: Re-sync total marks for these quizzes to ensure accuracy
      _repairTotalMarks(quizzes);
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching quizzes: $e');
    }
  }

  Future<void> _repairTotalMarks(List<Quiz> quizzes) async {
    bool updated = false;
    for (var quiz in quizzes) {
      try {
        // This method calculates from questions and updates DB if needed
        await _supabaseService.updateQuizTotalMarks(quiz.id);
        updated = true;
      } catch (e) {
        debugPrint('Auto-repair failed for quiz ${quiz.id}: $e');
      }
    }
    // If any changes were made, optionally re-fetch or rely on next visit
    // For a smoother experience, we'll re-fetch once if we think data was repaired
    if (updated && mounted) {
      final refreshed = await _supabaseService.getQuizzes(courseId: widget.course.id);
      if (mounted) setState(() => _quizzes = refreshed);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.course.title} - Quizzes'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await showDialog(
            context: context,
            builder: (_) => AddQuizDialog(courses: [widget.course]),
          );
          if (result == true) _fetchQuizzes();
        },
        label: const Text('Add Quiz'),
        icon: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _quizzes.isEmpty
              ? const Center(child: Text('No quizzes created for this course yet.'))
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
                            const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                          ],
                          onSelected: (value) async {
                            if (value == 'edit') {
                              final result = await showDialog(
                                context: context,
                                builder: (_) => AddQuizDialog(courses: [widget.course], quiz: quiz),
                              );
                              if (result == true) _fetchQuizzes();
                            } else if (value == 'delete') {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete Quiz'),
                                  content: const Text('Are you sure you want to delete this quiz?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              );
                              if (confirm == true) {
                                await _supabaseService.deleteQuiz(quiz.id);
                                _fetchQuizzes();
                              }
                            }
                          },
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => QuestionManagementScreen(quiz: quiz),
                            ),
                          ).then((_) => _fetchQuizzes());
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
