import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/question_model.dart';
import '../models/quiz_model.dart';
import '../utils/app_exceptions.dart';
import '../utils/constants.dart';

/// Builds a Microsoft Word (.docx) quiz without any native dependency.
///
/// A .docx file is a ZIP of XML parts. We write the minimum parts Word needs:
/// content types, relationships, styles, a footer (page numbers) and the body.
class DocxService {
  Uint8List buildQuizDocx(Quiz quiz, {bool includeAnswers = false}) {
    try {
      final body = StringBuffer()
        ..write(_paragraph([_run(AppConstants.appName, size: 20, color: '6B7280')]))
        ..write(_paragraph([_run(quiz.title)], style: 'Title'))
        ..write(_paragraph(
          [
            _run(
              'Question type: ${quiz.type.label}   |   '
              'Difficulty: ${quiz.difficulty.label}   |   '
              'Questions: ${quiz.questions.length}',
              size: 20,
              color: '374151',
            ),
          ],
          after: 240,
        ))
        ..write(_paragraph(
          [_run('Name: ${'_' * 30}      Date: ${'_' * 20}')],
          after: 360,
        ));

      for (var i = 0; i < quiz.questions.length; i++) {
        _writeQuestion(body, i + 1, quiz.questions[i], quiz.type, includeAnswers);
      }

      final documentXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><w:body>$body<w:sectPr><w:footerReference w:type="default" r:id="rId2"/><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="708" w:footer="567" w:gutter="0"/></w:sectPr></w:body></w:document>''';

      final archive = Archive()
        ..addFile(_file('[Content_Types].xml', _contentTypes))
        ..addFile(_file('_rels/.rels', _rootRels))
        ..addFile(_file('word/document.xml', documentXml))
        ..addFile(_file('word/_rels/document.xml.rels', _documentRels))
        ..addFile(_file('word/styles.xml', _styles))
        ..addFile(_file('word/footer1.xml', _footer));

      final bytes = ZipEncoder().encode(archive);
      if (bytes == null) throw StateError('zip failed');
      return Uint8List.fromList(bytes);
    } catch (_) {
      throw const ExportException(
        'The Word document could not be created. Please try again.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Question layout
  // ---------------------------------------------------------------------------

  void _writeQuestion(
    StringBuffer body,
    int number,
    Question q,
    QuestionType type,
    bool includeAnswers,
  ) {
    body
      ..write(_paragraph(
        [_run('Question $number', bold: true, size: 24)],
        keepNext: true,
        before: 200,
        after: 40,
      ))
      ..write(_paragraph([_run(q.text)], keepNext: true, after: 120));

    if (type == QuestionType.mcq) {
      for (var i = 0; i < q.options.length; i++) {
        final isCorrect = includeAnswers && i == q.correctIndex;
        body.write(_paragraph(
          [
            _run(
              '${String.fromCharCode(65 + i)}.  ${q.options[i]}'
              '${isCorrect ? '   (correct)' : ''}',
              bold: isCorrect,
            ),
          ],
          indent: 360,
          after: 60,
        ));
      }
      if (includeAnswers && q.correctLetter != null) {
        body.write(_paragraph(
          [_run('Answer: ${q.correctLetter}', bold: true)],
          before: 60,
        ));
      }
      return;
    }

    if (includeAnswers && (q.answer ?? '').isNotEmpty) {
      body.write(_paragraph(
        [_run('Answer: ', bold: true), _run(q.answer!)],
        after: 120,
      ));
      return;
    }

    body.write(_paragraph([_run('Answer:', bold: true)], after: 60));
    final lines = type == QuestionType.short ? 1 : 5;
    for (var i = 0; i < lines; i++) {
      body.write(_paragraph([_run('_' * 78, color: '9CA3AF')], after: 60));
    }
  }

  // ---------------------------------------------------------------------------
  // XML helpers
  // ---------------------------------------------------------------------------

  String _paragraph(
    List<String> runs, {
    String? style,
    bool keepNext = false,
    int before = 0,
    int after = 120,
    int indent = 0,
  }) {
    final props = StringBuffer();
    if (style != null) props.write('<w:pStyle w:val="$style"/>');
    if (keepNext) props.write('<w:keepNext/>');
    props.write('<w:spacing w:before="$before" w:after="$after"/>');
    if (indent > 0) props.write('<w:ind w:left="$indent"/>');
    return '<w:p><w:pPr>$props</w:pPr>${runs.join()}</w:p>';
  }

  String _run(String text, {bool bold = false, int? size, String? color}) {
    final props = StringBuffer();
    if (bold) props.write('<w:b/>');
    if (color != null) props.write('<w:color w:val="$color"/>');
    if (size != null) props.write('<w:sz w:val="$size"/>');

    // Preserve line breaks inside a run.
    final pieces = _escape(text).split('\n');
    final content = [
      for (var i = 0; i < pieces.length; i++) ...[
        if (i > 0) '<w:br/>',
        '<w:t xml:space="preserve">${pieces[i]}</w:t>',
      ],
    ].join();
    return '<w:r><w:rPr>$props</w:rPr>$content</w:r>';
  }

  /// Escapes XML special characters and strips characters XML 1.0 forbids.
  String _escape(String s) => s
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  ArchiveFile _file(String name, String content) {
    final data = utf8.encode(content);
    return ArchiveFile(name, data.length, data);
  }

  // ---------------------------------------------------------------------------
  // Static package parts
  // ---------------------------------------------------------------------------

  static const _contentTypes = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/><Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/><Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/></Types>''';

  static const _rootRels = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>''';

  static const _documentRels = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" Target="footer1.xml"/></Relationships>''';

  static const _styles = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:sz w:val="22"/><w:szCs w:val="22"/></w:rPr></w:rPrDefault></w:docDefaults><w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style><w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:spacing w:before="0" w:after="120"/></w:pPr><w:rPr><w:b/><w:sz w:val="44"/><w:szCs w:val="44"/></w:rPr></w:style></w:styles>''';

  static const _footer = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:p><w:pPr><w:jc w:val="right"/></w:pPr><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:t xml:space="preserve">Page </w:t></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:t>1</w:t></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="end"/></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:t xml:space="preserve"> of </w:t></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:instrText xml:space="preserve"> NUMPAGES </w:instrText></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:t>1</w:t></w:r><w:r><w:rPr><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="end"/></w:r></w:p></w:ftr>''';
}
