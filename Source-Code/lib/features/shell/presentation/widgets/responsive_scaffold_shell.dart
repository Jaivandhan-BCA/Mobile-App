import 'package:caresync/app/router/app_routes.dart';
import 'package:caresync/features/shell/presentation/providers/shell_providers.dart';
import 'package:caresync/features/shell/presentation/widgets/recipient_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Destination metadata for the 5 primary CareSync navigation tabs.
class ShellDestination {
  const ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const List<ShellDestination> careSyncDestinations = [
  ShellDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  ShellDestination(
    label: 'Tasks',
    icon: Icons.check_circle_outline,
    selectedIcon: Icons.check_circle,
  ),
  ShellDestination(
    label: 'Handover',
    icon: Icons.swap_horiz_outlined,
    selectedIcon: Icons.swap_horiz,
  ),
  ShellDestination(
    label: 'Notes',
    icon: Icons.note_alt_outlined,
    selectedIcon: Icons.note_alt,
  ),
  ShellDestination(
    label: 'More',
    icon: Icons.menu_outlined,
    selectedIcon: Icons.menu,
  ),
];

/// Responsive application shell adapting between bottom [NavigationBar] on
/// mobile (`< 600px`) and [NavigationRail] on tablet/desktop (`>= 600px`).
class ResponsiveScaffoldShell extends ConsumerWidget {
  const ResponsiveScaffoldShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const double _mediumBreakpoint = 600;
  static const double _expandedBreakpoint = 1024;

  void _onSelectIndex(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isRail = width >= _mediumBreakpoint;
    final isExtendedRail = width >= _expandedBreakpoint;
    final currentTitle =
        careSyncDestinations[navigationShell.currentIndex].label;

    return Scaffold(
      appBar: AppBar(
        title: Text(currentTitle),
        actions: [
          const RecipientSelectorButton(),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoutes.notificationsPath),
            icon: Badge.count(
              count: unreadCount,
              isLabelVisible: unreadCount > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isRail
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onSelectIndex,
                  extended: isExtendedRail,
                  labelType: isExtendedRail
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: [
                    for (final item in careSyncDestinations)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: navigationShell),
              ],
            )
          : navigationShell,
      bottomNavigationBar: isRail
          ? null
          : NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onSelectIndex,
              destinations: [
                for (final item in careSyncDestinations)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: item.label,
                  ),
              ],
            ),
    );
  }
}
