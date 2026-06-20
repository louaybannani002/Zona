import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/zona_service.dart';

/// First-run setup: name, gender, photo. The photo is the only thing strangers
/// will see in discovery, so it's required.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _name = TextEditingController();
  String _gender = 'male';
  String? _photoUrl;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set up your profile')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            Center(
              child: GestureDetector(
                onTap: _pickPhoto,
                child: CircleAvatar(
                  radius: 60,
                  backgroundImage:
                      _photoUrl != null ? NetworkImage(_photoUrl!) : null,
                  child: _photoUrl == null
                      ? const Icon(Icons.add_a_photo, size: 36)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text('Tap to add a photo (required)',
                  style: TextStyle(color: Colors.grey)),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Your name',
                helperText: 'Hidden from others until you choose to reveal it.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text('I am'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'male', label: Text('Male')),
                ButtonSegment(value: 'female', label: Text('Female')),
                ButtonSegment(value: 'other', label: Text('Other')),
              ],
              selected: {_gender},
              onSelectionChanged: (s) => setState(() => _gender = s.first),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const CircularProgressIndicator()
                  : const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker()
        .pickImage(source: ImageSource.camera, imageQuality: 80);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final url = await ZonaService.instance.uploadPhoto(bytes);
    if (mounted) setState(() => _photoUrl = url);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _photoUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a name and photo.')),
      );
      return;
    }
    setState(() => _saving = true);
    await ZonaService.instance.upsertProfile(
      displayName: _name.text.trim(),
      gender: _gender,
    );
    await ZonaService.instance.updateMyLocation();
    if (mounted) {
      // AuthGate will re-evaluate and route to HomeScreen.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const _Bounce()),
      );
    }
  }
}

/// Tiny helper that pops back so AuthGate's FutureBuilder re-runs.
class _Bounce extends StatelessWidget {
  const _Bounce();
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).pop();
    });
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
