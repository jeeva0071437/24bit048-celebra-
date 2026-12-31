import 'package:material_ui/material_ui.dart';

/// Persistent five-tab bottom navigation destinations for Celebra.
abstract final class AppTabs {
  static const int home = 0;
  static const int add = 1;
  static const int birthdays = 2;
  static const int events = 3;
  static const int settings = 4;

  static const List<NavigationDestination> destinations =
      <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.cake_outlined),
      selectedIcon: Icon(Icons.cake),
      label: 'Add',
    ),
    NavigationDestination(
      icon: Icon(Icons.people_outline),
      selectedIcon: Icon(Icons.people),
      label: 'Birthdays',
    ),
    NavigationDestination(
      icon: Icon(Icons.event_note_outlined),
      selectedIcon: Icon(Icons.event_note),
      label: 'Events',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Settings',
    ),
  ];
}
