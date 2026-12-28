import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../models/quiz_model.dart';
import '../utils/app_exceptions.dart';

/// Single place for all Firebase access (auth + Firestore quiz history).
///
/// If Firebase has not been configured, [isAvailable] is false and the rest of
/// the app keeps working without history.
///
/// Firestore layout:  users/{uid}/quizzes/{quizId}
class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  bool _available = false;
  bool get isAvailable => _available;

  /// True when a user is signed in and quizzes can be stored.
  bool get canSave => _available && currentUser != null;

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _available = true;
    } catch (e) {
      _available = false;
      debugPrint('Firebase not available: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Auth
  // ---------------------------------------------------------------------------

  User? get currentUser => _available ? FirebaseAuth.instance.currentUser : null;

  Stream<User?> authChanges() =>
      _available ? FirebaseAuth.instance.authStateChanges() : Stream.value(null);

  Future<String?> idToken() async {
    try {
      return await currentUser?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> signInAsGuest() =>
      _auth(() => FirebaseAuth.instance.signInAnonymously());

  Future<void> signIn(String email, String password) => _auth(() =>
      FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> register(String email, String password) => _auth(() =>
      FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.trim(), password: password));

  Future<void> signOut() async {
    if (_available) await FirebaseAuth.instance.signOut();
  }

  Future<void> _auth(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_authMessage(e.code));
    } catch (_) {
      throw const AuthFailure(
        'Something went wrong while signing in. Please check your connection and try again.',
      );
    }
  }

  String _authMessage(String code) => switch (code) {
        'invalid-email' => 'That email address is not valid.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Incorrect email or password.',
        'email-already-in-use' => 'An account with this email already exists.',
        'weak-password' => 'Please choose a stronger password.',
        'network-request-failed' =>
          'No internet connection. Please check your network.',
        'too-many-requests' =>
          'Too many attempts. Please wait a moment and try again.',
        'operation-not-allowed' =>
          'This sign-in method is not enabled in the Firebase console.',
        _ => 'Sign-in failed. Please try again.',
      };

  // ---------------------------------------------------------------------------
  // Quiz history
  // ---------------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>>? get _quizzes {
    final uid = currentUser?.uid;
    if (!_available || uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('quizzes');
  }

  /// Creates or updates a quiz.
  Future<void> saveQuiz(Quiz quiz) async {
    final col = _quizzes;
    if (col == null) return;
    try {
      await col.doc(quiz.id).set({
        ...quiz.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      throw const StorageException(
        'The quiz could not be saved to your history. Please check your connection.',
      );
    }
  }

  /// Live list of the user's quizzes, newest first.
  Stream<List<Quiz>> watchQuizzes({int limit = 50}) {
    final col = _quizzes;
    if (col == null) return Stream.value(const []);
    return col
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map((d) => Quiz.fromMap(d.data())).toList());
  }

  Future<void> deleteQuiz(String id) async {
    try {
      await _quizzes?.doc(id).delete();
    } catch (_) {
      throw const StorageException('The quiz could not be deleted. Please try again.');
    }
  }
}
