import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/zona_service.dart';
import 'reveal_sheet.dart';

/// Incoming requests. Each shows only the sender's photo; the receiver decides
/// whether to accept (and what to reveal), decline, or report.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  late Future<List<ConnectionRequest>> _future;

  @override
  void initState() {
    super.initState();
    _future = ZonaService.instance.incomingRequests();
  }

  void _reload() =>
      setState(() => _future = ZonaService.instance.incomingRequests());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ConnectionRequest>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final requests = snap.data ?? [];
        if (requests.isEmpty) {
          return const Center(child: Text('No new requests.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (context, i) {
            final r = requests[i];
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: const Text('Someone wants to connect'),
              subtitle: const Text('Tap to view their photo and decide.'),
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    onPressed: () => _accept(r),
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    onPressed: () => _decline(r),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _accept(ConnectionRequest r) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RevealSheet(request: r),
    );
    if (result == true) _reload();
  }

  Future<void> _decline(ConnectionRequest r) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline request?'),
        content: const Text('They will not be notified or shown your details.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await ZonaService.instance.reportUser(
                reportedId: r.senderId,
                requestId: r.id,
                reason: 'declined + reported',
              );
              await ZonaService.instance.declineRequest(r.id);
              if (ctx.mounted) Navigator.pop(ctx);
              _reload();
            },
            child: const Text('Decline & report'),
          ),
          FilledButton(
            onPressed: () async {
              await ZonaService.instance.declineRequest(r.id);
              if (ctx.mounted) Navigator.pop(ctx);
              _reload();
            },
            child: const Text('Decline'),
          ),
        ],
      ),
    );
  }
}
