class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String? mobile;
  final int userType; // 0 = Student, 1 = Teacher
  final String? studentId;
  final String? degree;
  final String? department;
  final String? university;

  UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.mobile,
    required this.userType,
    this.studentId,
    this.degree,
    this.department,
    this.university,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'],
      fullName: json['full_name'],
      email: json['email'],
      mobile: json['mobile'],
      userType: json['user_type'],
      studentId: json['student_id'],
      degree: json['degree'],
      department: json['department'],
      university: json['university'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'mobile': mobile,
      'user_type': userType,
      'student_id': studentId,
      'degree': degree,
      'department': department,
      'university': university,
    };
  }
}
