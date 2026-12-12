import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';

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
      bottomNavigationBar: NavigationBar(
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
    );
  }
}

/// The logo on its brand background, a little larger than the other icons.
class _Logo extends StatelessWidget {
  const _Logo({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Brand.background,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: Image.asset(Brand.logoAsset),
    );
  }
}
