import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../services/zona_service.dart';

/// The consent screen — the heart of Zona's safety model.
///
/// When accepting a request, the receiver chooses, independently:
///   • whether to reveal their NAME
///   • which specific SOCIALS to share (each toggled on its own)
///   • whether to grant the GREEN CARD (open chat immediately)
///
/// Nothing is shared unless explicitly switched on here.
class RevealSheet extends StatefulWidget {
  final ConnectionRequest request;
  const RevealSheet({super.key, required this.request});

  @override
  State<RevealSheet> createState() => _RevealSheetState();
}

class _RevealSheetState extends State<RevealSheet> {
  bool _revealName = false;
  bool _greenCard = false;
  final Set<String> _selectedSocials = {};
  late Future<List<Social>> _socials;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _socials = ZonaService.instance.mySocials();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text('Choose what to share',
                  style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text(
                'You control exactly what they receive.',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 20),

            // Name
            SwitchListTile(
              value: _revealName,
              onChanged: (v) => setState(() => _revealName = v),
              title: const Text('Share my name'),
              secondary: const Icon(Icons.badge_outlined),
            ),

            // Socials
            const Padding(
              padding: EdgeInsets.only(left: 16, top: 8),
              child: Text('Share socials',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            FutureBuilder<List<Social>>(
              future: _socials,
              builder: (context, snap) {
                final socials = snap.data ?? [];
                if (socials.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No socials added yet. Add them in your profile.',
                        style: TextStyle(color: Colors.grey)),
                  );
                }
                return Column(
                  children: [
                    for (final s in socials)
                      CheckboxListTile(
                        value: _selectedSocials.contains(s.id),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _selectedSocials.add(s.id);
                          } else {
                            _selectedSocials.remove(s.id);
                          }
                        }),
                        title: Text(s.platform),
                        subtitle: Text(s.handle),
                      ),
                  ],
                );
              },
            ),

            const Divider(height: 32),

            // Green card
            SwitchListTile(
              value: _greenCard,
              onChanged: (v) => setState(() => _greenCard = v),
              activeColor: Colors.green,
              title: const Text('Give the green card 🟢'),
              subtitle: const Text('Open a chat with them right now'),
              secondary: const Icon(Icons.chat_bubble_outline),
            ),

            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: ZonaTheme.primary),
              onPressed: _saving ? null : _accept,
              child: _saving
                  ? const CircularProgressIndicator()
                  : const Text('Accept & share'),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _accept() async {
    setState(() => _saving = true);
    try {
      await ZonaService.instance.acceptRequest(
        request: widget.request,
        revealName: _revealName,
        socialIds: _selectedSocials.toList(),
        greenCard: _greenCard,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not accept: $e')),
        );
      }
    }
  }
}
