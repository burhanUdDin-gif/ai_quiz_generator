import 'package:flutter/material.dart';

import '../models/quiz_model.dart';
import '../utils/formatters.dart';
import 'question_type_card.dart';

/// One row in the recent / history lists.
class QuizListTile extends StatelessWidget {
  const QuizListTile({
    super.key,
    required this.quiz,
    required this.onTap,
    this.onDelete,
  });

  final Quiz quiz;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          child: Icon(QuestionTypeCard.iconFor(quiz.type)),
        ),
        title: Text(quiz.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${quiz.type.shortLabel}  •  ${quiz.questions.length} questions  •  '
          '${Formatters.date(quiz.createdAt)}',
        ),
        trailing: onDelete == null
            ? const Icon(Icons.chevron_right)
            : IconButton(
                tooltip: 'Delete quiz',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
      ),
    );
  }
}
