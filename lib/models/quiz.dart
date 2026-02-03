class Quiz {
  final int id;
  final String title;
  final String? description;
  final DateTime startTime;
  final DateTime endTime;
  final int duration;
  final DateTime deadline;
  final int passingMarks;
  final int totalMarks;
  final String accessKey;
  final int attemptsCount;
  final bool shuffleQuestions;
  final bool shuffleOptions;
  final bool fullscreenRequired;
  final bool tabSwitchDetection;
  final bool eyeTrackingEnabled;
  final int violationLimit;
  final String status;
  final int courseId;

  Quiz({
    required this.id,
    required this.title,
    this.description,
    required this.startTime,
    required this.endTime,
    required this.duration,
    required this.deadline,
    required this.passingMarks,
    required this.totalMarks,
    required this.accessKey,
    required this.attemptsCount,
    required this.shuffleQuestions,
    required this.shuffleOptions,
    required this.fullscreenRequired,
    required this.tabSwitchDetection,
    required this.eyeTrackingEnabled,
    this.violationLimit = 5,
    required this.status,
    required this.courseId,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    return Quiz(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      startTime: DateTime.parse(json['start_time']),
      endTime: DateTime.parse(json['end_time']),
      duration: json['duration'],
      deadline: DateTime.parse(json['deadline']),
      passingMarks: json['passing_marks'],
      totalMarks: json['total_marks'],
      accessKey: json['access_key'],
      attemptsCount: json['attempts_count'],
      shuffleQuestions: json['shuffle_questions'] ?? false,
      shuffleOptions: json['shuffle_options'] ?? false,
      fullscreenRequired: json['fullscreen_required'] ?? false,
      tabSwitchDetection: json['tab_switch_detection'] ?? false,
      eyeTrackingEnabled: json['eye_tracking_enabled'] ?? true,
      violationLimit: json['violation_limit'] ?? 5,
      status: json['status'] ?? 'draft',
      courseId: json['course_id'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'duration': duration,
      'deadline': deadline.toIso8601String(),
      'passing_marks': passingMarks,
      'total_marks': totalMarks,
      'access_key': accessKey,
      'attempts_count': attemptsCount,
      'shuffle_questions': shuffleQuestions,
      'shuffle_options': shuffleOptions,
      'fullscreen_required': fullscreenRequired,
      'tab_switch_detection': tabSwitchDetection,
      'eye_tracking_enabled': eyeTrackingEnabled,
      'violation_limit': violationLimit,
      'status': status,
      'course_id': courseId,
    };
  }
}
