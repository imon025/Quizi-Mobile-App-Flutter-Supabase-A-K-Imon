import 'package:flutter/material.dart';
import 'package:quizi_flutter/models/course.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:provider/provider.dart';
import 'package:quizi_flutter/providers/auth_provider.dart';
import 'package:quizi_flutter/core/theme.dart';

class AddCourseDialog extends StatefulWidget {
  final Course? course;
  const AddCourseDialog({super.key, this.course});

  @override
  State<AddCourseDialog> createState() => _AddCourseDialogState();
}

class _AddCourseDialogState extends State<AddCourseDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _codeController;
  late TextEditingController _subjectController;
  late TextEditingController _semesterController;
  late TextEditingController _batchController;
  late TextEditingController _descriptionController;
  late TextEditingController _accessKeyController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.course?.title);
    _codeController = TextEditingController(text: widget.course?.courseCode);
    _subjectController = TextEditingController(text: widget.course?.subject);
    _semesterController = TextEditingController(text: widget.course?.semester);
    _batchController = TextEditingController(text: widget.course?.batch);
    _descriptionController = TextEditingController(text: widget.course?.description);
    _accessKeyController = TextEditingController(text: widget.course?.accessKey);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _codeController.dispose();
    _subjectController.dispose();
    _semesterController.dispose();
    _batchController.dispose();
    _descriptionController.dispose();
    _accessKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.course == null ? 'Add New Course' : 'Edit Course'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(_titleController, 'Title', validator: (v) => v!.isEmpty ? 'Required' : null),
              _buildTextField(_codeController, 'Course Code', validator: (v) => v!.isEmpty ? 'Required' : null),
              _buildTextField(_subjectController, 'Subject', validator: (v) => v!.isEmpty ? 'Required' : null),
              _buildTextField(_semesterController, 'Semester'),
              _buildTextField(_batchController, 'Batch'),
              _buildTextField(_accessKeyController, 'Access Key (Optional)', helper: 'Students will need this to join.'),
              _buildTextField(_descriptionController, 'Description', maxLines: 3),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.getPrimaryColor(context)),
          child: _isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(widget.course == null ? 'Create' : 'Update'),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {String? helper, String? Function(String?)? validator, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final teacherId = context.read<AuthProvider>().user!.id;
        final course = Course(
          id: widget.course?.id ?? 0,
          title: _titleController.text,
          courseCode: _codeController.text,
          subject: _subjectController.text,
          semester: _semesterController.text,
          batch: _batchController.text,
          description: _descriptionController.text,
          accessKey: _accessKeyController.text.trim().isEmpty ? null : _accessKeyController.text.trim(),
          isActive: widget.course?.isActive ?? true,
          selfJoinEnabled: widget.course?.selfJoinEnabled ?? true,
          createdAt: widget.course?.createdAt ?? DateTime.now(),
          teacherId: teacherId,
        );
        if (widget.course == null) {
          await SupabaseService().createCourse(course);
        } else {
          await SupabaseService().updateCourse(course);
        }
        if (mounted) Navigator.pop(context, true);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to save course: ${SupabaseService.handleError(e)}'), backgroundColor: AppTheme.error),
          );
        }
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }
}
