import 'package:flutter/material.dart';

import '../models/question_model.dart';

/// Displays one question in the preview, with edit / regenerate / delete.
class QuizQuestionCard extends StatelessWidget {
  const QuizQuestionCard({
    super.key,
    required this.number,
    required this.question,
    required this.type,
    required this.showAnswers,
    required this.onEdit,
    required this.onDelete,
    required this.onRegenerate,
    this.regenerating = false,
  });

  final int number;
  final Question question;
  final QuestionType type;
  final bool showAnswers;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRegenerate;
  final bool regenerating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Question $number',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
                if (regenerating)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else ...[
                  IconButton(
                    tooltip: 'Regenerate this question',
                    onPressed: onRegenerate,
                    icon: const Icon(Icons.autorenew),
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline, color: scheme.error),
                  ),
                ],
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                question.text.isEmpty ? '(empty question)' : question.text,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 12),
            if (type == QuestionType.mcq) _options(context) else _answerArea(context),
          ],
        ),
      ),
    );
  }

  Widget _options(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (var i = 0; i < question.options.length; i++)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 6, right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: showAnswers && i == question.correctIndex
                  ? scheme.tertiaryContainer
                  : scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: showAnswers && i == question.correctIndex
                    ? scheme.tertiary
                    : scheme.outlineVariant,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${String.fromCharCode(65 + i)}.',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(question.options[i])),
                if (showAnswers && i == question.correctIndex)
                  Icon(Icons.check_circle, size: 20, color: scheme.tertiary),
              ],
            ),
          ),
      ],
    );
  }

  Widget _answerArea(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLong = type == QuestionType.long;
    final lineCount = isLong ? 3 : 1;
    final answer = question.answer;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Answer:', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (showAnswers && answer != null && answer.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(answer),
            )
          else
            for (var i = 0; i < lineCount; i++)
              Container(
                height: 26,
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: scheme.outline)),
                ),
              ),
        ],
      ),
    );
  }
}
