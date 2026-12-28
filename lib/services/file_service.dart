import 'dart:convert';
import 'dart:io' show File;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:xml/xml.dart';

import '../models/document_model.dart';
import '../utils/app_exceptions.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';

/// Picks documents, extracts their text, and saves exported files.
class FileService {
  // ---------------------------------------------------------------------------
  // Picking
  // ---------------------------------------------------------------------------

  /// Opens the system file picker. Returns `null` if the user cancels.
  /// Throws [AppException] for unsupported / empty / oversized files.
  Future<DocumentModel?> pickDocument() async {
    final FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedExtensions,
        withData: true,
      );
    } catch (_) {
      throw const DocumentReadException(
        'We could not open the file picker. Please try again.',
      );
    }
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.single;
    final extension = _extensionOf(file.name, file.extension);

    final extensionError = Validators.fileExtension(extension);
    if (extensionError != null) {
      throw UnsupportedDocumentException(extensionError);
    }

    Uint8List? bytes = file.bytes;
    if (bytes == null && !kIsWeb && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) {
      throw const DocumentReadException();
    }

    final sizeError = Validators.fileSize(bytes.length);
    if (sizeError != null) {
      throw UnsupportedDocumentException(sizeError);
    }

    return DocumentModel(
      name: file.name,
      extension: extension,
      sizeBytes: bytes.length,
      bytes: bytes,
    );
  }

  static String _extensionOf(String name, String? pickerExtension) {
    final fromName = name.contains('.') ? name.split('.').last : '';
    return (pickerExtension ?? fromName).toLowerCase();
  }

  // ---------------------------------------------------------------------------
  // Text extraction
  // ---------------------------------------------------------------------------

  /// Returns the readable text of [doc] (cached on the model after the first
  /// call). Heavy parsing runs off the UI thread.
  Future<String> extractText(DocumentModel doc) async {
    final cached = doc.extractedText;
    if (cached != null) return cached;

    String raw;
    if (doc.pastedText != null) {
      raw = doc.pastedText!;
    } else {
      final bytes = doc.bytes;
      if (bytes == null) throw const DocumentReadException();

      final Map<String, String> result;
      try {
        result = await compute(_extractInBackground, (doc.extension, bytes));
      } catch (_) {
        throw const DocumentReadException();
      }

      switch (result['error']) {
        case null:
          raw = result['text'] ?? '';
        case 'unsupported':
          throw UnsupportedDocumentException(
            result['message'] ?? 'This file type is not supported.',
          );
        default:
          throw DocumentReadException(result['message']);
      }
    }

    final text = _normalize(raw);
    if (text.length < AppConstants.minDocumentChars) {
      throw const EmptyDocumentException();
    }
    doc.extractedText = text;
    return text;
  }

  static String _normalize(String s) => s
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  // ---------------------------------------------------------------------------
  // Saving exported files
  // ---------------------------------------------------------------------------

  /// Lets the user choose where to save [bytes]. Returns false if cancelled.
  Future<bool> saveFile({
    required Uint8List bytes,
    required String fileName,
    required String extension,
  }) async {
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save quiz',
        fileName: fileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: [extension],
      );
      if (kIsWeb) return true; // the browser handles the download
      if (path == null) return false; // user cancelled

      // On desktop the picker only returns a path; we write the bytes.
      final isDesktop = defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS;
      if (isDesktop) {
        final target = path.toLowerCase().endsWith('.$extension')
            ? path
            : '$path.$extension';
        await File(target).writeAsBytes(bytes, flush: true);
      }
      return true;
    } catch (_) {
      throw const ExportException(
        'The file could not be saved. Please choose another location and try again.',
      );
    }
  }
}

// -----------------------------------------------------------------------------
// Isolate-side extraction (top-level so it can be sent to `compute`).
// Returns {'text': ...} or {'error': kind, 'message': ...}; errors are returned
// instead of thrown so their type survives the isolate boundary.
// -----------------------------------------------------------------------------

Map<String, String> _extractInBackground((String, Uint8List) args) {
  final (extension, bytes) = args;
  try {
    switch (extension) {
      case 'txt':
        return {'text': utf8.decode(bytes, allowMalformed: true)};
      case 'pdf':
        return {'text': _extractPdf(bytes)};
      case 'docx':
        return {'text': _extractDocx(bytes)};
      case 'pptx':
        return {'text': _extractPptx(bytes)};
      case 'doc':
        return {'text': _extractLegacyDoc(bytes)};
      default:
        return {
          'error': 'unsupported',
          'message': 'The ".$extension" format is not supported.',
        };
    }
  } catch (_) {
    return {
      'error': 'unreadable',
      'message': 'This file could not be read. It may be damaged, '
          'password-protected, or in an unexpected format.',
    };
  }
}

String _extractPdf(Uint8List bytes) {
  final document = sf.PdfDocument(inputBytes: bytes);
  try {
    return sf.PdfTextExtractor(document).extractText();
  } finally {
    document.dispose();
  }
}

String _extractDocx(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final entry = archive.findFile('word/document.xml');
  if (entry == null) throw const FormatException('Not a DOCX file');

  final xml = XmlDocument.parse(utf8.decode(entry.content as List<int>));
  final out = StringBuffer();
  for (final paragraph in xml.findAllElements('w:p')) {
    for (final node in paragraph.descendants.whereType<XmlElement>()) {
      switch (node.name.qualified) {
        case 'w:t':
          out.write(node.innerText);
        case 'w:tab':
          out.write('\t');
        case 'w:br':
          out.write('\n');
      }
    }
    out.writeln();
  }
  return out.toString();
}

String _extractPptx(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final slidePattern = RegExp(r'^ppt/slides/slide(\d+)\.xml$');

  final slides = <int, ArchiveFile>{};
  for (final file in archive.files) {
    final match = slidePattern.firstMatch(file.name);
    if (match != null) slides[int.parse(match.group(1)!)] = file;
  }
  if (slides.isEmpty) throw const FormatException('Not a PPTX file');

  final out = StringBuffer();
  for (final number in slides.keys.toList()..sort()) {
    out.writeln('Slide $number:');
    final xml = XmlDocument.parse(
      utf8.decode(slides[number]!.content as List<int>),
    );
    for (final paragraph in xml.findAllElements('a:p')) {
      final text = paragraph.findAllElements('a:t').map((t) => t.innerText).join();
      if (text.trim().isNotEmpty) out.writeln(text);
    }
    out.writeln();
  }
  return out.toString();
}

/// BEST EFFORT for legacy Word 97-2003 (.doc) files.
///
/// A real parser needs an OLE/CFB + Word binary format reader, which has no
/// maintained pure-Dart package. Word usually stores body text as single-byte
/// characters, so we collect long runs of printable characters. This works for
/// many English documents but can include stray metadata and may fail for
/// other languages - converting to .docx is more reliable.
String _extractLegacyDoc(Uint8List bytes) {
  const minRun = 25;
  final out = StringBuffer();
  final run = StringBuffer();

  void flush() {
    if (run.length >= minRun) out.writeln(run.toString().trim());
    run.clear();
  }

  for (final b in bytes) {
    final printable = (b >= 32 && b <= 126) || b == 9;
    if (printable) {
      run.writeCharCode(b);
    } else if (b == 13 || b == 10) {
      flush();
    } else {
      flush();
    }
  }
  flush();
  return out.toString();
}
