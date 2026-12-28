import 'package:flutter/material.dart';

import '../models/question_model.dart';
import '../models/quiz_model.dart';
import '../models/quiz_request.dart';
import '../services/ai_service.dart';
import '../services/file_service.dart';
import '../services/quiz_store.dart';
import '../utils/app_exceptions.dart';
import '../widgets/custom_button.dart';
import 'quiz_preview_screen.dart';

/// Reads the document, calls the AI, then opens the preview.
/// Shows progress while working and a clear error + actions on failure.
class QuizGenerationScreen extends StatefulWidget {
  const QuizGenerationScreen({super.key, required this.request});
  final QuizRequest request;

  @override
  State<QuizGenerationScreen> createState() => _QuizGenerationScreenState();
}

class _QuizGenerationScreenState extends State<QuizGenerationScreen> {
  final _files = FileService();
  final _ai = AiService();

  static const _steps = [
    'Reading your document',
    'Extracting the text',
    'Writing questions with AI',
  ];

  int _step = 0;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _step = 0;
    });
    final r = widget.request;

    try {
      setState(() => _step = 1);
      final text = await _files.extractText(r.document);

      setState(() => _step = 2);
      final result = await _ai.generateQuiz(
        documentText: text,
        type: r.type,
        count: r.count,
        difficulty: r.difficulty,
      );

      final quiz = Quiz(
        id: newId('quiz'),
        title: result.title.isNotEmpty
            ? result.title
            : (r.document.isPastedText
                ? 'Quiz from pasted text'
                : 'Quiz: ${r.document.name}'),
        type: r.type,
        difficulty: r.difficulty,
        questions: result.questions,
        createdAt: DateTime.now(),
        sourceName: r.document.name,
      );

      // History is best-effort: a save failure must not lose the quiz.
      try {
        await QuizStore.instance.save(quiz);
      } catch (_) {}

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => QuizPreviewScreen(quiz: quiz, request: r),
        ),
      );
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (_) {
      if (mounted) {
        setState(() => _error = const AiGenerationException(
              'Something unexpected went wrong. Please try again.',
            ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Generating quiz')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _error == null ? _progress(context) : _errorView(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _progress(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 72,
          height: 72,
          child: CircularProgressIndicator(strokeWidth: 6),
        ),
        const SizedBox(height: 28),
        Text('Creating your quiz…',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'This can take up to a minute for long documents.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 28),
        for (var i = 0; i < _steps.length; i++)
          ListTile(
            dense: true,
            leading: Icon(
              i < _step
                  ? Icons.check_circle
                  : (i == _step
                      ? Icons.autorenew
                      : Icons.radio_button_unchecked),
              color: i <= _step ? scheme.primary : scheme.outline,
            ),
            title: Text(
              _steps[i],
              style: TextStyle(
                fontWeight: i == _step ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
      ],
    );
  }

  Widget _errorView(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final error = _error!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          error is NoInternetException ? Icons.wifi_off : Icons.error_outline,
          size: 64,
          color: scheme.error,
        ),
        const SizedBox(height: 16),
        Text('We could not create the quiz',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(error.message, textAlign: TextAlign.center),
        const SizedBox(height: 28),
        if (error.retryable)
          CustomButton(
            label: 'Try again',
            icon: Icons.refresh,
            onPressed: _run,
          ),
        if (error.retryable) const SizedBox(height: 12),
        CustomButton(
          label: error.documentProblem ? 'Choose another file' : 'Go back',
          icon: Icons.arrow_back,
          outlined: error.retryable,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
