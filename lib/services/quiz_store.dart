import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/quiz_model.dart';
import 'firebase_service.dart';

/// App-wide list of the user's quizzes.
///
/// * Signed in + Firebase configured -> mirrors Firestore (saved history).
/// * Otherwise -> keeps quizzes in memory for the current session only.
class QuizStore extends ChangeNotifier {
  QuizStore._();
  static final QuizStore instance = QuizStore._();

  final List<Quiz> _local = [];
  List<Quiz> _remote = [];
  StreamSubscription<List<Quiz>>? _remoteSub;
  StreamSubscription? _authSub;

  bool get isCloud => FirebaseService.instance.canSave;

  List<Quiz> get quizzes {
    final list = isCloud ? _remote : _local;
    return List.unmodifiable(list);
  }

  /// Call once after Firebase initialisation.
  void start() {
    _authSub?.cancel();
    _authSub = FirebaseService.instance.authChanges().listen((_) {
      _remoteSub?.cancel();
      _remote = [];
      if (FirebaseService.instance.canSave) {
        _remoteSub = FirebaseService.instance.watchQuizzes().listen(
          (list) {
            _remote = list;
            notifyListeners();
          },
          onError: (_) {}, // history is optional; stay silent
        );
      }
      notifyListeners();
    });
  }

  /// Saves (insert or update). Local copy is always updated first so the UI
  /// stays responsive; cloud errors are thrown for the caller to show.
  Future<void> save(Quiz quiz) async {
    final i = _local.indexWhere((q) => q.id == quiz.id);
    if (i >= 0) {
      _local[i] = quiz;
    } else {
      _local.insert(0, quiz);
    }
    notifyListeners();
    if (isCloud) await FirebaseService.instance.saveQuiz(quiz);
  }

  Future<void> delete(String id) async {
    _local.removeWhere((q) => q.id == id);
    _remote = _remote.where((q) => q.id != id).toList();
    notifyListeners();
    if (isCloud) await FirebaseService.instance.deleteQuiz(id);
  }
}
