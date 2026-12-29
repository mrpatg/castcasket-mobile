import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/login_screen.dart';
import '../../widgets/site.dart';
import '../auth/session.dart';
import 'my_stats.dart';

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
    final tally = ref.watch(myTallyProvider).value;
    return Scaffold(
      appBar: const SiteAppBar(),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myTallyProvider.future),
        child: ListView(
          children: [
            ListTile(
              leading: UserAvatar(user: user),
              title: Text(user.name),
              subtitle: Text(user.email),
            ),
            if (tally != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: TallyCard(tally: tally),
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
      ),
    );
  }
}
