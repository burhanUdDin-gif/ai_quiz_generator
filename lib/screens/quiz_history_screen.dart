import 'package:flutter/material.dart';

import '../services/quiz_store.dart';
import '../utils/app_exceptions.dart';
import '../utils/ui_helpers.dart';
import '../widgets/empty_state.dart';
import '../widgets/quiz_list_tile.dart';
import 'auth_screen.dart';
import 'quiz_preview_screen.dart';

/// All saved quizzes. Cloud-synced when signed in, session-only otherwise.
class QuizHistoryScreen extends StatelessWidget {
  const QuizHistoryScreen({super.key});

  Future<void> _delete(BuildContext context, String id, String title) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete quiz?',
      message: '"$title" will be removed from your history.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await QuizStore.instance.delete(id);
    } on AppException catch (e) {
      if (context.mounted) showAppSnackBar(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz history')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: QuizStore.instance,
              builder: (context, _) {
                final quizzes = QuizStore.instance.quizzes;
                if (quizzes.isEmpty) {
                  return EmptyState(
                    icon: Icons.history,
                    title: 'No saved quizzes',
                    message: QuizStore.instance.isCloud
                        ? 'Quizzes you generate will be saved here.'
                        : 'Quizzes are kept only for this session. Sign in to '
                            'save them permanently.',
                    action: QuizStore.instance.isCloud
                        ? null
                        : FilledButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AuthScreen()),
                            ),
                            child: const Text('Sign in'),
                          ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: quizzes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final quiz = quizzes[i];
                    return QuizListTile(
                      quiz: quiz,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizPreviewScreen(quiz: quiz),
                        ),
                      ),
                      onDelete: () => _delete(context, quiz.id, quiz.title),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
