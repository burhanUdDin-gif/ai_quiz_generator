import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/question_model.dart';
import '../models/quiz_model.dart';
import '../utils/app_exceptions.dart';
import '../utils/constants.dart';

/// Builds a printable quiz PDF (A4, numbered questions, page numbers).
class PdfService {
  Future<Uint8List> buildQuizPdf(
    Quiz quiz, {
    bool includeAnswers = false,
  }) async {
    try {
      final (regular, bold) = await _loadFonts();
      final doc = pw.Document(
        title: quiz.title,
        author: AppConstants.appName,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(48, 48, 48, 56),
          footer: (context) => pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 12),
            child: pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ),
          build: (context) => [
            ..._header(quiz),
            for (var i = 0; i < quiz.questions.length; i++)
              _question(i + 1, quiz.questions[i], quiz.type, includeAnswers),
          ],
        ),
      );

      return await doc.save();
    } catch (_) {
      throw const ExportException(
        'The PDF could not be created. Please try again.',
      );
    }
  }

  // ---------------------------------------------------------------------------

  /// Uses Noto Sans if the app ships it (full Unicode), else built-in
  /// Helvetica (basic Latin only).
  Future<(pw.Font, pw.Font)> _loadFonts() async {
    try {
      final regular = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
      final bold = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
      return (pw.Font.ttf(regular), pw.Font.ttf(bold));
    } catch (_) {
      return (pw.Font.helvetica(), pw.Font.helveticaBold());
    }
  }

  List<pw.Widget> _header(Quiz quiz) => [
        pw.Text(
          AppConstants.appName,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          quiz.title,
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          'Question type: ${quiz.type.label}   |   '
          'Difficulty: ${quiz.difficulty.label}   |   '
          'Questions: ${quiz.questions.length}',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
        ),
        pw.SizedBox(height: 14),
        pw.Row(children: [
          pw.Expanded(child: pw.Text('Name: ______________________________')),
          pw.Expanded(child: pw.Text('Date: ______________________________')),
        ]),
        pw.SizedBox(height: 10),
        pw.Divider(color: PdfColors.grey500),
        pw.SizedBox(height: 10),
      ];

  pw.Widget _question(
    int number,
    Question q,
    QuestionType type,
    bool includeAnswers,
  ) {
    final children = <pw.Widget>[
      pw.Text(
        'Question $number',
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 3),
      pw.Text(q.text, style: const pw.TextStyle(fontSize: 11.5)),
      pw.SizedBox(height: 8),
    ];

    if (type == QuestionType.mcq) {
      for (var i = 0; i < q.options.length; i++) {
        final isCorrect = includeAnswers && i == q.correctIndex;
        children.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 12, bottom: 4),
            child: pw.Text(
              '${String.fromCharCode(65 + i)}.  ${q.options[i]}'
              '${isCorrect ? '   (correct)' : ''}',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: isCorrect ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        );
      }
      if (includeAnswers && q.correctLetter != null) {
        children.add(pw.SizedBox(height: 4));
        children.add(pw.Text(
          'Answer: ${q.correctLetter}',
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
        ));
      }
    } else {
      children.add(pw.Text(
        'Answer:',
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ));
      if (includeAnswers && (q.answer ?? '').isNotEmpty) {
        children.add(pw.SizedBox(height: 3));
        children.add(pw.Text(q.answer!, style: const pw.TextStyle(fontSize: 11)));
      } else {
        final lines = type == QuestionType.short ? 1 : 5;
        for (var i = 0; i < lines; i++) {
          children.add(_answerLine());
        }
      }
    }

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 18),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  pw.Widget _answerLine() => pw.Container(
        height: 20,
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(color: PdfColors.grey600, width: 0.6),
          ),
        ),
      );
}
