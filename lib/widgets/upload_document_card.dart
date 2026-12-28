import 'package:flutter/material.dart';

import '../models/document_model.dart';
import '../utils/constants.dart';
import 'custom_button.dart';

/// Step 1 card: choose a file OR type/paste text.
///
/// Stateless about the document itself; the parent owns it. The text box
/// controller is also owned by the parent so its content survives rebuilds.
class UploadDocumentCard extends StatelessWidget {
  const UploadDocumentCard({
    super.key,
    required this.document,
    required this.busy,
    required this.onUpload,
    required this.onRemove,
    required this.textController,
    required this.onTextChanged,
    required this.useTextBox,
    required this.onModeChanged,
    this.textError,
  });

  final DocumentModel? document;
  final bool busy;
  final VoidCallback onUpload;
  final VoidCallback onRemove;
  final TextEditingController textController;
  final ValueChanged<String> onTextChanged;
  final bool useTextBox;
  final ValueChanged<bool> onModeChanged;
  final String? textError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.upload_file_outlined),
                  label: Text('Upload file'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.edit_note_outlined),
                  label: Text('Add text'),
                ),
              ],
              selected: {useTextBox},
              onSelectionChanged: (s) => onModeChanged(s.first),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: useTextBox
                  ? _textBox(context)
                  : (document == null
                      ? _dropZone(context, scheme)
                      : _selectedFile(context, scheme)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropZone(BuildContext context, ColorScheme scheme) {
    return Container(
      key: const ValueKey('drop'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_upload_outlined, size: 48, color: scheme.primary),
          const SizedBox(height: 12),
          Text(
            'Choose your study material',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'PDF, PPTX, DOC, DOCX or TXT  •  up to '
            '${AppConstants.maxFileSizeBytes ~/ (1024 * 1024)} MB',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          CustomButton(
            label: 'Upload Document',
            icon: Icons.attach_file,
            loading: busy,
            onPressed: onUpload,
            expand: false,
          ),
        ],
      ),
    );
  }

  Widget _selectedFile(BuildContext context, ColorScheme scheme) {
    final doc = document!;
    return Container(
      key: const ValueKey('file'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(_iconFor(doc.extension)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${doc.typeLabel}  •  ${doc.formattedSize}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove document',
                onPressed: onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: busy ? null : onUpload,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Change document'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _textBox(BuildContext context) {
    return Column(
      key: const ValueKey('text'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: textController,
          onChanged: onTextChanged,
          minLines: 7,
          maxLines: 12,
          maxLength: AppConstants.maxPastedChars,
          decoration: InputDecoration(
            hintText: 'Type or paste your study notes here…',
            alignLabelWithHint: true,
            errorText: textError,
          ),
        ),
      ],
    );
  }

  static IconData _iconFor(String ext) => switch (ext) {
        'pdf' => Icons.picture_as_pdf_outlined,
        'pptx' => Icons.slideshow_outlined,
        'doc' || 'docx' => Icons.description_outlined,
        _ => Icons.text_snippet_outlined,
      };
}
