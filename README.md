# AI Quiz Generator (Flutter)

Upload study material → pick a question type → generate questions with AI → preview/edit → download as **PDF** or **DOCX**. Firebase provides sign-in and saved quiz history.

> **Status:** this code was written without a Flutter SDK available, so it has **not been compiled or run yet**. Follow the stages in section 6 — each one is a checkpoint. Expect to fix small compile issues on the first `flutter analyze`.

## 1. Project structure

```
lib/
├── main.dart                  app entry, theme, Firebase init
├── firebase_options.dart      PLACEHOLDER (replaced by flutterfire configure)
├── screens/   home · create_quiz · quiz_generation · quiz_preview · quiz_history · auth
├── models/    quiz · question · document · quiz_request
├── services/  ai · file · pdf · docx · firebase · quiz_store
├── widgets/   upload_document_card · question_type_card · quiz_question_card
│              custom_button · empty_state · quiz_list_tile
└── utils/     constants · validators · app_exceptions · app_theme · formatters · ui_helpers
env/dart_defines.example.json  AI configuration template
firestore.rules                per-user security rules
test/quiz_logic_test.dart      parsing, validation and DOCX tests
```

## 2. Packages (already in `pubspec.yaml`)

| Package | Purpose |
|---|---|
| `firebase_core`, `firebase_auth`, `cloud_firestore` | Auth, history |
| `file_picker` | Choose documents, save exports |
| `syncfusion_flutter_pdf` | PDF text extraction (free **Community License** for small companies/individuals; check your eligibility) |
| `archive`, `xml` | Read `.docx`/`.pptx`; write `.docx` |
| `pdf` | Build the quiz PDF |
| `http`, `connectivity_plus` | AI calls, offline detection |

## 3. Setup

```bash
flutter --version          # use a current stable release (3.32+ is required: RadioGroup)
cd ai_quiz_generator
flutter create . --platforms=android,ios,web,windows,macos,linux   # generates platform folders (keeps lib/)
flutter pub get
```

### Configure Firebase

1. Create a project at <https://console.firebase.google.com>.
2. Enable **Authentication → Sign-in method**: *Email/Password* and *Anonymous* (guest).
3. Create a **Firestore** database and paste `firestore.rules` into the Rules tab (each user can only access `users/{uid}/quizzes/*`).
4. Install the tools and link the app (this overwrites the placeholder `lib/firebase_options.dart`):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
5. Android: if you see a `minSdkVersion` error, set `minSdk = 23` in `android/app/build.gradle(.kts)`.

Without this step the app still runs; the Account screen explains Firebase is not set up and quizzes live only for the session.

### Configure the AI securely

No key is stored in source. Values are supplied at build time:

```bash
cp env/dart_defines.example.json env/dart_defines.json   # git-ignored
```

* **Recommended (production): proxy.** Deploy a small backend (e.g. a Firebase Cloud Function) that holds the real key and calls the AI provider. Set `AI_PROXY_URL` to it. The app sends `{system, prompt}` plus the user's Firebase ID token (`Authorization: Bearer …`) and expects `{ "text": "<model reply>" }`. Verify the token and rate-limit on the server.
* **Development only: direct.** Put your key in `AI_API_KEY` in `env/dart_defines.json`. It stays out of git, **but it is compiled into the app and extractable**, so never publish a build made this way.

Defaults call the Anthropic Messages API with model `claude-sonnet-5-5` (`AI_MODEL` / `AI_ENDPOINT` can be changed). Web builds calling the API directly will hit CORS restrictions, so use the proxy there.

## 4. Run in VS Code

1. Install the **Flutter** and **Dart** extensions; open the `ai_quiz_generator` folder.
2. Pick a device (bottom-right status bar).
3. **Run and Debug** → choose **"AI Quiz Generator (with env)"** (uses `.vscode/launch.json`), or from a terminal:
   ```bash
   flutter run --dart-define-from-file=env/dart_defines.json
   ```
4. Tests: `flutter test`

## 5. Known limitations (honest notes)

* **Scanned / image-only PDFs** contain no text; the app reports "no readable text". OCR is not included.
* **`.doc` (Word 97–2003)** has no maintained pure-Dart parser. A best-effort text scan is used; it can include stray characters or fail for non-English text. Converting to `.docx` is more reliable.
* **Very long documents** are sampled evenly (about 60,000 characters) before being sent, so the quiz covers the whole file but not every sentence.
* **PDF fonts:** built-in Helvetica covers basic Latin only. Add `NotoSans-Regular.ttf` and `NotoSans-Bold.ttf` to `assets/fonts/` for accents/symbols (Arabic/Urdu scripts need a suitable font and shaping and are not supported out of the box).
* **Grounding:** the prompt instructs the model to use only the supplied text and to return fewer questions rather than invent any, but LLMs can still err; the preview/edit step is there so you can review before downloading.
* **Regenerate / Generate Again** need the original document, so they are available only right after generating (not for quizzes reopened from history).

## 6. Test it stage by stage

1. **UI & navigation:** run the app → Home → *Create Quiz*. Check responsive layout by resizing a desktop window.
2. **Document upload:** tap *Upload Document*, choose a PDF/DOCX/PPTX/TXT → name, type and size appear; *Change*/✕ work. Try a `.png` or `.zip` (rename if needed) → clear error. Try *Add text* with <50 characters → validation message.
3. **Extraction:** a TXT file with a few paragraphs is the quickest test. If extraction fails you get "Choose another file" on the generation screen.
4. **Generation:** set AI config, choose a type and count, tap *Generate Quiz*. Confirm questions relate to your file's content. Turn on airplane mode to see the offline message.
5. **Preview/edit:** *Show answers*, edit, regenerate a single question, delete, *Add Question*, *Generate Again*.
6. **Export:** *Download* → choose **Download PDF** or **Download DOCX** (optionally include answers) → pick a save location → open the file (Word/PDF reader).
7. **Firebase:** Home → account icon → create account or continue as guest → generate a quiz → it appears in *History* and in Firestore under `users/{uid}/quizzes`.
