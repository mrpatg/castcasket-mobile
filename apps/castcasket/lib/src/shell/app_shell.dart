import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/site.dart';

/// Bottom navigation: Browse · Search · [logo] Home · Picks · Account.
/// Each tab keeps its own back stack (StatefulShellRoute).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// Branch order in the router. Home (logo) sits in the middle.
  static const homeIndex = 2;

  void _onTap(int index) {
    // Tapping the current tab again returns to that tab's root.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final homeSelected = shell.currentIndex == homeIndex;
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: SiteColors.of(context).border)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: _onTap,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Browse',
            ),
            const NavigationDestination(
              icon: Icon(Icons.search),
              label: 'Search',
            ),
            NavigationDestination(
              icon: _Logo(selected: homeSelected),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.format_list_numbered),
              label: 'Picks',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}

/// The logo tile, a little larger than the other icons, ringed when selected.
class _Logo extends StatelessWidget {
  const _Logo({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? c.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: const LogoMark(size: 34),
    );
  }
}
