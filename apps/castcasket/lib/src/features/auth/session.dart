import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import 'google_account_picker.dart';

/// The signed-in user, or null when signed out. While this is loading the
/// app shows the splash screen.
final sessionProvider = AsyncNotifierProvider<SessionController, AuthUser?>(
  SessionController.new,
);

class SessionController extends AsyncNotifier<AuthUser?> {
  TokenStore get _tokens => ref.read(tokenStoreProvider);
  CastCasketApi get _api => ref.read(apiProvider);

  bool get isSignedIn => state.value != null;

  @override
  Future<AuthUser?> build() async {
    final token = await _tokens.read();
    if (token == null || token.isEmpty) return null;
    try {
      return await guardApi(_api.currentUser);
    } on ApiException catch (e) {
      if (e.isUnauthorized) return null;
      // Offline or server trouble: keep the token, treat as signed out for
      // now so the app still opens.
      return null;
    }
  }

  Future<void> signIn(String email, String password) async {
    final result = await guardApi(
      () => _api.signIn(email: email, password: password),
    );
    await _save(result);
  }

  Future<void> signUp(String name, String email, String password) async {
    final result = await guardApi(
      () => _api.signUp(name: name, email: email, password: password),
    );
    await _save(result);
  }

  /// Opens the phone's account picker. Does nothing if it is closed without
  /// picking an account.
  Future<void> signInWithGoogle() async {
    final idToken = await ref.read(googleAccountPickerProvider)?.pickAccount();
    if (idToken == null) return;
    await _save(await guardApi(() => _api.signInWithGoogle(idToken)));
  }

  Future<void> signOut() async {
    try {
      await guardApi(_api.signOut);
    } on ApiException {
      // Sign out locally even if the server call fails.
    }
    await _tokens.clear();
    state = const AsyncData(null);
    try {
      await ref.read(googleAccountPickerProvider)?.signOut();
    } on Exception {
      // Only makes the phone forget the last picked account.
    }
  }

  Future<void> _save(AuthResult result) async {
    if (result.token.isNotEmpty) await _tokens.write(result.token);
    state = AsyncData(result.user);
  }
}
