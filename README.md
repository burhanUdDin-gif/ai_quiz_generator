<div align="center">

# 📚 AI Quiz Generator

**Create quizzes from your study materials**

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-optional-FFCA28?logo=firebase&logoColor=black)
![AI](https://img.shields.io/badge/AI-Gemini-8E75B2?logo=googlegemini&logoColor=white)

Upload a document or paste your notes, pick a question style, and get an editable quiz you can export to PDF or Word.

</div>

---

## ✨ Features

- 📄 **Many inputs:** PDF, DOCX, PPTX, TXT, legacy DOC (best effort) or pasted text
- 🧠 **Three question types:** multiple choice, short answer and long answer
- 🎚️ **Your settings:** 1 to 50 questions, with selectable difficulty
- ✏️ **Full control:** edit, delete or regenerate individual questions
- 📤 **Export:** PDF or DOCX, with answers or with blank lines for students
- ☁️ **Optional sync:** guest or email sign-in with quiz history in Cloud Firestore
- 🌗 **Light and dark themes**

## 🔄 How it works

```mermaid
flowchart LR
    A[Upload or paste] --> B[Extract text]
    B --> C[Generate with AI]
    C --> D[Review and edit]
    D --> E[Export PDF / DOCX]
    D --> F[(History)]
```

## 🚀 Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- A Gemini API key, or your own AI proxy
- A Firebase project (optional)

### 1. Install

```bash
git clone <your-repository-url>
cd <project-folder>
flutter pub get
```

### 2. Configure the AI

Copy the template, then fill in your own values in the copy. The copy is ignored by Git.

```bash
cp env/dart_defines.example.json env/dart_defines.json
```

### 3. Run

```bash
flutter run --dart-define-from-file=env/dart_defines.json
```

## 🔐 AI connection modes

| Mode | Use for | Setup |
|---|---|---|
| **Direct** | Development only | Set `AI_API_KEY`, `AI_MODEL` and `AI_ENDPOINT` (Gemini format) |
| **Proxy** | Production | Set `AI_PROXY_URL` and leave `AI_API_KEY` empty |

> ⚠️ In direct mode the key is compiled into the app and can be extracted. Do not release a build made this way.

The proxy receives a `POST` with this body:

```json
{ "system": "...", "prompt": "..." }
```

It must reply with `{ "text": "..." }` (Gemini and Anthropic response shapes are also accepted). When a user is signed in, the app sends their Firebase ID token as `Authorization: Bearer <token>`. Your proxy should verify it.

## 🔥 Configure Firebase

Without Firebase the app still works, and quizzes last for the current session only.

1. Create a project in the [Firebase console](https://console.firebase.google.com/).
2. Enable **Authentication** (Anonymous and Email/Password) and **Cloud Firestore**.
3. Generate your configuration:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

4. Restrict each user to their own quizzes:

```js
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/quizzes/{quizId} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

## 🗂️ Project structure

```
lib/
├── main.dart        # App entry point
├── models/          # Document, question and quiz data
├── screens/         # Home, create, generate, preview, history, account
├── services/        # AI, files, PDF, DOCX, Firebase, storage
├── utils/           # Theme, constants, validators, errors
└── widgets/         # Reusable UI components
test/                # Unit and widget tests
env/                 # Build-time configuration
```

## 📏 Limits

| Item | Limit |
|---|---|
| File size | 20 MB |
| Pasted text | 200,000 characters |
| Text sent to the AI | 60,000 characters (longer documents are sampled evenly) |
| Questions per quiz request | 50 |

Scanned, image-only PDFs have no text to extract (there is no OCR). For old `.doc` files, converting to `.docx` gives better results.

## 🧪 Testing

```bash
flutter test
```