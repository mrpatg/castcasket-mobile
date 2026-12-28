import 'package:app_core/app_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../providers.dart';

/// The phone's Google account picker, or null where "Continue with Google"
/// can't be offered. Android only for now: iOS needs its own OAuth client.
final googleAccountPickerProvider = Provider<GoogleAccountPicker?>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.googleServerClientId.isEmpty) return null;
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  return DeviceGoogleAccountPicker(
    serverClientId: config.googleServerClientId,
    showDetails: config.isDev,
  );
});

abstract interface class GoogleAccountPicker {
  /// Shows the account picker and returns an ID token for the picked account,
  /// or null if the person closed it. Throws [ApiException] otherwise.
  Future<String?> pickAccount();

  /// Forgets the picked account on this phone.
  Future<void> signOut();
}

class DeviceGoogleAccountPicker implements GoogleAccountPicker {
  DeviceGoogleAccountPicker({
    required this.serverClientId,
    this.showDetails = false,
    GoogleSignIn? google,
  }) : _google = google ?? GoogleSignIn.instance;

  /// The website's *Web* OAuth client ID: the token is issued for the server,
  /// which rejects tokens made out to any other client.
  final String serverClientId;

  /// Adds Google's own error text to messages (dev builds).
  final bool showDetails;
  final GoogleSignIn _google;

  late final Future<void> _ready = _google.initialize(
    serverClientId: serverClientId,
  );

  @override
  Future<String?> pickAccount() async {
    try {
      await _ready;
      final token = (await _google.authenticate()).authentication.idToken;
      if (token == null) throw _failure('no ID token');
      return token;
    } on GoogleSignInException catch (e) {
      if (_closedByPerson(e)) return null;
      throw _failure('${e.code.name}: ${e.description}', e);
    } on PlatformException catch (e) {
      throw _failure('${e.code}: ${e.message}', e);
    }
  }

  @override
  Future<void> signOut() async {
    await _ready;
    await _google.signOut();
  }

  /// Android also reports a wrong package name, signing key or client ID as
  /// "canceled", with this text. Saying nothing then would look like a dead
  /// button.
  static bool _closedByPerson(GoogleSignInException e) =>
      e.code == GoogleSignInExceptionCode.canceled &&
      !(e.description ?? '').toLowerCase().contains('reauth failed');

  ApiException _failure(String details, [Object? cause]) {
    debugPrint('Google sign-in failed: $details');
    const message =
        "Google sign-in didn't work. Please try again, or use your email "
        'and password.';
    return ApiException(
      showDetails ? '$message\n($details)' : message,
      cause: cause,
    );
  }
}
