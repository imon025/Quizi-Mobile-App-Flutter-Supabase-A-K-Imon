import 'package:flutter/material.dart';
import 'package:quizi_flutter/models/question.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:quizi_flutter/core/theme.dart';

class BulkUploadDialog extends StatefulWidget {
  final int quizId;
  const BulkUploadDialog({super.key, required this.quizId});

  @override
  State<BulkUploadDialog> createState() => _BulkUploadDialogState();
}

class _BulkUploadDialogState extends State<BulkUploadDialog> {
  final _textController = TextEditingController();
  bool _isLoading = false;
  String? _fileName;
  Uint8List? _fileBytes;
  String _selectedType = 'mcq';


  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'json', 'csv'],
    );

    if (result != null) {
      setState(() {
        _fileName = result.files.first.name;
        _fileBytes = result.files.first.bytes;
        if (_fileBytes != null) {
          _textController.text = utf8.decode(_fileBytes!);
        }
      });
    }
  }

  void _processUpload() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      List<Question> questions = [];

      // Try parsing as JSON first
      try {
        final decoded = json.decode(text);
        if (decoded is List) {
          questions = decoded.map((q) => Question(
            id: 0,
            quizId: widget.quizId,
            type: q['type'] ?? _selectedType,
            text: q['text'] ?? q['question'] ?? '',
            optionA: q['optionA'] ?? q['a'] ?? '',
            optionB: q['optionB'] ?? q['b'] ?? '',
            optionC: q['optionC'] ?? q['c'] ?? '',
            optionD: q['optionD'] ?? q['d'] ?? '',
            correctOption: (q['correctOption'] ?? q['answer'] ?? 'a').toString().toLowerCase(),
            pointValue: q['pointValue'] ?? q['points'] ?? 1,
          )).toList();
        }

      } catch (e) {
        final lines = text.split('\n');
        for (var line in lines) {
          if (line.trim().isEmpty) continue;
          
          List<String> parts;
          if (line.contains('|')) {
            parts = line.split('|');
          } else if (line.contains(',')) {
            parts = line.split(',');
          } else {
            continue;
          }

          if (_selectedType == 'mcq' && parts.length >= 6) {
            questions.add(Question(
              id: 0,
              quizId: widget.quizId,
              type: 'mcq',
              text: parts[0].trim(),
              optionA: parts[1].trim(),
              optionB: parts[2].trim(),
              optionC: parts[3].trim(),
              optionD: parts[4].trim(),
              correctOption: parts[5].trim().toLowerCase(),
              pointValue: parts.length > 6 ? (int.tryParse(parts[6].trim()) ?? 1) : 1,
            ));
          } else if (_selectedType == 'true_false' && parts.length >= 2) {
            questions.add(Question(
              id: 0,
              quizId: widget.quizId,
              type: 'true_false',
              text: parts[0].trim(),
              correctOption: parts[1].trim().toLowerCase(),
              pointValue: parts.length > 2 ? (int.tryParse(parts[2].trim()) ?? 1) : 1,
            ));
          } else if (_selectedType == 'description' && parts.length >= 1) {
            questions.add(Question(
              id: 0,
              quizId: widget.quizId,
              type: 'description',
              text: parts[0].trim(),
              pointValue: parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 1) : 1,
            ));
          }
        }
      }

      if (questions.isNotEmpty) {
        await SupabaseService().createQuestions(questions);
        if (mounted) Navigator.pop(context, true);
      } else {
        String formatHelp;
        if (_selectedType == 'mcq') {
          formatHelp = 'Question | A | B | C | D | correctKey | points';
        } else if (_selectedType == 'true_false') {
          formatHelp = 'Question | correct (true/false) | points';
        } else {
          formatHelp = 'Question | points';
        }
        throw 'No valid questions found. \nFormat (Text): $formatHelp\nFormat (JSON): [{"text": "...", "type": "$_selectedType", ...}]';
      }

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Bulk Upload Questions'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'mcq', label: Text('MCQ'), icon: Icon(Icons.list)),
                ButtonSegment(value: 'true_false', label: Text('T/F'), icon: Icon(Icons.check)),
                ButtonSegment(value: 'description', label: Text('Dec'), icon: Icon(Icons.description)),
              ],
              selected: {_selectedType},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _selectedType = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(_fileName ?? 'Pick .txt, .json, or .csv File'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                foregroundColor: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Or paste content below:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _textController,
              maxLines: 8,
              decoration: InputDecoration(
                hintText: _selectedType == 'mcq' 
                    ? 'Question | A | B | C | D | correctKey | points'
                    : _selectedType == 'true_false'
                        ? 'Question | true/false | points'
                        : 'Question | points',
                hintStyle: const TextStyle(fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedType == 'mcq'
                  ? 'Text Format: Question | Option A | Option B | ... | correctKey | points'
                  : _selectedType == 'true_false'
                      ? 'Text Format: Question | true/false | points'
                      : 'Text Format: Question | points',
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),

          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _isLoading ? null : _processUpload,
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.getPrimaryColor(context)),
          child: _isLoading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Upload'),
        ),
      ],
    );
  }
}
