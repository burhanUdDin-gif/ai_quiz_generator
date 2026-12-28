import 'dart:math';

/// The three kinds of question the app can generate.
enum QuestionType {
  mcq('Multiple Choice Questions', 'MCQs', '4 options with one correct answer'),
  short('Short Questions', 'Short', 'Answered in a sentence or two'),
  long('Long Questions', 'Long', 'Detailed, descriptive answers');

  const QuestionType(this.label, this.shortLabel, this.description);
  final String label;
  final String shortLabel;
  final String description;

  static QuestionType fromName(String? name) => QuestionType.values.firstWhere(
        (t) => t.name == name,
        orElse: () => QuestionType.mcq,
      );
}

enum Difficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const Difficulty(this.label);
  final String label;

  static Difficulty fromName(String? name) => Difficulty.values.firstWhere(
        (d) => d.name == name,
        orElse: () => Difficulty.medium,
      );
}

final _random = Random();

/// Generates a locally-unique id (also safe to use as a Firestore doc id).
String newId([String prefix = 'id']) =>
    '$prefix${DateTime.now().microsecondsSinceEpoch}${_random.nextInt(9999)}';

/// One quiz question.
///
/// * MCQ: [options] has 4 entries and [correctIndex] points at the right one.
/// * Short / Long: [options] is empty and [answer] holds the model answer.
class Question {
  const Question({
    required this.id,
    required this.text,
    this.options = const [],
    this.correctIndex,
    this.answer,
  });

  factory Question.blank(QuestionType type) => Question(
        id: newId('qs'),
        text: '',
        options: type == QuestionType.mcq ? List.filled(4, '') : const [],
      );

  final String id;
  final String text;
  final List<String> options;
  final int? correctIndex;
  final String? answer;

  bool get isMcq => options.isNotEmpty;

  /// "A", "B", "C" or "D" for MCQs with a valid correct index.
  String? get correctLetter {
    final i = correctIndex;
    if (i == null || i < 0 || i >= options.length) return null;
    return String.fromCharCode(65 + i);
  }

  Question copyWith({
    String? text,
    List<String>? options,
    int? correctIndex,
    String? answer,
  }) =>
      Question(
        id: id,
        text: text ?? this.text,
        options: options ?? this.options,
        correctIndex: correctIndex ?? this.correctIndex,
        answer: answer ?? this.answer,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'text': text,
        'options': options,
        'correctIndex': correctIndex,
        'answer': answer,
      };

  factory Question.fromMap(Map<String, dynamic> map) => Question(
        id: (map['id'] as String?) ?? newId('qs'),
        text: (map['text'] as String?) ?? '',
        options: ((map['options'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        correctIndex: (map['correctIndex'] as num?)?.toInt(),
        answer: map['answer'] as String?,
      );
}
