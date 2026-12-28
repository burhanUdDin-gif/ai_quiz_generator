import 'package:flutter/material.dart';

import '../models/question_model.dart';
import '../models/quiz_model.dart';
import '../models/quiz_request.dart';
import '../services/ai_service.dart';
import '../services/docx_service.dart';
import '../services/file_service.dart';
import '../services/pdf_service.dart';
import '../services/quiz_store.dart';
import '../utils/app_exceptions.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/ui_helpers.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/quiz_question_card.dart';
import 'quiz_generation_screen.dart';

/// Review, edit and download a quiz.
///
/// [request] is present right after generation. When a saved quiz is opened
/// from history it is null, so features that need the source text
/// (regenerate / generate again) are hidden.
class QuizPreviewScreen extends StatefulWidget {
  const QuizPreviewScreen({super.key, required this.quiz, this.request});

  final Quiz quiz;
  final QuizRequest? request;

  @override
  State<QuizPreviewScreen> createState() => _QuizPreviewScreenState();
}

class _QuizPreviewScreenState extends State<QuizPreviewScreen> {
  late Quiz _quiz = widget.quiz;
  final _regenerating = <String>{};
  bool _showAnswers = false;

  bool get _canRegenerate => widget.request != null;

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  Future<void> _persist() async {
    try {
      await QuizStore.instance.save(_quiz);
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
  }

  void _update(Quiz quiz) {
    setState(() => _quiz = quiz);
    _persist();
  }

  // ---------------------------------------------------------------------------
  // Question actions
  // ---------------------------------------------------------------------------

  Future<void> _edit(int index) async {
    final edited = await showModalBottomSheet<Question>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _QuestionEditor(question: _quiz.questions[index], type: _quiz.type),
    );
    if (edited == null) return;
    final list = [..._quiz.questions]..[index] = edited;
    _update(_quiz.copyWith(questions: list));
  }

  Future<void> _delete(int index) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete question?',
      message: 'Question ${index + 1} will be removed from this quiz.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    final list = [..._quiz.questions]..removeAt(index);
    _update(_quiz.copyWith(questions: list));
  }

  Future<void> _addQuestion() async {
    final created = await showModalBottomSheet<Question>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _QuestionEditor(question: Question.blank(_quiz.type), type: _quiz.type),
    );
    if (created == null) return;
    _update(_quiz.copyWith(questions: [..._quiz.questions, created]));
  }

  Future<void> _regenerate(int index) async {
    final request = widget.request;
    if (request == null) return;
    final old = _quiz.questions[index];

    setState(() => _regenerating.add(old.id));
    try {
      final text = await FileService().extractText(request.document);
      final fresh = await AiService().regenerateQuestion(
        documentText: text,
        type: _quiz.type,
        difficulty: _quiz.difficulty,
        avoid: _quiz.questions.map((q) => q.text).toList(),
      );
      if (!mounted) return;
      // Look the question up again by id: the list may have changed meanwhile.
      final i = _quiz.questions.indexWhere((q) => q.id == old.id);
      if (i >= 0) {
        final list = [..._quiz.questions]..[i] = fresh;
        _update(_quiz.copyWith(questions: list));
      }
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _regenerating.remove(old.id));
    }
  }

  Future<void> _generateAgain() async {
    final request = widget.request;
    if (request == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Generate a new quiz?',
      message: 'This creates a fresh set of questions from the same material. '
          'Your current quiz stays in your history.',
      confirmLabel: 'Generate',
    );
    if (!ok || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => QuizGenerationScreen(request: request)),
    );
  }

  Future<void> _renameQuiz() async {
    final controller = TextEditingController(text: _quiz.title);
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quiz title'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title != null && title.isNotEmpty) {
      _update(_quiz.copyWith(title: title));
    }
  }

  // ---------------------------------------------------------------------------
  // Download
  // ---------------------------------------------------------------------------

  Future<void> _download() async {
    if (_quiz.questions.isEmpty) {
      showAppSnackBar(context, 'Add at least one question before downloading.',
          isError: true);
      return;
    }
    final choice = await showModalBottomSheet<(ExportFormat, bool)>(
      context: context,
      showDragHandle: true,
      builder: (_) => _DownloadSheet(initialIncludeAnswers: _showAnswers),
    );
    if (choice == null || !mounted) return;
    final (format, includeAnswers) = choice;

    try {
      final bytes = switch (format) {
        ExportFormat.pdf =>
          await PdfService().buildQuizPdf(_quiz, includeAnswers: includeAnswers),
        ExportFormat.docx =>
          DocxService().buildQuizDocx(_quiz, includeAnswers: includeAnswers),
      };
      final saved = await FileService().saveFile(
        bytes: bytes,
        fileName: '${Formatters.safeFileName(_quiz.title)}.${format.extension}',
        extension: format.extension,
      );
      if (mounted && saved) {
        showAppSnackBar(context, '${format.label} saved successfully.');
      }
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz preview'),
        actions: [
          IconButton(
            tooltip: 'Rename quiz',
            icon: const Icon(Icons.drive_file_rename_outline),
            onPressed: _renameQuiz,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      label: 'Add Question',
                      icon: Icons.add,
                      outlined: true,
                      onPressed: _addQuestion,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomButton(
                      label: 'Download',
                      icon: Icons.download,
                      onPressed: _download,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(_quiz.title,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Chip(label: Text(_quiz.type.shortLabel)),
                    Chip(label: Text(_quiz.difficulty.label)),
                    Chip(label: Text('${_quiz.questions.length} questions')),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show answers'),
                  subtitle: const Text('Preview only; choose again when downloading'),
                  value: _showAnswers,
                  onChanged: (v) => setState(() => _showAnswers = v),
                ),
                if (_canRegenerate)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _generateAgain,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Generate Again'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 44),
                      ),
                    ),
                  )
                else
                  Text(
                    'Opened from history: single-question regeneration needs '
                    'the original document, so it is available only right '
                    'after generating.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                const SizedBox(height: 16),
                if (_quiz.questions.isEmpty)
                  const SizedBox(
                    height: 240,
                    child: EmptyState(
                      icon: Icons.help_outline,
                      title: 'No questions',
                      message: 'Tap "Add Question" to write one yourself.',
                    ),
                  )
                else
                  for (var i = 0; i < _quiz.questions.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: QuizQuestionCard(
                        key: ValueKey(_quiz.questions[i].id),
                        number: i + 1,
                        question: _quiz.questions[i],
                        type: _quiz.type,
                        showAnswers: _showAnswers,
                        regenerating:
                            _regenerating.contains(_quiz.questions[i].id),
                        onEdit: () => _edit(i),
                        onDelete: () => _delete(i),
                        onRegenerate: () {
                          if (_canRegenerate) {
                            _regenerate(i);
                          } else {
                            showAppSnackBar(
                              context,
                              'Regenerating needs the original document. '
                              'Use "Create Quiz" to start again.',
                            );
                          }
                        },
                      ),
                    ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Download sheet
// -----------------------------------------------------------------------------

class _DownloadSheet extends StatefulWidget {
  const _DownloadSheet({required this.initialIncludeAnswers});
  final bool initialIncludeAnswers;

  @override
  State<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<_DownloadSheet> {
  late bool _includeAnswers = widget.initialIncludeAnswers;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Download quiz', style: Theme.of(context).textTheme.titleLarge),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include answers'),
              subtitle: const Text('Off = blank answer lines for students'),
              value: _includeAnswers,
              onChanged: (v) => setState(() => _includeAnswers = v),
            ),
            const SizedBox(height: 8),
            CustomButton(
              label: 'Download PDF',
              icon: Icons.picture_as_pdf_outlined,
              onPressed: () => Navigator.pop(context, (ExportFormat.pdf, _includeAnswers)),
            ),
            const SizedBox(height: 10),
            CustomButton(
              label: 'Download DOCX',
              icon: Icons.description_outlined,
              outlined: true,
              onPressed: () => Navigator.pop(context, (ExportFormat.docx, _includeAnswers)),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Question editor (also used for "Add Question")
// -----------------------------------------------------------------------------

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({required this.question, required this.type});
  final Question question;
  final QuestionType type;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.question.text);
  late final _answer = TextEditingController(text: widget.question.answer ?? '');
  late final List<TextEditingController> _options = [
    for (var i = 0; i < 4; i++)
      TextEditingController(
        text: i < widget.question.options.length ? widget.question.options[i] : '',
      ),
  ];
  late int _correct = widget.question.correctIndex ?? 0;

  bool get _isMcq => widget.type == QuestionType.mcq;

  @override
  void dispose() {
    _text.dispose();
    _answer.dispose();
    for (final c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      (v ?? '').trim().isEmpty ? 'This field cannot be empty.' : null;

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      widget.question.copyWith(
        text: _text.text.trim(),
        options: _isMcq ? _options.map((c) => c.text.trim()).toList() : const [],
        correctIndex: _isMcq ? _correct : null,
        answer: _isMcq ? null : _answer.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Edit question',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _text,
                  minLines: 2,
                  maxLines: 6,
                  validator: _required,
                  decoration: const InputDecoration(labelText: 'Question'),
                ),
                const SizedBox(height: 16),
                if (_isMcq) ...[
                  Text('Options (select the correct one)',
                      style: Theme.of(context).textTheme.titleSmall),
                  RadioGroup<int>(
                    groupValue: _correct,
                    onChanged: (v) => setState(() => _correct = v ?? _correct),
                    child: Column(
                      children: [
                        for (var i = 0; i < 4; i++)
                          Row(
                            children: [
                              Radio<int>(value: i),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: TextFormField(
                                    controller: _options[i],
                                    validator: _required,
                                    decoration: InputDecoration(
                                      labelText:
                                          'Option ${String.fromCharCode(65 + i)}',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ] else
                  TextFormField(
                    controller: _answer,
                    minLines: widget.type == QuestionType.long ? 4 : 2,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      labelText: 'Model answer (optional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                const SizedBox(height: 20),
                CustomButton(label: 'Save', icon: Icons.check, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
