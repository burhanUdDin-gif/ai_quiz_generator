import 'package:flutter/material.dart';

import '../models/document_model.dart';
import '../models/question_model.dart';
import '../models/quiz_request.dart';
import '../services/file_service.dart';
import '../utils/app_exceptions.dart';
import '../utils/constants.dart';
import '../utils/ui_helpers.dart';
import '../utils/validators.dart';
import '../widgets/custom_button.dart';
import '../widgets/question_type_card.dart';
import '../widgets/upload_document_card.dart';
import 'quiz_generation_screen.dart';

/// Three guided steps: material -> question type -> number & difficulty.
class CreateQuizScreen extends StatefulWidget {
  const CreateQuizScreen({super.key});

  @override
  State<CreateQuizScreen> createState() => _CreateQuizScreenState();
}

class _CreateQuizScreenState extends State<CreateQuizScreen> {
  final _fileService = FileService();
  final _textController = TextEditingController();
  final _countController =
      TextEditingController(text: '${AppConstants.defaultQuestionCount}');

  DocumentModel? _document;
  bool _useTextBox = false;
  bool _picking = false;
  QuestionType? _type;
  Difficulty _difficulty = Difficulty.medium;
  String? _textError;
  String? _countError;
  String? _typeError;

  @override
  void dispose() {
    _textController.dispose();
    _countController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> _pickDocument() async {
    setState(() => _picking = true);
    try {
      final doc = await _fileService.pickDocument();
      if (doc != null && mounted) setState(() => _document = doc);
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _setCount(int n) {
    setState(() {
      _countController.text = '$n';
      _countError = null;
    });
  }

  void _generate() {
    // Resolve the material: file or pasted text.
    DocumentModel? doc;
    String? textError;
    if (_useTextBox) {
      textError = Validators.pastedText(_textController.text);
      if (textError == null) doc = DocumentModel.fromText(_textController.text);
    } else {
      doc = _document;
      if (doc == null) {
        showAppSnackBar(
          context,
          'Please upload a document (or switch to "Add text") first.',
          isError: true,
        );
      }
    }

    final typeError = Validators.questionType(_type);
    final countError = Validators.questionCount(_countController.text);

    setState(() {
      _textError = textError;
      _typeError = typeError;
      _countError = countError;
    });

    if (doc == null || typeError != null || countError != null) {
      if (typeError != null) showAppSnackBar(context, typeError, isError: true);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizGenerationScreen(
          request: QuizRequest(
            document: doc!,
            type: _type!,
            count: int.parse(_countController.text.trim()),
            difficulty: _difficulty,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Quiz')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _StepHeader(number: 1, title: 'Upload study material'),
                UploadDocumentCard(
                  document: _document,
                  busy: _picking,
                  onUpload: _pickDocument,
                  onRemove: () => setState(() => _document = null),
                  textController: _textController,
                  onTextChanged: (_) {
                    if (_textError != null) setState(() => _textError = null);
                  },
                  useTextBox: _useTextBox,
                  onModeChanged: (v) => setState(() => _useTextBox = v),
                  textError: _textError,
                ),
                const SizedBox(height: 28),
                _StepHeader(number: 2, title: 'Choose question type'),
                for (final type in QuestionType.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: QuestionTypeCard(
                      type: type,
                      selected: _type == type,
                      onTap: () => setState(() {
                        _type = type;
                        _typeError = null;
                      }),
                    ),
                  ),
                if (_typeError != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      _typeError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 18),
                _StepHeader(number: 3, title: 'Number of questions'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final n in AppConstants.questionCountPresets)
                      ChoiceChip(
                        label: Text('$n'),
                        selected: _countController.text.trim() == '$n',
                        onSelected: (_) => _setCount(n),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _countController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() => _countError = null),
                  decoration: InputDecoration(
                    labelText: 'Or enter a number '
                        '(${AppConstants.minQuestions}-${AppConstants.maxQuestions})',
                    prefixIcon: const Icon(Icons.numbers),
                    errorText: _countError,
                  ),
                ),
                const SizedBox(height: 20),
                Text('Difficulty', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SegmentedButton<Difficulty>(
                  showSelectedIcon: false,
                  segments: [
                    for (final d in Difficulty.values)
                      ButtonSegment(value: d, label: Text(d.label)),
                  ],
                  selected: {_difficulty},
                  onSelectionChanged: (s) =>
                      setState(() => _difficulty = s.first),
                ),
                const SizedBox(height: 28),
                CustomButton(
                  label: 'Generate Quiz',
                  icon: Icons.auto_awesome,
                  onPressed: _generate,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.number, required this.title});
  final int number;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: scheme.primary,
            child: Text(
              '$number',
              style: TextStyle(
                color: scheme.onPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
