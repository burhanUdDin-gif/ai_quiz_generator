import 'question_model.dart';

/// A generated (and possibly edited) quiz.
class Quiz {
  const Quiz({
    required this.id,
    required this.title,
    required this.type,
    required this.questions,
    required this.createdAt,
    this.difficulty = Difficulty.medium,
    this.sourceName = '',
  });

  final String id;
  final String title;
  final QuestionType type;
  final Difficulty difficulty;
  final List<Question> questions;
  final DateTime createdAt;

  /// Name of the document the quiz was generated from.
  final String sourceName;

  Quiz copyWith({
    String? title,
    List<Question>? questions,
  }) =>
      Quiz(
        id: id,
        title: title ?? this.title,
        type: type,
        difficulty: difficulty,
        questions: questions ?? this.questions,
        createdAt: createdAt,
        sourceName: sourceName,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'type': type.name,
        'difficulty': difficulty.name,
        'sourceName': sourceName,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'questionCount': questions.length,
        'questions': questions.map((q) => q.toMap()).toList(),
      };

  factory Quiz.fromMap(Map<String, dynamic> map) => Quiz(
        id: (map['id'] as String?) ?? newId('quiz'),
        title: (map['title'] as String?) ?? 'Untitled quiz',
        type: QuestionType.fromName(map['type'] as String?),
        difficulty: Difficulty.fromName(map['difficulty'] as String?),
        sourceName: (map['sourceName'] as String?) ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['createdAt'] as num?)?.toInt() ?? 0,
        ),
        questions: ((map['questions'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => Question.fromMap(Map<String, dynamic>.from(m)))
            .toList(),
      );
}
