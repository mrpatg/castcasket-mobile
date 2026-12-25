import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers.dart';

/// GitHub repo ("owner/name") whose releases are checked for newer builds.
///
/// Only the release workflow sets this, so local builds never prompt. Leave it
/// unset for Play Store builds: Play doesn't allow updating from elsewhere.
const _updateRepo = String.fromEnvironment('UPDATE_REPO');

/// How long "Not now" hides the prompt, however many builds come out.
const updateSnooze = Duration(days: 7);

const _snoozedAtKey = 'update_snoozed_at';

/// A build newer than the installed one.
class AppUpdate {
  const AppUpdate({required this.build, required this.apkUrl});

  final int build;
  final Uri apkUrl;
}

final updateRepoProvider = Provider<String>((ref) => _updateRepo);

final installedBuildProvider = FutureProvider<int>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return int.parse(info.buildNumber);
});

/// Talks to GitHub, so it is separate from the API client, which sends the
/// user's session token.
final updateHttpClientProvider = Provider<Dio>(
  (ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  ),
);

/// The update to offer, or null. Checked once per app start.
final appUpdateProvider = AsyncNotifierProvider<AppUpdateNotifier, AppUpdate?>(
  AppUpdateNotifier.new,
);

class AppUpdateNotifier extends AsyncNotifier<AppUpdate?> {
  @override
  Future<AppUpdate?> build() async {
    final repo = ref.watch(updateRepoProvider);
    if (repo.isEmpty) return null;
    final env = ref.watch(appConfigProvider).env;
    final dio = ref.watch(updateHttpClientProvider);
    try {
      if (await _snoozed()) return null;
      final installed = await ref.read(installedBuildProvider.future);
      // Not /releases/latest: that skips prereleases, which these all are.
      final response = await dio.get<List<dynamic>>(
        'https://api.github.com/repos/$repo/releases',
        queryParameters: {'per_page': 10},
      );
      return newestUpdate(response.data!, installed: installed, env: env);
    } catch (_) {
      // Offline, rate limited or an unexpected reply: try again next start.
      return null;
    }
  }

  /// "Not now": hides the prompt for [updateSnooze].
  Future<void> snooze() async {
    state = const AsyncData(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozedAtKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<bool> _snoozed() async {
    final prefs = await SharedPreferences.getInstance();
    final at = prefs.getInt(_snoozedAtKey);
    if (at == null) return false;
    final since = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(at),
    );
    // Negative if the clock was moved back; don't stay hidden for that.
    return !since.isNegative && since < updateSnooze;
  }
}

final _buildTag = RegExp(r'-build\.(\d+)$');

/// The highest build in a GitHub releases reply that is newer than [installed]
/// and has an APK for [env] ("prod" or "dev"). Tags and file names are set in
/// .github/workflows/release.yml.
AppUpdate? newestUpdate(
  List<dynamic> releases, {
  required int installed,
  required String env,
}) {
  AppUpdate? newest;
  for (final release in releases.cast<Map<String, dynamic>>()) {
    final match = _buildTag.firstMatch(release['tag_name'] as String);
    if (match == null) continue;
    final build = int.parse(match[1]!);
    if (build <= (newest?.build ?? installed)) continue;
    for (final asset
        in (release['assets'] as List).cast<Map<String, dynamic>>()) {
      final name = asset['name'] as String;
      if (name.startsWith('castcasket-$env-') && name.endsWith('.apk')) {
        newest = AppUpdate(
          build: build,
          apkUrl: Uri.parse(asset['browser_download_url'] as String),
        );
      }
    }
  }
  return newest;
}
