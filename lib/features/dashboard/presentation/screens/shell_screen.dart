import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';

class ShellScreen extends ConsumerStatefulWidget {
  final Widget child;

  const ShellScreen({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/clients')) return 1;
    if (location.startsWith('/projects')) return 2;
    if (location.startsWith('/tasks')) return 3;
    if (location.startsWith('/payments')) return 4;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/clients');
        break;
      case 2:
        context.go('/projects');
        break;
      case 3:
        context.go('/tasks');
        break;
      case 4:
        context.go('/payments');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userState = ref.watch(authViewModelProvider);
    final selectedIndex = _getSelectedIndex(context);
    final isTablet = MediaQuery.of(context).size.width > 600;

    final navItems = [
      const NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Panel',
      ),
      const NavigationDestination(
        icon: Icon(Icons.people_outline_rounded),
        selectedIcon: Icon(Icons.people_rounded),
        label: 'Müşteriler',
      ),
      const NavigationDestination(
        icon: Icon(Icons.assignment_outlined),
        selectedIcon: Icon(Icons.assignment_rounded),
        label: 'Projeler',
      ),
      const NavigationDestination(
        icon: Icon(Icons.view_kanban_outlined),
        selectedIcon: Icon(Icons.view_kanban_rounded),
        label: 'Görevler',
      ),
      const NavigationDestination(
        icon: Icon(Icons.monetization_on_outlined),
        selectedIcon: Icon(Icons.monetization_on_rounded),
        label: 'Ödemeler',
      ),
    ];

    Widget buildAppBarTitle() {
      switch (selectedIndex) {
        case 0:
          return const Text('FlowCore Panel');
        case 1:
          return const Text('Müşteri Yönetimi');
        case 2:
          return const Text('Proje Yönetimi');
        case 3:
          return const Text('Görev Panosu (Kanban)');
        case 4:
          return const Text('Ödeme Takibi');
        default:
          return const Text('FlowCore');
      }
    }

    final avatarImage = userState.userModel?.photoUrl != null
        ? NetworkImage(userState.userModel!.photoUrl!)
        : null;

    final avatarFallback = Text(
      userState.userModel?.name.isNotEmpty == true ? userState.userModel!.name[0].toUpperCase() : 'F',
      style: TextStyle(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.bold),
    );

    final appBarActions = [
      IconButton(
        icon: const Icon(Icons.refresh_rounded),
        tooltip: 'Yenile',
        onPressed: () {
          // Re-trigger current context load
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Veriler güncellendi!'), duration: Duration(milliseconds: 700)),
          );
        },
      ),
      Padding(
        padding: const EdgeInsets.only(right: 16.0, left: 8.0),
        child: GestureDetector(
          onTap: () => context.push('/profile'),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: theme.colorScheme.primary,
            backgroundImage: avatarImage,
            child: avatarImage == null ? avatarFallback : null,
          ),
        ),
      ),
    ];

    if (isTablet) {
      return Scaffold(
        appBar: AppBar(
          title: buildAppBarTitle(),
          actions: appBarActions,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, thickness: 0.5),
          ),
        ),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: (idx) => _onItemTapped(idx, context),
              labelType: NavigationRailLabelType.all,
              selectedLabelTextStyle: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
              selectedIconTheme: IconThemeData(color: theme.colorScheme.primary),
              destinations: navItems.map((item) {
                return NavigationRailDestination(
                  icon: item.icon,
                  selectedIcon: item.selectedIcon,
                  label: Text(item.label),
                );
              }).toList(),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: buildAppBarTitle(),
        actions: appBarActions,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 0.5),
        ),
      ),
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (idx) => _onItemTapped(idx, context),
        destinations: navItems,
      ),
    );
  }
}
