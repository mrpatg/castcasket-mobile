import 'package:app_core/app_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../widgets/site.dart';
import 'google_account_picker.dart';
import 'session.dart';

/// Google, or email + password, sign in and sign up. Opens Home once the
/// session has a user.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.startOnSignUp = false});

  final bool startOnSignUp;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _signUp = widget.startOnSignUp;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final session = ref.read(sessionProvider.notifier);
    await _run(
      () => _signUp
          ? session.signUp(
              _name.text.trim(),
              _email.text.trim(),
              _password.text,
            )
          : session.signIn(_email.text.trim(), _password.text),
      describe: (e) =>
          e.isUnauthorized ? 'Wrong email or password.' : e.message,
    );
  }

  Future<void> _google() => _run(
    ref.read(sessionProvider.notifier).signInWithGoogle,
    describe: (e) => switch (e) {
      // The server only joins Google to an existing account whose email is
      // confirmed; otherwise someone could sign up with your address first.
      ApiException(code: 'OAUTH_LINK_ERROR') =>
        'You already have an account with this email, but the email is not '
            'confirmed yet. Sign in with your password, or open the link in '
            'your confirmation email and try again.',
      ApiException(isUnauthorized: true) =>
        "Google sign-in didn't work. Please try again, or use your email "
            'and password.',
      _ => e.message,
    },
  );

  Future<void> _run(
    Future<void> Function() signIn, {
    required String Function(ApiException) describe,
  }) async {
    // Signing in replaces this screen, so its context may be gone afterwards.
    final router = GoRouter.of(context);
    final session = ref.read(sessionProvider.notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await signIn();
      // Still signed out if the Google account picker was closed.
      if (session.isSignedIn) router.go('/');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = describe(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 14),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    );
    return Scaffold(
      appBar: const SiteAppBar(),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _signUp ? 'Create an account' : 'Sign in',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Save favorites and build shareable lineups of up '
                          'to 20 cast members.',
                          style: TextStyle(color: c.muted, height: 1.4),
                        ),
                        const SizedBox(height: 4),
                        if (ref.watch(googleAccountPickerProvider) != null) ...[
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _google,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 46),
                            ),
                            icon: Image.asset(
                              'assets/brand/google_g.png',
                              width: 20,
                              height: 20,
                            ),
                            label: const Text('Continue with Google'),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  'or with email',
                                  style: TextStyle(
                                    color: c.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                        ],
                        if (_signUp) ...[
                          label('Name'),
                          TextFormField(
                            controller: _name,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter your name'
                                : null,
                          ),
                        ],
                        label('Email'),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: (v) => (v == null || !v.contains('@'))
                              ? 'Enter a valid email'
                              : null,
                        ),
                        label('Password'),
                        TextFormField(
                          controller: _password,
                          obscureText: true,
                          autofillHints: [
                            _signUp
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          onFieldSubmitted: (_) => _submit(),
                          validator: (v) => (v == null || v.length < 8)
                              ? 'At least 8 characters'
                              : null,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 46),
                          ),
                          child: _busy
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: c.onPrimary,
                                  ),
                                )
                              : Text(_signUp ? 'Create account' : 'Sign in'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _signUp = !_signUp;
                                  _error = null;
                                }),
                          child: Text(
                            _signUp
                                ? 'Already have an account? Sign in'
                                : 'New here? Create an account',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.push('/account/about'),
                child: const Text('About, privacy and terms'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
