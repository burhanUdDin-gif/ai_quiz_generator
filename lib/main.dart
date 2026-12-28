import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/firebase_service.dart';
import 'services/quiz_store.dart';
import 'utils/app_theme.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase is optional at runtime: if it is not configured yet the app
  // still works (quizzes are kept for the current session only).
  await FirebaseService.instance.initialize();
  QuizStore.instance.start();

  runApp(const QuizApp());
}

class QuizApp extends StatelessWidget {
  const QuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const HomeScreen(),
    );
  }
}
