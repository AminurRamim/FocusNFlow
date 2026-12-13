import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'groups_tab.dart';
import 'plan_tab.dart';
import 'rooms_tab.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('FocusNFlow'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
              onPressed: () => FirebaseService.instance.signOut(),
            ),
          ],
          bottom: const TabBar(
            tabs: [Tab(text: 'Rooms'), Tab(text: 'Groups'), Tab(text: 'Plan')],
          ),
        ),
        body: const TabBarView(
          children: [RoomsTab(), GroupsTab(), PlanTab()],
        ),
      ),
    );
  }
}
