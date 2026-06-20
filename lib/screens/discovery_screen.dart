import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/zona_service.dart';

/// Photo-only grid of nearby people. No names, no socials — by design.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  late Future<List<NearbyUser>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<NearbyUser>> _load() async {
    await ZonaService.instance.updateMyLocation();
    return ZonaService.instance.discoverNearby();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<NearbyUser>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _Message('Could not load nearby people.\n${snap.error}');
          }
          final users = snap.data ?? [];
          if (users.isEmpty) {
            return const _Message('No one nearby yet.\nPull down to refresh.');
          }
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.74,
            ),
            itemCount: users.length,
            itemBuilder: (context, i) => _NearbyCard(user: users[i]),
          );
        },
      ),
    );
  }
}

class _NearbyCard extends StatelessWidget {
  final NearbyUser user;
  const _NearbyCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (user.photoUrl != null)
            CachedNetworkImage(
              imageUrl: user.photoUrl!,
              fit: BoxFit.cover,
              placeholder: (_, __) =>
                  const ColoredBox(color: Color(0xFFEDEDED)),
            )
          else
            const ColoredBox(color: Color(0xFFEDEDED)),
          // gradient + info
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87],
                ),
              ),
              child: Row(
                children: [
                  if (user.photoVerified)
                    const Icon(Icons.verified, color: Colors.white, size: 16),
                  if (user.photoVerified) const SizedBox(width: 4),
                  Text(user.distanceLabel,
                      style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
          // tap to send request
          Positioned(
            top: 8,
            right: 8,
            child: FloatingActionButton.small(
              heroTag: user.id,
              onPressed: () => _sendRequest(context),
              child: const Icon(Icons.waving_hand),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendRequest(BuildContext context) async {
    try {
      await ZonaService.instance.sendRequest(user.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request sent. They decide what to share.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send request: $e')),
        );
      }
    }
  }
}

class _Message extends StatelessWidget {
  final String text;
  const _Message(this.text);
  @override
  Widget build(BuildContext context) => ListView(
        children: [
          const SizedBox(height: 120),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(text, textAlign: TextAlign.center),
            ),
          ),
        ],
      );
}
