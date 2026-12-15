import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../home/home_screen.dart';
import '../notifications/notifications_screen.dart';
import '../planner/agenda_screen.dart';
import '../planner/tasks_screen.dart';
import 'nova_scope.dart';

/// Navigation principale : quatre destinations dans la barre du bas.
/// Le menu de l'accueil ne reprend aucune d'entre elles (voir HomeScreen).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  var _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Retour dans l'app : le jour a peut-être changé, l'accès Android aussi.
      final store = NovaScope.read(context);
      store.refreshClock();
      store.refreshNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          AgendaScreen(),
          TasksScreen(),
          NotificationsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: Copy.navHome,
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: Copy.agendaTile,
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: Copy.tasksTile,
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: Copy.navNotifications,
          ),
        ],
      ),
    );
  }
}
