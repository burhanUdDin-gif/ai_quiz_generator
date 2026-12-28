import 'document_model.dart';
import 'question_model.dart';

/// Everything needed to generate a quiz. Kept around so the preview screen
/// can "Generate again" with the same settings.
class QuizRequest {
  const QuizRequest({
    required this.document,
    required this.type,
    required this.count,
    this.difficulty = Difficulty.medium,
  });

  final DocumentModel document;
  final QuestionType type;
  final int count;
  final Difficulty difficulty;
}
