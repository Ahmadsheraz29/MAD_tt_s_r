import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

const kPrimary = Color(0xFF2E2E96);
const kTitle = Color(0xFF1F1F8F);
const kMuted = Color(0xFF6E7191);

class ProfileScreen extends StatefulWidget {
  // Logged in user ka data yahan pass karein
  final String firstName;
  final String lastName;
  final String email;
  final String? photoUrl;
  final Future<void> Function(String first, String last, File? photo)? onSave;
  final VoidCallback? onLogout;

  const ProfileScreen({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.photoUrl,
    this.onSave,
    this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _first = TextEditingController(text: widget.firstName);
  late final _last = TextEditingController(text: widget.lastName);
  late final _email = TextEditingController(text: widget.email);
  File? _image;
  bool _saving = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await ImagePicker()
          .pickImage(source: source, maxWidth: 800, imageQuality: 80);
      if (file != null && mounted) setState(() => _image = File(file.path));
    } catch (_) {
      _message('Photo select nahi ho saki. Permission check karein.');
    }
  }

  void _showPicker() {
    showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, label, source) in [
              (Icons.photo_library, 'Choose from gallery', ImageSource.gallery),
              (Icons.photo_camera, 'Take a photo', ImageSource.camera),
            ])
              ListTile(
                leading: Icon(icon, color: kPrimary),
                title: Text(label),
                onTap: () {
                  Navigator.pop(sheet);
                  _pick(source);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save() async {
    if (_first.text.trim().isEmpty) {
      _message('First name likhein');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave
          ?.call(_first.text.trim(), _last.text.trim(), _image);
      _message('Profile saved');
    } catch (_) {
      _message('Profile save nahi hui. Dobara try karein.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _circle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );

  Widget _field(TextEditingController c, String label, {bool readOnly = false}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Colors.white),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        readOnly: readOnly,
        style: TextStyle(color: readOnly ? kMuted : Colors.black87),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: kMuted),
          filled: true,
          fillColor: Colors.white.withOpacity(0.5),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          enabledBorder: border,
          focusedBorder: border.copyWith(
              borderSide: const BorderSide(color: kPrimary, width: 1.5)),
        ),
      ),
    );
  }

  Widget _avatar() {
    ImageProvider? photo;
    if (_image != null) {
      photo = FileImage(_image!);
    } else if (widget.photoUrl != null && widget.photoUrl!.isNotEmpty) {
      photo = NetworkImage(widget.photoUrl!);
    }
    return GestureDetector(
      onTap: _showPicker,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: const Color(0xFFD9DAF7),
            backgroundImage: photo,
            child: photo == null
                ? const Icon(Icons.person, size: 60, color: kPrimary)
                : null,
          ),
          const Positioned(
            right: 0,
            bottom: 0,
            child: CircleAvatar(
              radius: 18,
              backgroundColor: kPrimary,
              child: Icon(Icons.camera_alt, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE9ECFA), Color(0xFFF4F6FD), Color(0xFFDADDF7)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
                top: -110,
                left: -90,
                child: _circle(250, const Color(0xFFC0C2F2))),
            Positioned(
                top: 230,
                right: -150,
                child: _circle(230, const Color(0xFFC6D2FA))),
            Positioned(
                bottom: -140,
                left: -60,
                child: _circle(260, const Color(0xFFAFB1DC))),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: Colors.white70),
                        ),
                        child: Column(
                          children: [
                            _avatar(),
                            const SizedBox(height: 14),
                            const Text(
                              'My profile',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: kTitle,
                              ),
                            ),
                            const SizedBox(height: 22),
                            _field(_email, 'Email', readOnly: true),
                            _field(_first, 'First name'),
                            _field(_last, 'Last name'),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: 200,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _saving ? null : _save,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kPrimary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16)),
                                ),
                                child: _saving
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Text(
                                        'Save changes',
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: widget.onLogout,
                              child: const Text(
                                'Logout',
                                style: TextStyle(
                                    color: kTitle,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
