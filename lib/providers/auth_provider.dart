import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:quizi_flutter/core/supabase_config.dart';
import 'package:quizi_flutter/models/user_profile.dart';
import 'package:quizi_flutter/services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  UserProfile? _profile;
  bool _isLoading = false;
  final _supabaseService = SupabaseService();

  User? get user => _user;
  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _user = SupabaseConfig.client.auth.currentUser;
    if (_user != null) {
      _fetchProfile();
    }
    SupabaseConfig.client.auth.onAuthStateChange.listen((data) {
      _user = data.session?.user;
      if (_user != null) {
        _fetchProfile();
      } else {
        _profile = null;
        notifyListeners();
      }
    });
  }

  Future<void> _fetchProfile() async {
    if (_user == null) return;
    try {
      _profile = await _supabaseService.getProfile(_user!.id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching profile: $e');
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    try {
      await SupabaseConfig.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      await _fetchProfile();
    } catch (e) {
      throw SupabaseService.handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signUp(String email, String password, Map<String, dynamic> metadata) async {
    _setLoading(true);
    try {
      final response = await SupabaseConfig.client.auth.signUp(
        email: email,
        password: password,
        data: metadata,
      );
      
      if (response.user != null) {
        final profile = UserProfile(
          id: response.user!.id,
          fullName: metadata['full_name'] ?? '',
          email: email,
          mobile: metadata['mobile'],
          userType: metadata['user_type'] ?? 0,
          studentId: metadata['student_id'],
          degree: metadata['degree'],
          department: metadata['department'],
          university: metadata['university'],
        );
        
        try {
          await _supabaseService.updateProfile(profile);
          await _fetchProfile();
        } catch (e) {
          debugPrint('Error creating profile: $e');
          // Re-throw if profile creation is critical
          throw 'User created but profile setup failed: $e';
        }
      }
    } catch (e) {
      throw SupabaseService.handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateProfile(UserProfile profile) async {
    _setLoading(true);
    try {
      await _supabaseService.updateProfile(profile);
      _profile = profile;
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateEmail(String newEmail) async {
    _setLoading(true);
    try {
      await SupabaseConfig.client.auth.updateUser(
        UserAttributes(email: newEmail),
      );
      if (_profile != null) {
        final updatedProfile = UserProfile(
          id: _profile!.id,
          fullName: _profile!.fullName,
          email: newEmail,
          mobile: _profile!.mobile,
          userType: _profile!.userType,
          studentId: _profile!.studentId,
          degree: _profile!.degree,
          department: _profile!.department,
          university: _profile!.university,
        );
        await updateProfile(updatedProfile);
      }
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> verifyOldPassword(String oldPassword) async {
    if (_user == null || _user!.email == null) return false;
    try {
      // Attempt to sign in with current email and the provided old password
      await SupabaseConfig.client.auth.signInWithPassword(
        email: _user!.email!,
        password: oldPassword,
      );
      return true;
    } catch (e) {
      debugPrint('Old password verification failed: $e');
      return false;
    }
  }

  Future<void> updatePassword(String newPassword) async {

    _setLoading(true);
    try {
      await SupabaseConfig.client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await SupabaseConfig.client.auth.signOut();
    _user = null;
    _profile = null;
    notifyListeners();
  }
}
