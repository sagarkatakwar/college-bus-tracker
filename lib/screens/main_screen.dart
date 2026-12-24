import 'package:flutter/material.dart';

import '../config.dart';
import '../services/bus_tracker.dart';
import '../tabs/about_tab.dart';
import '../tabs/ask_tab.dart';
import '../tabs/bus_tab.dart';
import '../tabs/contacts_tab.dart';
import '../tabs/route_tab.dart';
import '../tabs/track_tab.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, this.tracker});

  /// Tests pass their own tracker. The app makes one.
  final BusTracker? tracker;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late final BusTracker _tracker = widget.tracker ?? BusTracker();
  int _index = 0;

  static const _titles = ['Track bus', 'Route', 'Ask', 'Bus and driver', 'Contacts', 'About'];

  @override
  void dispose() {
    _tracker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: Column(
        children: [
          if (demoMode)
            Container(
              width: double.infinity,
              color: const Color(0xFFFFE082),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: const Text(
                demoNotice,
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF3E2C00), fontSize: 13),
              ),
            ),
          Expanded(
            // Keeps every tab alive, so the chat and map position are not lost.
            child: IndexedStack(
              index: _index,
              children: [
                TrackTab(tracker: _tracker),
                RouteTab(tracker: _tracker),
                AskTab(tracker: _tracker),
                const BusTab(),
                const ContactsTab(),
                const AboutTab(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Track'),
          NavigationDestination(icon: Icon(Icons.route), label: 'Route'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Ask'),
          NavigationDestination(icon: Icon(Icons.directions_bus_outlined), selectedIcon: Icon(Icons.directions_bus), label: 'Bus'),
          NavigationDestination(icon: Icon(Icons.phone_outlined), selectedIcon: Icon(Icons.phone), label: 'Contacts'),
          NavigationDestination(icon: Icon(Icons.info_outline), selectedIcon: Icon(Icons.info), label: 'About'),
        ],
      ),
    );
  }
}
