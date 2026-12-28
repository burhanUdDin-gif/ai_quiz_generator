/// App-wide constants and build-time configuration.
class AppConstants {
  AppConstants._();

  static const appName = 'AI Quiz Generator';
  static const tagline = 'Create quizzes from your study materials';

  /// File types the user may upload.
  static const supportedExtensions = ['pdf', 'pptx', 'doc', 'docx', 'txt'];

  static const maxFileSizeBytes = 20 * 1024 * 1024; // 20 MB
  static const minDocumentChars = 50; // below this we treat the file as empty
  static const maxPastedChars = 200000;

  /// Maximum characters of study material sent to the AI in one request.
  /// Longer documents are sampled evenly so the whole file is represented.
  static const maxCharsForAi = 60000;

  static const questionCountPresets = [5, 10, 15, 20];
  static const defaultQuestionCount = 10;
  static const minQuestions = 1;
  static const maxQuestions = 50;
}

/// Output formats for the download step.
enum ExportFormat {
  pdf('PDF', 'pdf'),
  docx('DOCX', 'docx');

  const ExportFormat(this.label, this.extension);
  final String label;
  final String extension;
}

/// Build-time configuration, supplied with `--dart-define` /
/// `--dart-define-from-file=env/dart_defines.json`.
///
/// Nothing secret is ever written in source code.
class AppConfig {
  AppConfig._();

  /// RECOMMENDED for production: URL of your own backend (e.g. a Firebase
  /// Cloud Function) that holds the real API key and calls the AI provider.
  static const aiProxyUrl = String.fromEnvironment('AI_PROXY_URL');

  /// DEVELOPMENT ONLY: calling the AI provider directly from the app means the
  /// key ships inside the app binary and can be extracted by anyone.
  static const aiApiKey = String.fromEnvironment('AI_API_KEY');

  static const aiEndpoint = String.fromEnvironment(
    'AI_ENDPOINT',
    defaultValue: 'https://api.anthropic.com/v1/messages',
  );

  static const aiModel = String.fromEnvironment(
    'AI_MODEL',
    defaultValue: 'claude-sonnet-5-5',
  );

  static bool get aiConfigured => aiProxyUrl.isNotEmpty || aiApiKey.isNotEmpty;
}
