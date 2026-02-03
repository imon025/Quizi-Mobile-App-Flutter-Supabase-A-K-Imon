import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/screens/quiz/quiz_screen.dart';
import 'package:quizi_flutter/core/theme.dart';


class QuizDetailsScreen extends StatefulWidget {
  final Quiz quiz;
  final bool isCompleted;

  const QuizDetailsScreen({super.key, required this.quiz, this.isCompleted = false});

  @override
  State<QuizDetailsScreen> createState() => _QuizDetailsScreenState();
}

class _QuizDetailsScreenState extends State<QuizDetailsScreen> {
  final _supabaseService = SupabaseService();
  late int _accurateTotalMarks;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _accurateTotalMarks = widget.quiz.totalMarks;
    _fetchAccurateMarks();
  }

  Future<void> _fetchAccurateMarks() async {
    try {
      final questions = await _supabaseService.getQuestionsForQuiz(widget.quiz.id);
      final sum = questions.fold<int>(0, (sum, q) => sum + q.pointValue);
      
      if (mounted) {
        setState(() {
          _accurateTotalMarks = sum;
          _isLoading = false;
        });
        
        // Silently update database if there's a mismatch
        if (sum != widget.quiz.totalMarks) {
          _supabaseService.updateQuizTotalMarks(widget.quiz.id);
        }
      }
    } catch (e) {
      debugPrint('Error fetching accurate marks: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isUpcoming = now.isBefore(widget.quiz.startTime);
    final isExpired = now.isAfter(widget.quiz.endTime);
    final canStart = !isUpcoming && !isExpired && !widget.isCompleted;

    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.quiz.title,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(widget.quiz.description ?? 'No description provided.', style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            
            _buildDetailRow(Icons.calendar_today, 'Start Time', DateFormat('MMM d, yyyy HH:mm').format(widget.quiz.startTime)),
            _buildDetailRow(Icons.event_busy, 'End Time', DateFormat('MMM d, yyyy HH:mm').format(widget.quiz.endTime)),
            _buildDetailRow(Icons.timer, 'Duration', '${widget.quiz.duration} minutes'),
            _buildDetailRow(Icons.grade, 'Total Marks', '$_accurateTotalMarks'),
            _buildDetailRow(Icons.check_circle_outline, 'Passing Marks', '${widget.quiz.passingMarks}'),
            
            const SizedBox(height: 32),
            const Text(
              'Instructions:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            _buildInstructionItem('Ensure you have a stable internet connection.'),
            if (widget.quiz.fullscreenRequired) _buildInstructionItem('Fullscreen mode is required.'),
            if (widget.quiz.tabSwitchDetection) _buildInstructionItem('Tab switching is monitored. Violations may lead to auto-submission.'),
            _buildInstructionItem('Do not refresh the page during the quiz.'),
            
            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: canStart ? () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => QuizScreen(quiz: widget.quiz)),
                      );
                    } : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canStart ? AppTheme.getPrimaryColor(context) : Colors.grey,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      widget.isCompleted ? 'Completed (Check Results)' : 
                      isUpcoming ? 'Upcoming' : 
                      isExpired ? 'Expired' : 'Start Quiz',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 28),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}

