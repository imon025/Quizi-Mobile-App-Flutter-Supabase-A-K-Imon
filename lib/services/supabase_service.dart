import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:quizi_flutter/core/supabase_config.dart';
import 'package:quizi_flutter/models/course.dart';
import 'package:quizi_flutter/models/quiz.dart';
import 'package:quizi_flutter/models/question.dart';
import 'package:quizi_flutter/models/result.dart';
import 'package:quizi_flutter/models/user_profile.dart';
import 'package:intl/intl.dart';
import 'package:quizi_flutter/models/notification.dart';

class SupabaseService {
  final _client = SupabaseConfig.client;
  
  static String handleError(dynamic e) {
    debugPrint('Supabase Error Trace: $e');
    if (e is AuthException) {
      if (e.message.contains('Invalid login credentials')) {
        return 'Wrong email or password. Please try again.';
      }
      if (e.message.contains('Email not confirmed')) {
        return 'Please confirm your email before logging in.';
      }
      if (e.message.contains('already registered')) {
        return 'This email is already registered. Try logging in.';
      }
      return e.message;
    }
    if (e is PostgrestException) {
      if (e.code == '23505') return 'This record already exists.';
      if (e.code == '23503') return 'Reference error: required item not found.';
      return e.message;
    }
    
    final str = e.toString();
    if (str.contains('network_error')) return 'Network error. Please check your connection.';
    return str.replaceAll('Exception: ', '').split('\n').first;
  }

  // Profiles
  Future<UserProfile?> getProfile(String id) async {
    final response = await _client.from('profiles').select().eq('id', id).maybeSingle();
    if (response == null) return null;
    return UserProfile.fromJson(response);
  }

  Future<void> updateProfile(UserProfile profile) async {
    await _client.from('profiles').upsert(profile.toJson());
  }

  // Courses
  Future<List<Course>> getCourses({String? teacherId}) async {
    var query = _client.from('courses').select();
    if (teacherId != null) {
      query = query.eq('teacher_id', teacherId);
    }
    final response = await query.order('created_at');
    return (response as List).map((json) => Course.fromJson(json)).toList();
  }

  Future<void> deleteCourse(int courseId) async {
    await _client.from('courses').delete().eq('id', courseId);
  }

  Future<void> createCourse(Course course) async {
    await _client.from('courses').insert(course.toJson());
  }

  Future<void> updateCourse(Course course) async {
    await _client.from('courses').update(course.toJson()).eq('id', course.id);
  }

  Future<void> enrollCourse(String studentId, int courseId, String? accessKey) async {
    // Verify access key if the course has one
    if (accessKey != null && accessKey.isNotEmpty) {
      final course = await _client.from('courses').select('access_key').eq('id', courseId).maybeSingle();
      if (course != null && course['access_key'] != null && course['access_key'] != accessKey) {
        throw 'Invalid Access Key';
      }
    }
    await _client.from('enrollments').insert({
      'student_id': studentId,
      'course_id': courseId,
    });
  }

  Future<List<Course>> getEnrolledCourses(String studentId) async {
    final response = await _client.from('enrollments').select('courses(*)').eq('student_id', studentId);
    return (response as List).map((json) => Course.fromJson(json['courses'])).toList();
  }

  Future<Set<int>> getEnrolledCourseIds(String studentId) async {
    final response = await _client.from('enrollments').select('course_id').eq('student_id', studentId);
    return (response as List).map((json) => json['course_id'] as int).toSet();
  }

  // Quizzes
  Future<List<Quiz>> getQuizzes({int? courseId}) async {
    var query = _client.from('quizzes').select();
    if (courseId != null) {
      query = query.eq('course_id', courseId);
    }
    final response = await query;
    return (response as List).map((json) => Quiz.fromJson(json)).toList();
  }

  Future<List<Quiz>> getQuizzesByCourseIds(List<int> courseIds) async {
    if (courseIds.isEmpty) return [];
    final response = await _client.from('quizzes').select().filter('course_id', 'in', courseIds);
    return (response as List).map((json) => Quiz.fromJson(json)).toList();
  }



  Future<void> createQuiz(Quiz quiz) async {
    await _client.from('quizzes').insert(quiz.toJson()).select().single();
    // final newQuiz = Quiz.fromJson(response); // Unused

    // Notify enrolled students
    // We must query 'enrollments' to find which students are in this course.
    // Ensure the course_id matches.
    try {
      final enrollments = await _client.from('enrollments').select('student_id').eq('course_id', quiz.courseId);
      
      if ((enrollments as List).isNotEmpty) {
        final notifications = enrollments.map((e) => {
          'user_id': e['student_id'],
          'type': 'new_quiz',
          'title': 'New Quiz Available',
          'message': 'A new quiz "${quiz.title}" has been added to your course.',
          'is_read': false,
          'created_at': DateTime.now().toIso8601String(),
        }).toList();
        
        await _client.from('notifications').insert(notifications);
      }
    } catch (e) {
      debugPrint('Error sending notifications: $e'); // Make sure to catch so quiz creation doesn't fail
    }
  }

  Future<void> updateQuiz(Quiz quiz) async {
    final data = quiz.toJson();
    data.remove('total_marks'); // Do not overwrite calculated marks
    await _client.from('quizzes').update(data).eq('id', quiz.id);
  }


  Future<void> deleteQuiz(int quizId) async {
    await _client.from('quizzes').delete().eq('id', quizId);
  }

  // Questions
  Future<List<Question>> getQuestions(int quizId) async {
    final response = await _client.from('questions').select().eq('quiz_id', quizId);
    return (response as List).map((json) => Question.fromJson(json)).toList();
  }


  Future<void> createQuestions(List<Question> questions) async {
    await _client.from('questions').insert(questions.map((q) => q.toJson()).toList());
    if (questions.isNotEmpty) {
      await updateQuizTotalMarks(questions.first.quizId);
    }
  }

  Future<void> updateQuestion(Question question) async {
    await _client.from('questions').update(question.toJson()).eq('id', question.id);
    await updateQuizTotalMarks(question.quizId);
  }

  Future<void> deleteQuestion(int questionId) async {
    // Need quizId before deletion or from the deleted record
    final response = await _client.from('questions').select('quiz_id').eq('id', questionId).maybeSingle();
    final quizId = response != null ? response['quiz_id'] as int : null;
    
    await _client.from('questions').delete().eq('id', questionId);
    
    if (quizId != null) {
      await updateQuizTotalMarks(quizId);
    }
  }

  Future<void> updateQuizTotalMarks(int quizId) async {
    try {
      final questions = await getQuestions(quizId);
      final totalMarks = questions.fold<int>(0, (sum, q) => sum + q.pointValue);
      await _client.from('quizzes').update({'total_marks': totalMarks}).eq('id', quizId);
      debugPrint('Updated Quiz $quizId Total Marks to: $totalMarks');
    } catch (e) {
      debugPrint('Error updating total marks: $e');
    }
  }


  // Results
  Future<List<QuizResult>> getResults(int quizId) async {
    final response = await _client.from('results').select().eq('quiz_id', quizId);
    return (response as List).map((json) => QuizResult.fromJson(json)).toList();
  }

  Future<List<Map<String, dynamic>>> getQuizResultsWithProfiles(int quizId) async {
    final response = await _client
        .from('results')
        .select('*, profiles(full_name, email, student_id)')
        .eq('quiz_id', quizId)
        .order('score', ascending: false);
    return List<Map<String, dynamic>>.from(response as List);
  }

  Future<void> submitResult(QuizResult result) async {
    await _client.from('results').insert(result.toJson());
  }

  Future<List<QuizResult>> getMyResults(String studentId) async {
    final response = await _client
        .from('results')
        .select('*, quizzes(course_id, title)')
        .eq('student_id', studentId)
        .order('completed_at', ascending: false);
    return (response as List).map((json) {
      final quizData = json['quizzes'] as Map<String, dynamic>;
      json['course_id'] = quizData['course_id'];
      json['quiz_title'] = quizData['title'];
      return QuizResult.fromJson(json);
    }).toList();
  }

  Future<Set<int>> getAttemptedQuizIds(String studentId) async {
    final response = await _client.from('results').select('quiz_id').eq('student_id', studentId);
    return (response as List).map((json) => json['quiz_id'] as int).toSet();
  }

  // Notifications
  Future<List<NotificationModel>> getNotifications(String userId) async {
    final response = await _client.from('notifications')
      .select()
      .eq('user_id', userId)
      .order('created_at', ascending: false)
      .limit(20); // Limit to last 20 updates
      
    return (response as List).map((json) => NotificationModel.fromJson(json)).toList();
  }

  Future<void> markNotificationAsRead(int notificationId) async {
    await _client.from('notifications').update({'is_read': true}).eq('id', notificationId);
  }

  // Analytics
  Future<Map<String, dynamic>> getTeacherStats(String teacherId) async {
    // This is a simplified version. In a real app, you might use a database function (RPC).
    final courses = await getCourses(teacherId: teacherId);
    final courseIds = courses.map((c) => c.id).toList();
    
    final quizzes = await _client.from('quizzes').select('id').filter('course_id', 'in', courseIds);
    final quizIds = (quizzes as List).map((q) => q['id'] as int).toList();
    
    final results = await _client.from('results').select('score, total_marks, eye_tracking_violations').filter('quiz_id', 'in', quizIds);
    final resultsList = results as List;
    
    int totalScore = 0;
    int totalMarks = 0;
    int totalViolations = 0;
    
    for (var res in resultsList) {
      totalScore += (res['score'] as int);
      totalMarks += (res['total_marks'] as int);
      totalViolations += (res['eye_tracking_violations'] as int);
    }
    
    final avgScore = totalMarks > 0 ? (totalScore / totalMarks * 100).round() : 0;

    // Calculate total unique students enrolled in teacher's courses
    final enrolledStudents = await _client
        .from('enrollments')
        .select('student_id, course_id, enrolled_at')
        .filter('course_id', 'in', courseIds);
    
    final uniqueStudentIds = (enrolledStudents as List).map((e) => e['student_id']).toSet();
    
    // Engagement Data (Students per course)
    final Map<String, int> engagement = {};
    for (var course in courses) {
      final count = (enrolledStudents as List).where((e) => e['course_id'] == course.id).length;
      engagement[course.title] = count;
    }

    // Enrollment Trends (last 6 months)
    final Map<String, int> trends = {};
    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final targetDate = DateTime(now.year, now.month - i, 1);
      final monthStr = DateFormat('MMM').format(targetDate);
      
      final count = (enrolledStudents as List).where((e) {
        final enrolledAt = DateTime.parse(e['enrolled_at']);
        return enrolledAt.month == targetDate.month && enrolledAt.year == targetDate.year;
      }).length;
      
      trends[monthStr] = count;
    }

    // Grade Distribution Data
    final Map<String, int> grades = {'90-100': 0, '80-89': 0, '70-79': 0, '60-69': 0, '<60': 0};
    for (var res in resultsList) {
      final percentage = (res['total_marks'] as int) > 0 ? (res['score'] as int) / (res['total_marks'] as int) * 100 : 0;
      if (percentage >= 90) {
        grades['90-100'] = (grades['90-100'] ?? 0) + 1;
      } else if (percentage >= 80) {
        grades['80-89'] = (grades['80-89'] ?? 0) + 1;
      } else if (percentage >= 70) {
        grades['70-79'] = (grades['70-79'] ?? 0) + 1;
      } else if (percentage >= 60) {
        grades['60-69'] = (grades['60-69'] ?? 0) + 1;
      } else {
        grades['<60'] = (grades['<60'] ?? 0) + 1;
      }
    }

    // Performance Data (Avg Score per Quiz)
    final Map<String, double> quizPerformance = {};
    for (var quiz in quizzes) {
      final quizResults = resultsList.where((r) => r['quiz_id'] == quiz['id']).toList();
      if (quizResults.isNotEmpty) {
        final avg = quizResults.map((r) => (r['score'] as int) / (r['total_marks'] as int) * 100).reduce((a, b) => a + b) / quizResults.length;
        quizPerformance[quiz['title']] = avg;
      }
    }

    return {
      'total_quizzes': quizIds.length,
      'avg_score': avgScore,
      'total_violations': totalViolations,
      'total_students': uniqueStudentIds.length,
      'engagement': engagement,
      'trends': trends,
      'quiz_performance': quizPerformance,
      'grades': grades,
    };
  }

  Future<List<Map<String, dynamic>>> getQuizResultsForTeacher(int quizId) async {
    final response = await _client
        .from('results')
        .select('*, profile:profiles(*)')
        .eq('quiz_id', quizId)
        .order('completed_at');
    
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getRecentViolations(String teacherId) async {
    final courses = await getCourses(teacherId: teacherId);
    final courseIds = courses.map((c) => c.id).toList();
    
    if (courseIds.isEmpty) return [];

    final quizzes = await _client.from('quizzes').select('id, title').filter('course_id', 'in', courseIds);
    final quizIds = (quizzes as List).map((q) => q['id'] as int).toList();
    
    if (quizIds.isEmpty) return [];

    final results = await _client
        .from('results')
        .select('*, profiles(full_name, email)')
        .filter('quiz_id', 'in', quizIds)
        .gt('eye_tracking_violations', 0)
        .order('completed_at', ascending: false)
        .limit(20);

    return List<Map<String, dynamic>>.from(results as List).map((r) {
      final quizId = r['quiz_id'];
      final quizTitle = (quizzes).firstWhere((q) => q['id'] == quizId)['title'];
      return {
        'student_name': r['profiles']['full_name'],
        'student_email': r['profiles']['email'],
        'quiz_title': quizTitle,
        'violation_count': r['eye_tracking_violations'],
        'date': r['completed_at'],
      };
    }).toList();
  }

  Future<Map<String, dynamic>> getStudentStats(String studentId) async {
    final results = await getMyResults(studentId);
    
    if (results.isEmpty) return {'progress': 0, 'avg_score': 0, 'active_courses': 0};
    
    int totalScore = 0;
    int totalMarks = 0;
    for (var res in results) {
      totalScore += res.score;
      totalMarks += res.totalMarks;
    }
    
    final avgScore = totalMarks > 0 ? (totalScore / totalMarks * 100).round() : 0;
    final enrollments = await _client.from('enrollments').select('id').eq('student_id', studentId);
    
    // Productivity Data (last 7 days)
    final Map<String, int> productivity = {};
    for (int i = 6; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final dateStr = '${date.day}/${date.month}';
      final count = results.where((r) => 
        r.completedAt.day == date.day && 
        r.completedAt.month == date.month && 
        r.completedAt.year == date.year
      ).length;
      productivity[dateStr] = count;
    }

    return {
      'avg_score': avgScore,
      'active_courses': (enrollments as List).length,
      'total_quizzes': results.length,
      'productivity': productivity,
    };
  }

  // Teacher Student Management
  Future<List<Map<String, dynamic>>> getEnrolledStudents(String teacherId) async {
    // 1. Get Teacher's Courses
    final courses = await getCourses(teacherId: teacherId);
    if (courses.isEmpty) return [];
    
    final courseIds = courses.map((c) => c.id).toList();
    
    // 2. Get Enrollments for these courses
    final enrollments = await _client
        .from('enrollments')
        .select('student_id, course_id, courses(title), profiles(*)')
        .filter('course_id', 'in', courseIds);
        
    final List<Map<String, dynamic>> studentsData = [];
    final Set<String> processedStudentIds = {};
    
    for (var enrollment in (enrollments as List)) {
      final studentId = enrollment['student_id'];
      final profile = enrollment['profiles'];
      
      if (profile == null) continue;
      
      if (!processedStudentIds.contains(studentId)) {
        processedStudentIds.add(studentId);
        studentsData.add({
          'profile': UserProfile.fromJson(profile),
          'enrolled_courses': [enrollment['courses']['title']],
          'enrolled_course_ids': [enrollment['course_id']],
        });
      } else {
        final existing = studentsData.firstWhere((element) => (element['profile'] as UserProfile).id == studentId);
        (existing['enrolled_courses'] as List).add(enrollment['courses']['title']);
        (existing['enrolled_course_ids'] as List).add(enrollment['course_id']);
      }
    }
    
    return studentsData;
  }

  Future<List<Map<String, dynamic>>> getEnrolledCoursesWithTeacher(String studentId) async {
    final response = await _client
        .from('enrollments')
        .select('courses(*, profiles:teacher_id(full_name))')
        .eq('student_id', studentId);
    
    return List<Map<String, dynamic>>.from(response as List).map((e) {
      final courseData = e['courses'];
      final teacherProfile = courseData['profiles']; // joined data
      // Construct a map enhancing course data with teacher name
      final Map<String, dynamic> data = Map.from(courseData);
      data['teacher_name'] = teacherProfile != null ? teacherProfile['full_name'] : 'Unknown';
      return data;
    }).toList();
  }
  Future<void> updateResultScore({
    required int resultId,
    required int newScore,
    Map<String, dynamic>? rawAnswers,
    Map<String, dynamic>? feedback,
  }) async {
    final Map<String, dynamic> data = {'score': newScore};
    if (rawAnswers != null) {
      data['raw_answers'] = rawAnswers;
    }
    if (feedback != null) {
      data['feedback'] = feedback;
    }
    await _client.from('results').update(data).eq('id', resultId);
  }

  Future<List<Question>> getQuestionsForQuiz(int quizId) async {
    final response = await _client.from('questions').select().eq('quiz_id', quizId);
    return (response as List).map((json) => Question.fromJson(json)).toList();
  }
}
