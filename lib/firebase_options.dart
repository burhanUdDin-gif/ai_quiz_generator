// PLACEHOLDER - this file is replaced when you run `flutterfire configure`.
//
// Until then the app still runs: Firebase initialisation fails gracefully
// (see FirebaseService.initialize) and the app works in "local mode" without
// sign-in or saved history. No credentials are invented here.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Firebase is not configured yet. Run `flutterfire configure` '
      '(see README, section "Configure Firebase").',
    );
  }
}
