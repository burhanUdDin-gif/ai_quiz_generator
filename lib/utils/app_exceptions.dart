/// Base class for every error shown to the user.
///
/// [message] is always safe to display: no stack traces, no technical text.
class AppException implements Exception {
  const AppException(
    this.message, {
    this.documentProblem = false,
    this.retryable = true,
  });

  final String message;

  /// True when the fix is to choose a different document.
  final bool documentProblem;

  /// True when trying the same request again could succeed.
  final bool retryable;

  @override
  String toString() => message;
}

class NoInternetException extends AppException {
  const NoInternetException()
      : super('No internet connection. Please check your network and try again.');
}

class EmptyDocumentException extends AppException {
  const EmptyDocumentException([String? message])
      : super(
          message ??
              'We could not find enough readable text in this document. '
                  'If it is a scanned PDF or made of images, please use a '
                  'text-based version.',
          documentProblem: true,
          retryable: false,
        );
}

class UnsupportedDocumentException extends AppException {
  const UnsupportedDocumentException(super.message)
      : super(documentProblem: true, retryable: false);
}

class DocumentReadException extends AppException {
  const DocumentReadException([String? message])
      : super(
          message ??
              'This file could not be read. It may be damaged or '
                  'password-protected.',
          documentProblem: true,
          retryable: false,
        );
}

class AiConfigException extends AppException {
  const AiConfigException()
      : super(
          'The AI service is not configured yet. Add AI_API_KEY (development) '
          'or AI_PROXY_URL (recommended) as described in the README, then '
          'restart the app.',
          retryable: false,
        );
}

class AiApiException extends AppException {
  const AiApiException(super.message);
}

class InvalidAiResponseException extends AppException {
  const InvalidAiResponseException()
      : super(
          'The AI returned an answer we could not understand. '
          'Please try again.',
        );
}

class AiGenerationException extends AppException {
  const AiGenerationException(super.message);
}

class ExportException extends AppException {
  const ExportException(super.message);
}

class StorageException extends AppException {
  const StorageException(super.message);
}

class AuthFailure extends AppException {
  const AuthFailure(super.message);
}
