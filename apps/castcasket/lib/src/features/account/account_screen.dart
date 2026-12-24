import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/login_screen.dart';
import '../../widgets/site.dart';
import '../auth/session.dart';

/// Account tab: sign in / sign up when signed out, profile and settings when
/// signed in.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key, this.startOnSignUp = false});

  final bool startOnSignUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).value;
    if (user == null) {
      // Key forces a fresh form when the sign-up/sign-in mode is requested.
      return LoginScreen(
        key: ValueKey(startOnSignUp),
        startOnSignUp: startOnSignUp,
      );
    }
    return Scaffold(
      appBar: const SiteAppBar(),
      body: ListView(
        children: [
          ListTile(
            leading: CircleAvatar(
              child: Text(user.name.isEmpty ? '?' : user.name[0].toUpperCase()),
            ),
            title: Text(user.name),
            subtitle: Text(user.email),
          ),
          if (!user.emailVerified)
            const ListTile(
              leading: Icon(Icons.mark_email_unread_outlined),
              title: Text('Confirm your email'),
              subtitle: Text('Check your inbox to turn on death alerts.'),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About, privacy and terms'),
            onTap: () => context.push('/account/about'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => ref.read(sessionProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }
}
