import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import '../utils/app_exceptions.dart';
import '../utils/ui_helpers.dart';
import '../utils/validators.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state.dart';

/// Sign in / register / continue as guest (Firebase Auth).
/// Shows setup guidance instead when Firebase has not been configured.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final fb = FirebaseService.instance;
    _run(() => _register
        ? fb.register(_email.text, _password.text)
        : fb.signIn(_email.text, _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final fb = FirebaseService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: !fb.isAvailable
            ? const EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Firebase is not set up yet',
                message: 'The app works without it, but quizzes are not saved '
                    'between sessions. Follow "Configure Firebase" in the '
                    'README (run flutterfire configure) to enable sign-in and '
                    'history.',
              )
            : StreamBuilder(
                stream: fb.authChanges(),
                builder: (context, _) {
                  final user = fb.currentUser;
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: user != null
                          ? _signedIn(context, user.isAnonymous, user.email)
                          : _form(context),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _signedIn(BuildContext context, bool guest, String? email) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(radius: 36, child: Icon(Icons.person, size: 36)),
          const SizedBox(height: 16),
          Text(guest ? 'Guest account' : (email ?? 'Signed in'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            guest
                ? 'Your quizzes are saved to this device\'s guest account.'
                : 'Your quizzes are saved to your account.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          CustomButton(
            label: 'Sign out',
            icon: Icons.logout,
            outlined: true,
            onPressed: () => _run(FirebaseService.instance.signOut),
          ),
        ],
      ),
    );
  }

  Widget _form(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      shrinkWrap: true,
      children: [
        Text(
          _register ? 'Create account' : 'Welcome back',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        const Text('Sign in to save your quiz history.'),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                validator: Validators.password,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        CustomButton(
          label: _register ? 'Create account' : 'Sign in',
          loading: _busy,
          onPressed: _submit,
        ),
        TextButton(
          onPressed: _busy ? null : () => setState(() => _register = !_register),
          child: Text(_register
              ? 'I already have an account'
              : 'New here? Create an account'),
        ),
        const Divider(height: 32),
        CustomButton(
          label: 'Continue as guest',
          icon: Icons.person_outline,
          outlined: true,
          onPressed: _busy ? null : () => _run(FirebaseService.instance.signInAsGuest),
        ),
      ],
    );
  }
}
