import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:echoread/models/user.dart' as app_user;
import 'package:echoread/supabase/supabase_config.dart';
import 'package:echoread/supabase/echoread_service.dart';

class AuthProvider extends ChangeNotifier {
  supabase.User? _supabaseUser;
  app_user.User? _appUser;
  bool _isLoading = false;
  String? _error;

  supabase.User? get supabaseUser => _supabaseUser;
  app_user.User? get appUser => _appUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _supabaseUser != null;

  AuthProvider() {
    _initialize();
  }

  void _initialize() {
    // Listen to auth state changes
    SupabaseConfig.auth.onAuthStateChange.listen((data) {
      final supabase.AuthChangeEvent event = data.event;
      final supabase.Session? session = data.session;

      _supabaseUser = session?.user;
      
      if (event == supabase.AuthChangeEvent.signedIn) {
        _loadUserProfile();
      } else if (event == supabase.AuthChangeEvent.signedOut) {
        _appUser = null;
      }
      
      notifyListeners();
    });

    // Check if user is already signed in
    _supabaseUser = SupabaseConfig.auth.currentUser;
    if (_supabaseUser != null) {
      _loadUserProfile();
    }
  }

  Future<void> _loadUserProfile() async {
    if (_supabaseUser == null) return;
    
    try {
      _appUser = await EchoreadService.getUserProfile(_supabaseUser!.id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user profile: $e');
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final response = await SupabaseAuth.signUp(
        email: email,
        password: password,
        userData: {
          'display_name': displayName,
        },
      );

      if (response.user != null) {
        _supabaseUser = response.user;
        // Don't load profile immediately as per instructions
        return true;
      }
      
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final response = await SupabaseAuth.signIn(
        email: email,
        password: password,
      );

      if (response.user != null) {
        _supabaseUser = response.user;
        // Don't load profile immediately as per instructions
        return true;
      }
      
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    try {
      _setLoading(true);
      _clearError();

      await SupabaseAuth.signOut();
      _supabaseUser = null;
      _appUser = null;
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _clearError();

      await SupabaseAuth.resetPassword(email);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateUserProfile(Map<String, dynamic> updates) async {
    if (_supabaseUser == null) return;

    try {
      _setLoading(true);
      _clearError();

      _appUser = await EchoreadService.updateUserProfile(_supabaseUser!.id, updates);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    // Auth stream is automatically cleaned up by Supabase
    super.dispose();
  }
}