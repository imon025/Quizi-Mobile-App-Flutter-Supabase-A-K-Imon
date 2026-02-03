// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:quizi_flutter/models/question.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/widgets/add_quiz_dialog.dart';
import 'package:quizi_flutter/widgets/bulk_upload_dialog.dart';
import 'package:provider/provider.dart';
import 'package:quizi_flutter/providers/auth_provider.dart';

class QuestionManagementScreen extends StatefulWidget {
  final Quiz quiz;
  const QuestionManagementScreen({super.key, required this.quiz});

  @override
  State<QuestionManagementScreen> createState() => _QuestionManagementScreenState();
}

class _QuestionManagementScreenState extends State<QuestionManagementScreen> {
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
      final questions = await _supabaseService.getQuestions(widget.quiz.id);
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
          title: Text('Manage Questions: ${widget.quiz.title}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit Quiz Details',
              onPressed: () async {
                final teacherId = context.read<AuthProvider>().user!.id;
                final courses = await _supabaseService.getCourses(teacherId: teacherId);
                
                if (!context.mounted) return;
                await showDialog(
                  context: context,
                  builder: (_) => AddQuizDialog(courses: courses, quiz: widget.quiz),
                );
                setState(() {}); 
              },
            ),
            IconButton(
              icon: const Icon(Icons.upload_file),
              tooltip: 'Bulk Upload Questions',
              onPressed: () async {
                final result = await showDialog(
                  context: context,
                  builder: (_) => BulkUploadDialog(quizId: widget.quiz.id),
                );
                if (result == true) _fetchQuestions();
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'MCQs', icon: Icon(Icons.list)),
              Tab(text: 'True/False', icon: Icon(Icons.check_circle_outline)),
              Tab(text: 'Detailed', icon: Icon(Icons.description_outlined)),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _addQuestion(),
          label: const Text('Add Question'),
          icon: const Icon(Icons.add),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildQuestionList('mcq'),
                  _buildQuestionList('true_false'),
                  _buildQuestionList('description'),
                ],
              ),
      ),
    );
  }

  Widget _buildQuestionList(String type) {
    final filteredQuestions = _questions.where((q) => q.type == type).toList();
    if (filteredQuestions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text('No $type questions added yet.'),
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
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            leading: CircleAvatar(child: Text('${globalIndex + 1}')),
            title: Text(q.text, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              q.type == 'description' 
                ? '${q.pointValue} pts' 
                : 'Correct: ${q.correctOption?.toUpperCase() ?? ""} • ${q.pointValue} pts'
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(icon: const Icon(Icons.edit), onPressed: () => _editQuestion(q)),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteQuestion(q.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _addQuestion() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => QuestionEditorDialog(quizId: widget.quiz.id),
    );
    if (result == true) _fetchQuestions();
  }

  void _editQuestion(Question question) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => QuestionEditorDialog(quizId: widget.quiz.id, question: question),
    );
    if (result == true) _fetchQuestions();
  }

  void _deleteQuestion(int id) async {
     final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Question'),
        content: const Text('Are you sure you want to delete this question?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await _supabaseService.deleteQuestion(id);
      _fetchQuestions();
    }
  }
}

class QuestionEditorDialog extends StatefulWidget {
  final int quizId;
  final Question? question;
  const QuestionEditorDialog({super.key, required this.quizId, this.question});

  @override
  State<QuestionEditorDialog> createState() => _QuestionEditorDialogState();
}

class _QuestionEditorDialogState extends State<QuestionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _textController;
  late TextEditingController _optAController;
  late TextEditingController _optBController;
  late TextEditingController _optCController;
  late TextEditingController _optDController;
  late TextEditingController _pointsController;
  String _correctOption = 'a';
  String _type = 'mcq';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.question?.text);
    _optAController = TextEditingController(text: widget.question?.optionA);
    _optBController = TextEditingController(text: widget.question?.optionB);
    _optCController = TextEditingController(text: widget.question?.optionC);
    _optDController = TextEditingController(text: widget.question?.optionD);
    _pointsController = TextEditingController(text: widget.question?.pointValue.toString() ?? '1');
    _correctOption = widget.question?.correctOption ?? 'a';
    _type = widget.question?.type ?? 'mcq';

    _textController.addListener(_update);
    _optAController.addListener(_update);
    _optBController.addListener(_update);
    _optCController.addListener(_update);
    _optDController.addListener(_update);
  }

  void _update() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.question == null ? 'Add Question' : 'Edit Question'),
        ),

        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _buildEditor()),
                  const SizedBox(width: 32),
                  Expanded(flex: 2, child: _buildPreview()),
                ],
              ),
              const SizedBox(height: 48),
              Center(
                child: SizedBox(
                  width: 300,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _submit,
                    icon: _isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save),
                    label: const Text('SAVE QUESTION'),
                  ),
                ),
              ),
            ],
          ),

        ),
      ),
    );
  }

  Widget _buildEditor() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Question Type', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                items: const [
                  DropdownMenuItem(value: 'mcq', child: Text('Multiple Choice')),
                  DropdownMenuItem(value: 'true_false', child: Text('True / False')),
                  DropdownMenuItem(value: 'description', child: Text('Detailed / Description')),
                ],
                onChanged: (v) => setState(() {
                  _type = v!;
                  if (_type == 'true_false') _correctOption = 'true';
                }),
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Text('Question Text', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextFormField(
            controller: _textController,
            maxLines: 4,
            decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Enter question...'),
            validator: (v) => v!.isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 24),
          
          if (_type == 'mcq') ...[
            _buildOptionField(_optAController, 'Option A', 'a'),
            _buildOptionField(_optBController, 'Option B', 'b'),
            _buildOptionField(_optCController, 'Option C', 'c'),
            _buildOptionField(_optDController, 'Option D', 'd'),
          ] else if (_type == 'true_false') ...[
            _buildTFSelector(),
          ],
          
          const SizedBox(height: 24),
          const Text('Points', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SizedBox(
            width: 150,
            child: TextFormField(
              controller: _pointsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(border: OutlineInputBorder(), suffixText: 'pts'),
              validator: (v) => v!.isEmpty ? 'Required' : null,
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildTFSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Correct Answer', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            ChoiceChip(
              label: const Text('TRUE'),
              selected: _correctOption == 'true',
              onSelected: (selected) { if (selected) setState(() => _correctOption = 'true'); },
            ),
            const SizedBox(width: 12),
            ChoiceChip(
              label: const Text('FALSE'),
              selected: _correctOption == 'false',
              onSelected: (selected) { if (selected) setState(() => _correctOption = 'false'); },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOptionField(TextEditingController controller, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Radio<String>(
            value: value,
            groupValue: _correctOption,
            onChanged: (v) => setState(() => _correctOption = v!),
          ),
          Expanded(
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
              validator: (v) => (_type == 'mcq' && v!.isEmpty) ? 'Required' : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Student Preview', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 16),
        Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _textController.text.isEmpty ? 'Question will appear here...' : _textController.text,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                if (_type == 'mcq') ...[
                  _buildPreviewOption(_optAController.text, 'A'),
                  _buildPreviewOption(_optBController.text, 'B'),
                  _buildPreviewOption(_optCController.text, 'C'),
                  _buildPreviewOption(_optDController.text, 'D'),
                ] else if (_type == 'true_false') ...[
                  _buildPreviewOption('True', 'T'),
                  _buildPreviewOption('False', 'F'),
                ] else ...[
                  Container(
                    height: 100,
                    width: double.infinity,
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.all(12),
                    child: const Text('Description answer box...', style: TextStyle(color: Colors.grey)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewOption(String text, String label) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 12, child: Text(label, style: const TextStyle(fontSize: 10))),
          const SizedBox(width: 12),
          Expanded(child: Text(text.isEmpty ? 'Option $label' : text)),
        ],
      ),
    );
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final question = Question(
        id: widget.question?.id ?? 0,
        quizId: widget.quizId,
        type: _type,
        text: _textController.text.trim(),
        optionA: _type == 'mcq' ? _optAController.text.trim() : null,
        optionB: _type == 'mcq' ? _optBController.text.trim() : null,
        optionC: _type == 'mcq' ? _optCController.text.trim() : null,
        optionD: _type == 'mcq' ? _optDController.text.trim() : null,
        correctOption: _type == 'description' ? null : _correctOption,
        pointValue: int.tryParse(_pointsController.text) ?? 1,
      );

      if (widget.question == null) {
        await SupabaseService().createQuestions([question]);
      } else {
        await SupabaseService().updateQuestion(question);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _isLoading = false);
    }
  }
}


