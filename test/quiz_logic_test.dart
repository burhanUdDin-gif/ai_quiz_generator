import 'package:ai_quiz_generator/models/question_model.dart';
import 'package:ai_quiz_generator/models/quiz_model.dart';
import 'package:ai_quiz_generator/services/ai_service.dart';
import 'package:ai_quiz_generator/services/docx_service.dart';
import 'package:ai_quiz_generator/utils/app_exceptions.dart';
import 'package:ai_quiz_generator/utils/validators.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AiService.parseQuiz', () {
    test('parses MCQs, including a markdown-fenced reply', () {
      const raw = '''
Here you go:
```json
{"title":"Networks","questions":[
 {"question":"What does TCP stand for?",
  "options":["A. Transmission Control Protocol","Tiny Cable Protocol","Text Copy Process","Time Clock Port"],
  "correct_index":0}]}
```''';
      final quiz = AiService.parseQuiz(raw, type: QuestionType.mcq, count: 5);
      expect(quiz.title, 'Networks');
      expect(quiz.questions, hasLength(1));
      expect(quiz.questions.first.options.first, 'Transmission Control Protocol');
      expect(quiz.questions.first.correctLetter, 'A');
    });

    test('drops malformed MCQs and respects the count', () {
      const raw = '{"questions":['
          '{"question":"bad","options":["a","b"],"correct_index":0},'
          '{"question":"q1","options":["a","b","c","d"],"correct_index":1},'
          '{"question":"q2","options":["a","b","c","d"],"correct_index":2}]}';
      final quiz = AiService.parseQuiz(raw, type: QuestionType.mcq, count: 1);
      expect(quiz.questions.map((q) => q.text), ['q1']);
    });

    test('parses short questions', () {
      const raw = '{"questions":[{"question":"Define LAN.","answer":"A local network."}]}';
      final quiz = AiService.parseQuiz(raw, type: QuestionType.short, count: 3);
      expect(quiz.questions.single.answer, 'A local network.');
    });

    test('invalid JSON -> InvalidAiResponseException', () {
      expect(
        () => AiService.parseQuiz('not json', type: QuestionType.short, count: 3),
        throwsA(isA<InvalidAiResponseException>()),
      );
    });

    test('no usable questions -> AiGenerationException', () {
      expect(
        () => AiService.parseQuiz('{"questions":[]}', type: QuestionType.long, count: 3),
        throwsA(isA<AiGenerationException>()),
      );
    });
  });

  test('prepareContent keeps long text within budget and samples the whole file', () {
    final text = List.generate(2000, (i) => 'Sentence number $i. ').join();
    final out = AiService.prepareContent(text, maxChars: 4000);
    expect(out.length, lessThan(4200));
    expect(out, contains('Sentence number 0.'));
    expect(out, contains('Sentence number 19')); // late part of the document
  });

  group('Validators', () {
    test('file extensions', () {
      expect(Validators.fileExtension('pdf'), isNull);
      expect(Validators.fileExtension('exe'), isNotNull);
    });
    test('question count', () {
      expect(Validators.questionCount('10'), isNull);
      expect(Validators.questionCount('0'), isNotNull);
      expect(Validators.questionCount('abc'), isNotNull);
      expect(Validators.questionCount('999'), isNotNull);
    });
  });

  test('DocxService produces a valid package with the quiz content', () {
    final quiz = Quiz(
      id: 'q',
      title: 'Test & <Quiz>',
      type: QuestionType.mcq,
      createdAt: DateTime(2026),
      questions: const [
        Question(
          id: '1',
          text: 'Capital of France?',
          options: ['Paris', 'Rome', 'Oslo', 'Bern'],
          correctIndex: 0,
        ),
      ],
    );
    final bytes = DocxService().buildQuizDocx(quiz, includeAnswers: true);
    final archive = ZipDecoder().decodeBytes(bytes);
    expect(archive.findFile('[Content_Types].xml'), isNotNull);
    final doc = String.fromCharCodes(archive.findFile('word/document.xml')!.content as List<int>);
    expect(doc, contains('Capital of France?'));
    expect(doc, contains('Test &amp; &lt;Quiz&gt;'));
    expect(doc, contains('Answer: A'));
  });
}
