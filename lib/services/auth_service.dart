import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Authentication Service
/// Handles Google Sign-In and Firebase Auth interactions
class AuthService extends ChangeNotifier {
  FirebaseAuth? _auth;
  GoogleSignIn? _googleSignIn;

  User? _user;
  bool _isLoading = false;

  // ✅ FIX: Callback for when user signs out (to reset purchase & ad status)
  Function()? onSignOut;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  AuthService() {
    _initializeAuth();
  }

  void _initializeAuth() {
    try {
      _auth = FirebaseAuth.instance;
      _googleSignIn = GoogleSignIn();

      // Listen to verification state
      _auth?.authStateChanges().listen((User? user) {
        _user = user;
        notifyListeners();
      });
    } catch (e) {
      debugPrint(
        '⚠️ AuthService Initialization Failed (Firebase likely not ready): $e',
      );
    }
  }

  /// Sign in with Google
  Future<User?> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();

    try {
      if (_auth == null || _googleSignIn == null) {
        throw Exception(
          'Firebase Auth is not initialized. Check google-services.json.',
        );
      }

      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn!.signIn();

      if (googleUser == null) {
        // User canceled the sign-in
        _isLoading = false;
        notifyListeners();
        return null;
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      final UserCredential userCredential = await _auth!.signInWithCredential(
        credential,
      );
      _user = userCredential.user;

      debugPrint('✅ Google Sign-In Successful: ${_user?.displayName}');
      return _user;
    } catch (e) {
      debugPrint('❌ Google Sign-In Error: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sign in anonymously (Guest)
  Future<User?> signInAnonymously() async {
    _isLoading = true;
    notifyListeners();

    try {
      if (_auth == null) {
        throw Exception('Firebase Auth is not initialized.');
      }

      final UserCredential userCredential = await _auth!.signInAnonymously();
      _user = userCredential.user;
      debugPrint('✅ Anonymous Sign-In Successful');
      return _user;
    } catch (e) {
      debugPrint('❌ Anonymous Sign-In Error: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sign out
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      if (_googleSignIn != null) await _googleSignIn!.signOut();
      if (_auth != null) await _auth!.signOut();
      _user = null;

      // ✅ FIX: Trigger callback to reset purchase & ad status
      if (onSignOut != null) {
        await onSignOut!();
        debugPrint('✅ Sign out callback completed');
      }

      debugPrint('👋 User Signed Out');
    } catch (e) {
      debugPrint('Error signing out: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
