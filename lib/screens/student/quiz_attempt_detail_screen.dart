import 'package:flutter/material.dart';
import 'package:quizi_flutter/models/result.dart';
import 'package:quizi_flutter/models/question.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/core/theme.dart';

class QuizAttemptDetailScreen extends StatefulWidget {
  final QuizResult result;
  final String quizTitle;

  const QuizAttemptDetailScreen({
    super.key,
    required this.result,
    required this.quizTitle,
  });

  @override
  State<QuizAttemptDetailScreen> createState() => _QuizAttemptDetailScreenState();
}

class _QuizAttemptDetailScreenState extends State<QuizAttemptDetailScreen> {
  final _supabaseService = SupabaseService();
  List<Question> _questions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    try {
      final questions = await _supabaseService.getQuestionsForQuiz(widget.result.quizId);
      if (mounted) {
        setState(() {
          _questions = questions;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching questions: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.quizTitle),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'MCQs', icon: Icon(Icons.list)),
              Tab(text: 'True/False', icon: Icon(Icons.check_circle_outline)),
              Tab(text: 'Description', icon: Icon(Icons.description_outlined)),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildQuestionsTab('mcq'),
                  _buildQuestionsTab('true_false'),
                  _buildQuestionsTab('description'),
                ],
              ),
      ),
    );
  }

  Widget _buildQuestionsTab(String type) {
    final filteredQuestions = _questions.where((q) => q.type == type).toList();
    
    if (filteredQuestions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(
              'No ${type == 'mcq' ? 'MCQs' : type == 'true_false' ? 'True/False' : 'Description'} questions.',
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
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
        final studentAnswer = widget.result.rawAnswers != null 
            ? widget.result.rawAnswers![q.id.toString()] 
            : null;
        final feedback = widget.result.feedback != null 
            ? widget.result.feedback![q.id.toString()] 
            : null;
        
        return _buildQuestionCard(context, globalIndex, q, studentAnswer, feedback);
      },
    );
  }


  Widget _buildQuestionCard(BuildContext context, int index, Question q, dynamic studentAnswer, String? feedback) {
    bool isCorrect = false;
    if (q.type != 'description') {
       isCorrect = q.correctOption?.toLowerCase() == studentAnswer?.toString().toLowerCase();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (q.type != 'description')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isCorrect ? AppTheme.success.withValues(alpha: 0.1) : AppTheme.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isCorrect ? 'CORRECT' : 'WRONG',
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.bold,
                        color: isCorrect ? AppTheme.success : AppTheme.danger,
                        letterSpacing: 1,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'DESCRIPTION',
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                Text('Q${index + 1}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[400], fontSize: 16)),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              q.text, 
              style: TextStyle(
                fontSize: 18, 
                fontWeight: FontWeight.bold, 
                color: Theme.of(context).brightness == Brightness.light ? Colors.black : Colors.white,
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Divider(),
            ),
            
            if (q.type == 'description') ...[
              const Text('YOUR ANSWER:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50]!,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Text(
                  studentAnswer?.toString() ?? 'No answer provided',
                  style: TextStyle(
                    fontSize: 14, 
                    height: 1.5,
                    color: Theme.of(context).brightness == Brightness.light ? Colors.black : Colors.white,
                  ),

                ),
              ),
              if (feedback != null && feedback.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text('TEACHER FEEDBACK:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.success.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(feedback, style: const TextStyle(fontSize: 14, height: 1.5, fontStyle: FontStyle.italic)),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Text('Score Awarded: ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text('${widget.result.score} / ${widget.result.totalMarks}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ] else ...[
              const Text('YOUR ANSWER:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
              const SizedBox(height: 16),
              if (q.type == 'mcq') 
                ..._buildMCQOptions(q, studentAnswer)
              else if (q.type == 'true_false')
                ..._buildTFOptions(q, studentAnswer),
            ],
          ],
        ),
      ),
    );
  }


  List<Widget> _buildMCQOptions(Question q, dynamic currentAnswer) {
    Map<String, String?> options = {
      'a': q.optionA,
      'b': q.optionB,
      'c': q.optionC,
      'd': q.optionD,
    };

    return options.entries.where((e) => e.value != null).map((e) {
      bool isSelected = currentAnswer?.toString().toLowerCase() == e.key;
      bool isCorrect = q.correctOption?.toLowerCase() == e.key;
      
      Color bgColor = Colors.white;
      Color borderColor = Colors.grey[200]!;
      Color textColor = Theme.of(context).brightness == Brightness.light ? Colors.black : Colors.white;

      
      if (isCorrect) {
        bgColor = AppTheme.success.withValues(alpha: 0.02);
        borderColor = AppTheme.success;
      } else if (isSelected && !isCorrect) {
        bgColor = AppTheme.danger.withValues(alpha: 0.02);
        borderColor = AppTheme.danger;
      }

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: borderColor, width: isSelected || isCorrect ? 2 : 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isSelected ? borderColor : Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  e.key.toUpperCase(), 
                  style: TextStyle(
                    fontSize: 14, 
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : Colors.grey[600],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(e.value!, style: TextStyle(color: textColor, fontSize: 15))),
            if (isCorrect) 
              const Icon(Icons.check_circle, color: AppTheme.success, size: 24),
            if (isSelected && !isCorrect) 
              const Icon(Icons.cancel, color: AppTheme.danger, size: 24),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildTFOptions(Question q, dynamic currentAnswer) {
    List<String> options = ['true', 'false'];
    return options.map((opt) {
      bool isSelected = currentAnswer?.toString().toLowerCase() == opt;
      bool isCorrect = q.correctOption?.toLowerCase() == opt;

      Color bgColor = Colors.white;
      Color borderColor = Colors.grey[200]!;
      Color textColor = Theme.of(context).brightness == Brightness.light ? Colors.black : Colors.white;

      
      if (isCorrect) {
        bgColor = AppTheme.success.withValues(alpha: 0.02);
        borderColor = AppTheme.success;
      } else if (isSelected && !isCorrect) {
        bgColor = AppTheme.danger.withValues(alpha: 0.02);
        borderColor = AppTheme.danger;
      }

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: borderColor, width: isSelected || isCorrect ? 2 : 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              opt == 'true' ? Icons.check_circle_outline : Icons.highlight_off,
              color: isSelected ? borderColor : Colors.grey[400],
            ),
            const SizedBox(width: 16),
            Text(
              opt.toUpperCase(), 
              style: TextStyle(
                fontWeight: FontWeight.bold, 
                color: isSelected ? borderColor : (Theme.of(context).brightness == Brightness.light ? Colors.black : Colors.white),
                fontSize: 15,

              ),
            ),
            const Spacer(),
            if (isCorrect) 
              const Icon(Icons.check_circle, color: AppTheme.success, size: 24),
            if (isSelected && !isCorrect) 
              const Icon(Icons.cancel, color: AppTheme.danger, size: 24),
          ],
        ),
      );
    }).toList();
  }

}
