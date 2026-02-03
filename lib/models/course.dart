class Course {
  final int id;
  final String title;
  final String courseCode;
  final String subject;
  final String semester;
  final String batch;
  final String? description;
  final String? bannerUrl;
  final bool isActive;
  final bool selfJoinEnabled;
  final String? accessKey;
  final DateTime createdAt;
  final String teacherId;

  Course({
    required this.id,
    required this.title,
    required this.courseCode,
    required this.subject,
    required this.semester,
    required this.batch,
    this.description,
    this.bannerUrl,
    required this.isActive,
    required this.selfJoinEnabled,
    this.accessKey,
    required this.createdAt,
    required this.teacherId,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'],
      title: json['title'],
      courseCode: json['course_code'],
      subject: json['subject'],
      semester: json['semester'],
      batch: json['batch'],
      description: json['description'],
      bannerUrl: json['banner_url'],
      isActive: json['is_active'],
      selfJoinEnabled: json['self_join_enabled'],
      accessKey: json['access_key'],
      createdAt: DateTime.parse(json['created_at']),
      teacherId: json['teacher_id'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'course_code': courseCode,
      'subject': subject,
      'semester': semester,
      'batch': batch,
      'description': description,
      'banner_url': bannerUrl,
      'is_active': isActive,
      'self_join_enabled': selfJoinEnabled,
      'access_key': accessKey,
      'teacher_id': teacherId,
    };
  }
}
