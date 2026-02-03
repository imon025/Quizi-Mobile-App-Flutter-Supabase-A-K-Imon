import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/models/question.dart';
import 'package:quizi_flutter/services/proctoring_service.dart';
import 'package:quizi_flutter/services/supabase_service.dart';
import 'package:quizi_flutter/core/theme.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:quizi_flutter/providers/auth_provider.dart';
import 'package:quizi_flutter/models/result.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class QuizScreen extends StatefulWidget {
  final Quiz quiz;
  const QuizScreen({super.key, required this.quiz});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  ProctoringService? _proctoringService;
  List<Question> _questions = [];
  final Map<int, String> _answers = {};
  bool _isLoading = true;
  int _violationCount = 0;
  late Timer _timer;
  int _secondsRemaining = 0;
  final List<Map<String, dynamic>> _timeline = [];
  
  // Proctoring Grace Timer
  Timer? _graceTimer;
  bool _isGraceTimerActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _secondsRemaining = widget.quiz.duration * 60;
    _loadQuestions();
    _startTimer();
    _initProctoring();
    _secureScreen();
  }

  Future<void> _secureScreen() async {
    try {
      await ScreenProtector.protectDataLeakageOn();
    } catch (e) {
      debugPrint('Screen security not supported: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.quiz.tabSwitchDetection) {
      if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
        _handleViolation('App Switching / Tab Change Detected');
      }
    }
  }

  void _onFaceDetectionChanged() {
    if (!mounted || _proctoringService == null) return;
    
    final bool isDetected = _proctoringService!.isFaceDetectedNotifier.value;
    
    if (!isDetected) {
      if (!_isGraceTimerActive) {
        _startGraceTimer();
      }
    } else {
      _graceTimer?.cancel();
      _isGraceTimerActive = false;
    }
    setState(() {}); // Update status bar
  }

  void _startGraceTimer() {
    _isGraceTimerActive = true;
    _graceTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      if (!_proctoringService!.isFaceDetectedNotifier.value) {
        _handleViolation(_proctoringService!.currentViolationReasonNotifier.value ?? 'Detection Lost');
        // Restart timer for next violation increment if still lost
        if (_violationCount < widget.quiz.violationLimit) {
          _startGraceTimer();
        }
      } else {
        _isGraceTimerActive = false;
      }
    });
  }

  void _handleViolation(String reason) {
    setState(() {
      _violationCount++;
      _timeline.add({
        'time': DateTime.now().toIso8601String(),
        'reason': reason,
        'count': _violationCount,
      });
    });
    
    if (_violationCount >= widget.quiz.violationLimit) {
      _submitQuiz(isAutoSubmit: true, reason: 'Multiple Proctoring Violations');
    }
  }

  void _loadQuestions() async {
    List<Question> questions = await SupabaseService().getQuestions(widget.quiz.id);
    if (widget.quiz.shuffleQuestions) {
      questions.shuffle();
    }
    setState(() {
      _questions = questions;
      _isLoading = false;
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        _submitQuiz();
      }
    });
  }

  void _initProctoring() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        _proctoringService = ProctoringService(
          onViolation: (count) {},
          onWarning: (message) {},
        );
        await _proctoringService!.initialize(cameras.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        ));
        
        if (widget.quiz.eyeTrackingEnabled) {
          _proctoringService!.isFaceDetectedNotifier.addListener(_onFaceDetectionChanged);
        }
        
        if (widget.quiz.fullscreenRequired) {
          _proctoringService!.toggleFullscreen(true);
        }
      }
    } catch (e) {
      debugPrint('Proctoring init failed: $e');
    }
  }

  void _submitQuiz({bool isAutoSubmit = false, bool isQuit = false, String? reason}) async {
    _timer.cancel();
    _graceTimer?.cancel();
    _proctoringService?.isFaceDetectedNotifier.removeListener(_onFaceDetectionChanged);
    
    // Calculate Score (MCQ/TF only)
    int score = 0;
    for (var question in _questions) {
      if (question.type == 'description') continue;
      if (_answers[question.id] == question.correctOption) {
        score += question.pointValue;
      }
    }

    final studentId = context.read<AuthProvider>().user!.id;
    final result = QuizResult(
      id: 0,
      studentId: studentId,
      quizId: widget.quiz.id,
      score: score,
      totalMarks: widget.quiz.totalMarks,
      eyeTrackingViolations: _violationCount,
      timeline: _timeline,
      rawAnswers: _answers.map((k, v) => MapEntry(k.toString(), v)),
      completedAt: DateTime.now(),
    );

    try {
      await SupabaseService().submitResult(result);
    } catch (e) {
      debugPrint('Error saving result: $e');
    }

    if (!mounted) return;

    if (isQuit) {
      _proctoringService?.toggleFullscreen(false);
      // Prevent screenshot/recording on mobile
      if (!kIsWeb) {
        await ScreenProtector.protectDataLeakageOff();
        await SystemChrome.setPreferredOrientations(DeviceOrientation.values); // Restore to default
      }
      if (mounted) Navigator.of(context).pop(); 
      return; 
    }
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(isAutoSubmit ? 'Auto-Submitted' : 'Quiz Completed'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isAutoSubmit 
              ? 'The quiz was automatically submitted due to violations.' 
              : 'Your attempt has been saved successfully.'),
            if (!isAutoSubmit) ...[
              const SizedBox(height: 8),
              Text('Points: $score / ${widget.quiz.totalMarks}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
            if (reason != null) ...[
              const SizedBox(height: 10),
              Text('Reason: $reason', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ],
            if (_questions.any((q) => q.type == 'description'))
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('Note: Detailed questions will be graded manually by the teacher.', style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
              ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              _proctoringService?.toggleFullscreen(false);
              _proctoringService?.dispose();
              ScreenProtector.protectDataLeakageOff();
              Navigator.of(context).pop(); // Pop dialog
              Navigator.of(context).pop(); // Pop screen
            },
            child: const Text('Return to Dashboard'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    _proctoringService?.toggleFullscreen(false);
    if (!kIsWeb) {
      ScreenProtector.protectDataLeakageOff();
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
    _proctoringService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    bool isFaceDetected = _proctoringService?.isFaceDetectedNotifier.value ?? true;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _showExitDialog();
      },
      child: Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.light ? AppTheme.lightExamRoomBg : AppTheme.darkExamRoomBg,
      body: SafeArea(
        child: Column(
          children: [
            // Lockdown Header
            Container(
              padding: const EdgeInsets.all(16),
              color: AppTheme.getPrimaryColor(context),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.quiz.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                        Text('Time Remaining: ${_formatTime(_secondsRemaining)}', style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ),
                  _buildViolationBadge(),
                ],
              ),
            ),
              
              // Face Status Warning (if face lost)
              // Face Detection Warning Banner
              if (!isFaceDetected && widget.quiz.eyeTrackingEnabled)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  color: (Theme.of(context).brightness == Brightness.light ? AppTheme.violationCount : AppTheme.violationCountDark).withValues(alpha: 0.9),
                  child: const Center(
                    child: Text(
                      'WARNING: FACE NOT DETECTED!',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

              // Main Quiz Content - Multi-Tab UI
              Expanded(
                child: DefaultTabController(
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
                          Tab(text: 'Detailed', icon: Icon(Icons.description_outlined)),
                        ],
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            TabBarView(
                              children: [
                                _buildQuestionTab('mcq'),
                                _buildQuestionTab('true_false'),
                                _buildQuestionTab('description'),
                              ],
                            ),
                            
                            // Floating Camera Preview
                            if (widget.quiz.eyeTrackingEnabled)
                              Positioned(
                                top: 16,
                                right: 16,
                                child: Container(
                                  width: 120,
                                  height: 160,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: isFaceDetected 
                                        ? (Theme.of(context).brightness == Brightness.light ? AppTheme.cameraActive : AppTheme.cameraActiveDark) 
                                        : (Theme.of(context).brightness == Brightness.light ? AppTheme.violationCount : AppTheme.violationCountDark), 
                                      width: 3
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: _proctoringService?.getCameraPreview() ?? const Center(child: Icon(Icons.videocam_off, color: Colors.white)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Lockdown Bottom Action Bar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, -2))],
                ),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                    onPressed: _showExitDialog,
                    icon: const Icon(Icons.exit_to_app),
                    label: const Text('Quit Early'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.getDeleteColor(context), 
                      side: BorderSide(color: AppTheme.getDeleteColor(context))
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () => _submitQuiz(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.getSuccessColor(context),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text('Submit Final Answers'),
                  ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionTab(String type) {
    final filteredQuestions = _questions.where((q) => q.type == type).toList();
    if (filteredQuestions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text('No questions of this type.', style: TextStyle(color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: filteredQuestions.length,
      itemBuilder: (context, index) {
        final q = filteredQuestions[index];
        // Find global index for display
        final globalIndex = _questions.indexOf(q);
        return QuestionCard(
          index: globalIndex,
          question: q,
          selectedOption: _answers[q.id],
          onSelect: (val) => setState(() => _answers[q.id] = val),
          shuffleOptions: widget.quiz.shuffleOptions,
        );
      },
    );
  }

  Widget _buildViolationBadge() {
  final isLight = Theme.of(context).brightness == Brightness.light;
  final warnColor = isLight ? AppTheme.violationCount : AppTheme.violationCountDark;
  final safeColor = isLight ? AppTheme.cameraActive : AppTheme.cameraActiveDark;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: (_violationCount > 0 ? warnColor : safeColor).withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: (_violationCount > 0 ? warnColor : safeColor).withValues(alpha: 0.5)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.warning, size: 16, color: _violationCount > 0 ? warnColor : safeColor),
        const SizedBox(width: 4),
        Text(
          'Violations: $_violationCount / ${widget.quiz.violationLimit}',
          style: TextStyle(color: _violationCount > 0 ? warnColor : safeColor, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    ),
  );
}

  String _formatTime(int seconds) {
    int mins = seconds ~/ 60;
    int secs = seconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Early Submission?'),
        content: const Text('If you quit now, your current answers will be submitted. You will not be able to return to this quiz.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitQuiz(isQuit: true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.getDeleteColor(context), foregroundColor: Colors.white),
            child: const Text('Submit & Exit'),
          ),
        ],
      ),
    );
  }
}

class QuestionCard extends StatefulWidget {
  final int index;
  final Question question;
  final String? selectedOption;
  final Function(String) onSelect;
  final bool shuffleOptions;

  const QuestionCard({
    super.key,
    required this.index,
    required this.question,
    this.selectedOption,
    required this.onSelect,
    required this.shuffleOptions,
  });

  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard> {
  late List<MapEntry<String, String>> _options;
  final TextEditingController _textController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.question.type == 'mcq') {
      _options = [
        MapEntry('a', widget.question.optionA ?? ''),
        MapEntry('b', widget.question.optionB ?? ''),
        MapEntry('c', widget.question.optionC ?? ''),
        MapEntry('d', widget.question.optionD ?? ''),
      ];
      if (widget.shuffleOptions) {
        _options.shuffle();
      }
    } else {
      _options = [];
    }
    
    if (widget.question.type == 'description' && widget.selectedOption != null) {
      _textController.text = widget.selectedOption!;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text('Q${widget.index + 1}', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Text(widget.question.type.toUpperCase(), style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            Text(widget.question.text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            if (widget.question.type == 'mcq') 
              ..._options.map((opt) => _buildOption(opt.key, opt.value))
            else if (widget.question.type == 'true_false') ...[
              _buildOption('true', 'True'),
              _buildOption('false', 'False'),
            ] else if (widget.question.type == 'description')
              TextField(
                controller: _textController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Type your detailed answer here...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                onChanged: (val) => widget.onSelect(val),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(String key, String text) {
    bool isSelected = widget.selectedOption == key;
    return GestureDetector(
      onTap: () => widget.onSelect(key),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withValues(alpha: 0.08) : Colors.white,
          border: Border.all(color: isSelected ? AppTheme.primary : Colors.grey.shade300, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppTheme.primary : Colors.transparent,
                border: Border.all(color: isSelected ? AppTheme.primary : Colors.grey.shade400),
              ),
              child: isSelected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(text, style: TextStyle(fontSize: 16, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal))),
          ],
        ),
      ),
    );
  }
}
