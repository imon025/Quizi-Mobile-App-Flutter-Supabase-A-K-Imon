import 'package:flutter/material.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:intl/intl.dart';
import 'package:quizi_flutter/models/question.dart';
import 'package:quizi_flutter/core/theme.dart';

class QuizResultsScreen extends StatefulWidget {
  final int quizId;
  final String quizTitle;

  const QuizResultsScreen({super.key, required this.quizId, required this.quizTitle});

  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen> {
  final _supabaseService = SupabaseService();
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchResults();
  }

  Future<void> _fetchResults() async {
    try {
      final results = await _supabaseService.getQuizResultsWithProfiles(widget.quizId);
      if (mounted) {
        setState(() {
          _results = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.quizTitle} Results')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
              ? const Center(child: Text('No submissions yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final data = _results[index];
                    final profile = data['profiles'];
                    final int violations = data['eye_tracking_violations'] ?? 0;
                    final bool isHighRisk = violations > 0;
                    final DateTime submittedAt = DateTime.parse(data['completed_at']);

                    return Card(
                      color: isHighRisk ? AppTheme.error.withValues(alpha: 0.05) : null,
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: isHighRisk ? AppTheme.error.withValues(alpha: 0.2) : AppTheme.primary.withValues(alpha: 0.1),
                          child: Text(
                            profile['full_name'][0].toUpperCase(),
                            style: TextStyle(color: isHighRisk ? AppTheme.error : AppTheme.primary),
                          ),
                        ),
                        title: Text(profile['full_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          'Score: ${data['score']}/${data['total_marks']} • ${DateFormat('MMM d, HH:mm').format(submittedAt)}',
                        ),
                        trailing: isHighRisk
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.error,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$violations Violations',
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              )
                            : null,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Student ID: ${profile['student_id'] ?? 'N/A'}'),
                                Text('Email: ${profile['email']}'),
                                const SizedBox(height: 8),
                                const Text('Violation Timeline:', style: TextStyle(fontWeight: FontWeight.bold)),
                                ...((data['timeline'] as List? ?? []).map<Widget>((t) {
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 8.0, top: 4.0),
                                    child: Text(
                                      '• ${DateFormat('HH:mm:ss').format(DateTime.parse(t['time']))} - ${t['reason']}',
                                      style: const TextStyle(fontSize: 12, color: AppTheme.error),
                                    ),
                                  );
                                }).toList()),
                                if ((data['timeline'] as List? ?? []).isEmpty)
                                  const Text('No violations recorded.', style: TextStyle(color: AppTheme.success, fontSize: 12)),
                                const SizedBox(height: 16),
                                Center(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _openGradingModal(data),
                                    icon: const Icon(Icons.rate_review),
                                    label: const Text('Review & Grade Submission'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primary,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  void _openGradingModal(Map<String, dynamic> submission) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => GradeSubmissionDialog(
        submission: submission,
        quizId: widget.quizId,
      ),
    );
    if (result == true) {
      _fetchResults();
    }
  }
}

class GradeSubmissionDialog extends StatefulWidget {
  final Map<String, dynamic> submission;
  final int quizId;

  const GradeSubmissionDialog({super.key, required this.submission, required this.quizId});

  @override
  State<GradeSubmissionDialog> createState() => _GradeSubmissionDialogState();
}

class _GradeSubmissionDialogState extends State<GradeSubmissionDialog> {
  final _supabaseService = SupabaseService();
  final Map<int, TextEditingController> _scoreControllers = {};
  final Map<int, TextEditingController> _feedbackControllers = {};
  List<Question> _questions = [];
  bool _isLoading = true;
  late Map<String, dynamic> _rawAnswers;
  late Map<String, dynamic> _existingFeedback;

  @override
  void initState() {
    super.initState();
    _rawAnswers = Map<String, dynamic>.from(widget.submission['raw_answers'] ?? {});
    _existingFeedback = Map<String, dynamic>.from(widget.submission['feedback'] ?? {});
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    try {
      final questions = await _supabaseService.getQuestionsForQuiz(widget.quizId);
      if (mounted) {
        // Initialize controllers for ALL questions immediately
        for (var q in questions) {
          final studentAnswer = _rawAnswers[q.id.toString()] ?? 'No answer';
          
          if (!_scoreControllers.containsKey(q.id)) {
            int initialScore = 0;
            if (q.type != 'description') {
              initialScore = (studentAnswer == q.correctOption) ? q.pointValue : 0;
            }
            _scoreControllers[q.id] = TextEditingController(text: initialScore.toString());
          }

          if (!_feedbackControllers.containsKey(q.id)) {
            _feedbackControllers[q.id] = TextEditingController(text: _existingFeedback[q.id.toString()] ?? '');
          }
        }

        setState(() {
          _questions = questions;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching questions: $e');
    }
  }


  @override
  void dispose() {
    for (var controller in _scoreControllers.values) {
      controller.dispose();
    }
    for (var controller in _feedbackControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _saveGrades() async {
    int totalScore = 0;
    _scoreControllers.forEach((id, controller) {
      totalScore += int.tryParse(controller.text) ?? 0;
    });

    final feedback = <String, String>{};
    _feedbackControllers.forEach((id, controller) {
      if (controller.text.isNotEmpty) {
        feedback[id.toString()] = controller.text;
      }
    });

    try {
      await _supabaseService.updateResultScore(
        resultId: widget.submission['id'],
        newScore: totalScore,
        rawAnswers: _rawAnswers,
        feedback: feedback,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  int get _currentTotalScore {
    int total = 0;
    _scoreControllers.forEach((_, controller) {
      total += int.tryParse(controller.text) ?? 0;
    });
    return total;
  }


  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Grade Submission'),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Current Total Score: $_currentTotalScore / ${widget.submission['total_marks']}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primary),
              ),
              const SizedBox(height: 16),
              Center(
                child: SizedBox(
                  width: 300,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveGrades,
                    icon: const Icon(Icons.save),
                    label: const Text('SAVE FINAL SCORE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),


        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : DefaultTabController(
                length: 3,
                child: Column(
                  children: [
                    TabBar(
                      labelColor: AppTheme.getPrimaryColor(context),
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: AppTheme.getPrimaryColor(context),
                      tabs: const [
                        Tab(text: 'MCQs', icon: Icon(Icons.list)),
                        Tab(text: 'True/False', icon: Icon(Icons.check_circle_outline)),
                        Tab(text: 'Description', icon: Icon(Icons.description_outlined)),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildGradingTab('mcq'),
                          _buildGradingTab('true_false'),
                          _buildGradingTab('description'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),



      ),
    );
  }

  Widget _buildGradingTab(String type) {
    final filteredQuestions = _questions.where((q) => q.type == type).toList();
    if (filteredQuestions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.rate_review_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text('No questions of this type.', style: TextStyle(color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredQuestions.length,
      itemBuilder: (context, index) {
        final q = filteredQuestions[index];
        final globalIndex = _questions.indexOf(q);
        final studentAnswer = _rawAnswers[q.id.toString()] ?? 'No answer';



        String answerDisplayText = studentAnswer;
        if (q.type == 'mcq' && studentAnswer != 'No answer') {
          String? content;
          if (studentAnswer.toLowerCase() == 'a') content = q.optionA;
          else if (studentAnswer.toLowerCase() == 'b') content = q.optionB;
          else if (studentAnswer.toLowerCase() == 'c') content = q.optionC;
          else if (studentAnswer.toLowerCase() == 'd') content = q.optionD;
          
          if (content != null) {
            answerDisplayText = '${studentAnswer.toUpperCase()}. $content';
          }
        } else if (q.type == 'true_false' && studentAnswer != 'No answer') {
          answerDisplayText = studentAnswer.toUpperCase();
        }

        return Card(

          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Q${globalIndex + 1}: ${q.type.toUpperCase()}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondary)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: AppTheme.danger),
                          onPressed: () {
                            int current = int.tryParse(_scoreControllers[q.id]!.text) ?? 0;
                            if (current > 0) {
                              setState(() => _scoreControllers[q.id]!.text = (current - 1).toString());
                            }
                          },
                        ),
                        SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _scoreControllers[q.id],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            onChanged: (v) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Marks',
                              suffixText: '/${q.pointValue}',
                              isDense: true,
                            ),
                          ),

                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, color: AppTheme.success),
                          onPressed: () {
                            int current = int.tryParse(_scoreControllers[q.id]!.text) ?? 0;
                            if (current < q.pointValue) {
                              setState(() => _scoreControllers[q.id]!.text = (current + 1).toString());
                            }
                          },
                        ),
                      ],
                    ),

                  ],
                ),
                const SizedBox(height: 8),
                Text(q.text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const Divider(),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: q.type == 'description' 
                      ? Colors.grey[100]
                      : studentAnswer == q.correctOption 
                        ? AppTheme.success.withValues(alpha: 0.1) 
                        : AppTheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: q.type == 'description' 
                        ? Colors.grey[200]! 
                        : studentAnswer == q.correctOption 
                          ? AppTheme.success.withValues(alpha: 0.3) 
                          : AppTheme.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(answerDisplayText, style: const TextStyle(fontStyle: FontStyle.italic)),
                ),

                if (q.type != 'description') ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          () {
                            String correctContent = '';
                            if (q.type == 'mcq') {
                              if (q.correctOption == 'a') correctContent = q.optionA ?? '';
                              else if (q.correctOption == 'b') correctContent = q.optionB ?? '';
                              else if (q.correctOption == 'c') correctContent = q.optionC ?? '';
                              else if (q.correctOption == 'd') correctContent = q.optionD ?? '';
                            } else if (q.type == 'true_false') {
                              correctContent = q.correctOption?.toUpperCase() ?? '';
                            }
                            return 'Correct Option: ${q.correctOption?.toUpperCase()}${correctContent.isNotEmpty ? ". $correctContent" : ""}';
                          }(),
                          style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      if (studentAnswer == q.correctOption)
                        TextButton.icon(
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('CORRECT', style: TextStyle(fontSize: 12)),
                          onPressed: () => setState(() => _scoreControllers[q.id]!.text = q.pointValue.toString()),
                          style: TextButton.styleFrom(foregroundColor: AppTheme.success),
                        )
                      else
                        TextButton.icon(
                          icon: const Icon(Icons.close, size: 16),
                          label: const Text('WRONG', style: TextStyle(fontSize: 12)),
                          onPressed: () => setState(() => _scoreControllers[q.id]!.text = '0'),
                          style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                        ),
                    ],
                  ),
                ],

                const SizedBox(height: 16),
                TextField(
                  controller: _feedbackControllers[q.id],
                  decoration: const InputDecoration(
                    labelText: 'Teacher Feedback / Comments',
                    hintText: 'Great job!',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        );
      },
    );
  }


}
