import '../models/question_model.dart';
import 'constants.dart';

/// Input validation. Every method returns `null` when valid, otherwise a
/// friendly message ready to show to the user.
class Validators {
  Validators._();

  static String? fileExtension(String extension) {
    final ext = extension.toLowerCase().replaceFirst('.', '');
    if (ext.isEmpty) {
      return 'This file has no extension. Please upload a PDF, PPTX, DOC, '
          'DOCX or TXT file.';
    }
    if (!AppConstants.supportedExtensions.contains(ext)) {
      return 'Unsupported file type ".$ext". Please upload a PDF, PPTX, DOC, '
          'DOCX or TXT file.';
    }
    return null;
  }

  static String? fileSize(int bytes) {
    if (bytes <= 0) return 'This file is empty. Please choose another one.';
    if (bytes > AppConstants.maxFileSizeBytes) {
      final mb = AppConstants.maxFileSizeBytes ~/ (1024 * 1024);
      return 'This file is too large. The maximum size is $mb MB.';
    }
    return null;
  }

  static String? pastedText(String? text) {
    final t = (text ?? '').trim();
    if (t.isEmpty) return 'Please type or paste some study text first.';
    if (t.length < AppConstants.minDocumentChars) {
      return 'Please add a little more text '
          '(at least ${AppConstants.minDocumentChars} characters).';
    }
    if (t.length > AppConstants.maxPastedChars) {
      return 'That text is too long. Please keep it under '
          '${AppConstants.maxPastedChars} characters.';
    }
    return null;
  }

  static String? questionType(QuestionType? type) =>
      type == null ? 'Please choose a question type.' : null;

  static String? questionCount(String? value) {
    final n = int.tryParse((value ?? '').trim());
    if (n == null) return 'Enter a whole number.';
    if (n < AppConstants.minQuestions || n > AppConstants.maxQuestions) {
      return 'Choose between ${AppConstants.minQuestions} and '
          '${AppConstants.maxQuestions} questions.';
    }
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email address.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    if ((value ?? '').length < 6) return 'Use at least 6 characters.';
    return null;
  }
}
