import 'package:flutter/material.dart';

import '../room_discovery_screen.dart';
import '../services/firebase_service.dart';

class RoomsTab extends StatefulWidget {
  const RoomsTab({super.key});

  @override
  State<RoomsTab> createState() => _RoomsTabState();
}

class _RoomsTabState extends State<RoomsTab> {
  int _minCapacity = 1;
  String? _amenity;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Min seats:'),
              DropdownButton<int>(
                value: _minCapacity,
                items: const [1, 4, 6, 8]
                    .map((n) => DropdownMenuItem<int>(value: n, child: Text('$n')))
                    .toList(),
                onChanged: (v) => setState(() => _minCapacity = v ?? 1),
              ),
              const Text('Amenity:'),
              DropdownButton<String?>(
                value: _amenity,
                items: const <String?>[null, 'Whiteboard', 'Projector', 'Power outlets']
                    .map((a) => DropdownMenuItem<String?>(value: a, child: Text(a ?? 'Any')))
                    .toList(),
                onChanged: (v) => setState(() => _amenity = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<StudyRoom>>(
            stream: FirebaseService.instance.rooms(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Could not load rooms: ${snapshot.error}'));
              }
              return RoomDiscoveryView(
                isLoading: !snapshot.hasData,
                rooms: snapshot.data ?? const [],
                minCapacity: _minCapacity,
                requiredAmenity: _amenity,
                now: DateTime.now(),
              );
            },
          ),
        ),
      ],
    );
  }
}
