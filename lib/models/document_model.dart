import 'dart:typed_data';

import '../utils/formatters.dart';

/// The study material chosen by the user: either an uploaded file or pasted
/// text.
class DocumentModel {
  DocumentModel({
    required this.name,
    required this.extension,
    required this.sizeBytes,
    this.bytes,
    this.pastedText,
    this.extractedText,
  });

  /// Wraps text typed/pasted into the text box.
  factory DocumentModel.fromText(String text) {
    final trimmed = text.trim();
    return DocumentModel(
      name: 'Pasted text',
      extension: 'txt',
      sizeBytes: trimmed.length,
      pastedText: trimmed,
    );
  }

  final String name;

  /// Lower-case, without the dot: "pdf", "docx", ...
  final String extension;
  final int sizeBytes;
  final Uint8List? bytes;
  final String? pastedText;

  /// Filled in once text has been extracted, so "Generate again" does not
  /// need to re-read the file.
  String? extractedText;

  bool get isPastedText => pastedText != null;
  String get typeLabel => isPastedText ? 'TEXT' : extension.toUpperCase();
  String get formattedSize =>
      isPastedText ? '${sizeBytes.toString()} characters' : Formatters.fileSize(sizeBytes);
}
