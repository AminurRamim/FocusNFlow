import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';

class GroupsTab extends StatefulWidget {
  const GroupsTab({super.key});

  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab> {
  final _name = TextEditingController();
  final _course = TextEditingController();
  final _capacity = TextEditingController(text: '8');
  final _joinId = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _name.dispose();
    _course.dispose();
    _capacity.dispose();
    _joinId.dispose();
    super.dispose();
  }

  Future<void> _guard(Future<String> Function() action) async {
    try {
      final msg = await action();
      if (mounted) setState(() => _message = msg);
    } catch (e) {
      if (mounted) setState(() => _message = 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Group name')),
              TextField(controller: _course, decoration: const InputDecoration(labelText: 'Course, e.g. CSC 4360')),
              TextField(
                controller: _capacity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Capacity (2 to 100)'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => _guard(() async {
                  final id = await FirebaseService.instance.createGroup(
                    name: _name.text.trim(),
                    course: _course.text.trim(),
                    capacity: int.tryParse(_capacity.text.trim()) ?? 0,
                  );
                  return 'Created. Share this group ID: $id';
                }),
                child: const Text('Create group'),
              ),
              const Divider(height: 24),
              TextField(controller: _joinId, decoration: const InputDecoration(labelText: 'Group ID to join')),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _guard(() async {
                  await FirebaseService.instance.joinGroup(_joinId.text.trim());
                  return 'Joined group.';
                }),
                child: const Text('Join group'),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_message!),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseService.instance.myGroups(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Could not load groups: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return const Center(child: Text('You have no groups yet.'));
              }
              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final doc = docs[i];
                  final data = doc.data();
                  final members = (data['members'] as List<dynamic>? ?? const []).length;
                  final name = data['name'] as String? ?? doc.id;
                  return ListTile(
                    title: Text(name),
                    subtitle: Text(
                      '${data['course'] ?? ''} • $members/${data['capacity'] ?? '?'} members\nID: ${doc.id}',
                    ),
                    isThreeLine: true,
                    trailing: TextButton(
                      onPressed: () => _guard(() async {
                        await FirebaseService.instance.leaveGroup(doc.id);
                        return 'Left $name.';
                      }),
                      child: const Text('Leave'),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
