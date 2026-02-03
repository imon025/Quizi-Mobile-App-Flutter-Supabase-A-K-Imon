class Question {
  final int id;
  final int quizId;
  final String type; // 'mcq', 'true_false', 'description'
  final String text;
  final String? optionA;
  final String? optionB;
  final String? optionC;
  final String? optionD;
  final String? correctOption; 
  final int pointValue;

  Question({
    required this.id,
    required this.quizId,
    required this.text,
    this.type = 'mcq',
    this.optionA,
    this.optionB,
    this.optionC,
    this.optionD,
    this.correctOption,
    required this.pointValue,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'],
      quizId: json['quiz_id'],
      text: json['text'],
      type: json['type'] ?? 'mcq',
      optionA: json['option_a'],
      optionB: json['option_b'],
      optionC: json['option_c'],
      optionD: json['option_d'],
      correctOption: json['correct_option'],
      pointValue: json['point_value'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quiz_id': quizId,
      'text': text,
      'type': type,
      'option_a': optionA,
      'option_b': optionB,
      'option_c': optionC,
      'option_d': optionD,
      'correct_option': correctOption,
      'point_value': pointValue,
    };
  }
}
