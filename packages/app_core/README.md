# app_core

Reusable, app-agnostic foundation. See `lib/app_core.dart` for exports.

- `AppConfig`: build-time config from `--dart-define-from-file`
- `createHttpClient`: Dio with timeouts, JSON defaults, auth, logging
- `AuthInterceptor` + `TokenStore` (`SecureTokenStore`, `InMemoryTokenStore`)
- `ApiException`: one error type for the UI
- `AppTheme`: Material 3 light/dark from one seed colour
- `AsyncView` / `ErrorView`: loading, error, retry for Riverpod `AsyncValue`
