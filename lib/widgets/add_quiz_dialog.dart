import 'package:flutter/material.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/models/course.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:intl/intl.dart';
import 'package:quizi_flutter/core/theme.dart';

class AddQuizDialog extends StatefulWidget {
  final List<Course> courses;
  final Quiz? quiz;
  const AddQuizDialog({super.key, required this.courses, this.quiz});

  @override
  State<AddQuizDialog> createState() => _AddQuizDialogState();
}

class _AddQuizDialogState extends State<AddQuizDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _durationController;
  late TextEditingController _passingMarksController;
  late TextEditingController _totalMarksController;
  late TextEditingController _accessKeyController;
  late TextEditingController _violationLimitController;
  
  int? _selectedCourseId;
  late DateTime _startTime;
  late DateTime _endTime;

  bool _shuffleQuestions = true;
  bool _fullscreenRequired = false;
  bool _tabSwitchDetection = false;
  bool _eyeTrackingEnabled = true;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.quiz?.title);
    _descriptionController = TextEditingController(text: widget.quiz?.description);
    _durationController = TextEditingController(text: widget.quiz?.duration.toString());
    _passingMarksController = TextEditingController(text: widget.quiz?.passingMarks.toString());
    _totalMarksController = TextEditingController(text: widget.quiz?.totalMarks.toString() ?? '0');

    _accessKeyController = TextEditingController(text: widget.quiz?.accessKey);
    _violationLimitController = TextEditingController(text: (widget.quiz?.violationLimit ?? 5).toString());
    
    _selectedCourseId = widget.quiz?.courseId ?? (widget.courses.isNotEmpty ? widget.courses.first.id : null);
    _startTime = widget.quiz?.startTime ?? DateTime.now();
    _endTime = widget.quiz?.endTime ?? DateTime.now().add(const Duration(hours: 1));

    _shuffleQuestions = widget.quiz?.shuffleQuestions ?? true;
    _fullscreenRequired = widget.quiz?.fullscreenRequired ?? false;
    _tabSwitchDetection = widget.quiz?.tabSwitchDetection ?? false;
    // Note: eyeTrackingEnabled is currently mapped to a conceptual idea in the blueprint
    // We'll use a local state for now or add to model if needed. 
    // Actually, the blueprint says eye_tracking_enabled. Let's see if the model has it.
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.quiz == null ? 'Add New Quiz' : 'Edit Quiz'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _selectedCourseId,
                items: widget.courses.map((c) => DropdownMenuItem(value: c.id, child: Text(c.title))).toList(),
                onChanged: (v) => setState(() => _selectedCourseId = v),
                decoration: InputDecoration(
                  labelText: 'Select Course',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              _buildTextField(_titleController, 'Quiz Title', validator: (v) => v!.isEmpty ? 'Required' : null),
              _buildTextField(_descriptionController, 'Description', maxLines: 2),
              _buildTextField(_durationController, 'Duration (minutes)', keyboardType: TextInputType.number, validator: (v) => v!.isEmpty ? 'Required' : null),


              _buildTextField(_passingMarksController, 'Passing Marks', keyboardType: TextInputType.number, validator: (v) => v!.isEmpty ? 'Required' : null),
              _buildTextField(_accessKeyController, 'Access Key', helper: 'Students will need this to start the quiz.'),
              _buildTextField(_violationLimitController, 'Violation Limit', keyboardType: TextInputType.number, helper: 'Max warnings before auto-submit'),
              
              const Divider(),
              const Text('Rules & Security', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildSwitch('Shuffle Questions', _shuffleQuestions, (v) => setState(() => _shuffleQuestions = v)),
              _buildSwitch('Fullscreen Required', _fullscreenRequired, (v) => setState(() => _fullscreenRequired = v)),
              _buildSwitch('Tab Switching Detection', _tabSwitchDetection, (v) => setState(() => _tabSwitchDetection = v)),
              _buildSwitch('Face & Eye Tracking', _eyeTrackingEnabled, (v) => setState(() => _eyeTrackingEnabled = v)),

              const Divider(),
              ListTile(
                title: Text('Start Time: ${DateFormat('yyyy-MM-dd HH:mm').format(_startTime)}'),
                trailing: Icon(Icons.calendar_today, color: AppTheme.primary),
                onTap: () => _pickDateTime((dt) => setState(() => _startTime = dt), _startTime),
              ),
              ListTile(
                title: Text('End Time: ${DateFormat('yyyy-MM-dd HH:mm').format(_endTime)}'),
                trailing: Icon(Icons.calendar_today, color: AppTheme.primary),
                onTap: () => _pickDateTime((dt) => setState(() => _endTime = dt), _endTime),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.getPrimaryColor(context)),
          child: _isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(widget.quiz == null ? 'Create' : 'Update'),
        ),
      ],
    );
  }

  Widget _buildSwitch(String label, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(label, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppTheme.primary,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {String? helper, String? Function(String?)? validator, int maxLines = 1, TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        validator: validator,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Future<void> _pickDateTime(Function(DateTime) onPicked, DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      if (!mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );
      if (time != null) {
        onPicked(DateTime(date.year, date.month, date.day, time.hour, time.minute));
      }
    }
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final quiz = Quiz(
          id: widget.quiz?.id ?? 0,
          title: _titleController.text,
          description: _descriptionController.text,
          startTime: _startTime,
          endTime: _endTime,
          duration: int.parse(_durationController.text),
          deadline: _endTime, // Auto-set deadline to end time as requested
          passingMarks: int.tryParse(_passingMarksController.text) ?? 0,
          totalMarks: widget.quiz?.totalMarks ?? 0,

          accessKey: _accessKeyController.text.trim(),
          violationLimit: int.tryParse(_violationLimitController.text) ?? 5,
          attemptsCount: 1, // Restricted to single attempt as requested
          shuffleQuestions: _shuffleQuestions,
          shuffleOptions: false, // Default to false or remove depending on backend
          fullscreenRequired: _fullscreenRequired,
          tabSwitchDetection: _tabSwitchDetection,
          eyeTrackingEnabled: _eyeTrackingEnabled,
          status: widget.quiz?.status ?? 'draft',
          courseId: _selectedCourseId!,
        );
        if (widget.quiz == null) {
          await SupabaseService().createQuiz(quiz);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Quiz created successfully! Enrolled students have been notified.'),
                backgroundColor: AppTheme.success,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          await SupabaseService().updateQuiz(quiz);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: const Text('Quiz updated successfully!'), backgroundColor: AppTheme.success),
            );
          }
        }
        // Give time for the snackbar to be seen if dialog closes too fast, or rely on caller? 
        // Actually, if we pop immediately, snackbar might be cut off or related to this context which is dying.
        // Better to pop, and let the caller show it, OR use the parent context. 
        // But since we are inside a Dialog, the context is the Dialog's context. 
        // ScaffoldMessenger.of(context) usually finds the root Scaffold.
        
        if (mounted) Navigator.pop(context, true);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to save quiz: ${SupabaseService.handleError(e)}'), backgroundColor: AppTheme.error),
          );
        }
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }
}
