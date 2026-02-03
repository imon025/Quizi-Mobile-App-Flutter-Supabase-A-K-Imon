class QuizResult {
  final int id;
  final String studentId;
  final int quizId;
  final int score;
  final int totalMarks;
  final int eyeTrackingViolations;
  final List<dynamic>? timeline;
  final Map<String, dynamic>? rawAnswers;
  final Map<String, dynamic>? feedback;
  final int? courseId;
  final String? quizTitle;
  final DateTime completedAt;

  QuizResult({
    required this.id,
    required this.studentId,
    required this.quizId,
    required this.score,
    required this.totalMarks,
    required this.eyeTrackingViolations,
    this.timeline,
    this.rawAnswers,
    this.feedback,
    this.courseId,
    this.quizTitle,
    required this.completedAt,
  });

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    return QuizResult(
      id: json['id'],
      studentId: json['student_id'],
      quizId: json['quiz_id'],
      score: json['score'],
      totalMarks: json['total_marks'],
      eyeTrackingViolations: json['eye_tracking_violations'],
      timeline: json['timeline'],
      rawAnswers: json['raw_answers'],
      feedback: json['feedback'],
      courseId: json['course_id'],
      quizTitle: json['quiz_title'],
      completedAt: DateTime.parse(json['completed_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'student_id': studentId,
      'quiz_id': quizId,
      'score': score,
      'total_marks': totalMarks,
      'eye_tracking_violations': eyeTrackingViolations,
      'timeline': timeline,
      'raw_answers': rawAnswers,
      'feedback': feedback,
    };
  }
}
