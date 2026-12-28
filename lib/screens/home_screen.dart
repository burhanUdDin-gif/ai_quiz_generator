import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import '../services/quiz_store.dart';
import '../utils/constants.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/quiz_list_tile.dart';
import 'auth_screen.dart';
import 'create_quiz_screen.dart';
import 'quiz_history_screen.dart';
import 'quiz_preview_screen.dart';

/// Dashboard: hero banner, Create Quiz button, recent quizzes.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Quiz history',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QuizHistoryScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AuthScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: QuizStore.instance,
              builder: (context, _) {
                final recent = QuizStore.instance.quizzes.take(5).toList();
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _Hero(scheme: scheme),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Recent quizzes',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        if (recent.isNotEmpty)
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const QuizHistoryScreen(),
                              ),
                            ),
                            child: const Text('View all'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (recent.isEmpty)
                      const SizedBox(
                        height: 260,
                        child: EmptyState(
                          icon: Icons.quiz_outlined,
                          title: 'No quizzes yet',
                          message:
                              'Upload a document and your first quiz will appear here.',
                        ),
                      )
                    else
                      for (final quiz in recent)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: QuizListTile(
                            quiz: quiz,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => QuizPreviewScreen(quiz: quiz),
                              ),
                            ),
                          ),
                        ),
                    if (!FirebaseService.instance.canSave && recent.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Sign in (account icon) to keep your quizzes saved '
                          'across sessions.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.scheme});
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.tertiary],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.school_outlined, size: 40, color: scheme.onPrimary),
          const SizedBox(height: 12),
          Text(
            AppConstants.appName,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppConstants.tagline,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onPrimary.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 20),
          Theme(
            data: theme.copyWith(
              filledButtonTheme: FilledButtonThemeData(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.onPrimary,
                  foregroundColor: scheme.primary,
                  minimumSize: const Size(64, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            child: CustomButton(
              label: 'Create Quiz',
              icon: Icons.add_circle_outline,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateQuizScreen()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
