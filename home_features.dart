import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../shared.dart';
import 'audio_player_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart' show ProfileScreen;

SupabaseClient get _db => Supabase.instance.client;

// ---------- PROFILE ----------

Future<void> openProfile(BuildContext context) async {
  final user = _db.auth.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Please login first')));
    return;
  }
  final data = user.userMetadata ?? {};

  String? photoUrl;
  final path = data['avatar_path'] as String?;
  if (path != null) {
    try {
      photoUrl =
      await _db.storage.from('user_uploads').createSignedUrl(path, 3600);
    } catch (_) {
      // Photo load na ho to default icon dikhega
    }
  }
  if (!context.mounted) return;

  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (screen) => ProfileScreen(
        firstName: (data['first_name'] ?? '') as String,
        lastName: (data['last_name'] ?? '') as String,
        email: user.email ?? '',
        photoUrl: photoUrl,
        onSave: (first, last, File? photo) async {
          final changes = <String, dynamic>{
            'first_name': first,
            'last_name': last,
          };
          if (photo != null) {
            final avatar = '${user.id}/avatar.jpg';
            await _db.storage.from('user_uploads').upload(
              avatar,
              photo,
              fileOptions: const FileOptions(
                  contentType: 'image/jpeg', upsert: true),
            );
            changes['avatar_path'] = avatar;
          }
          await _db.auth.updateUser(UserAttributes(data: changes));
        },
        onLogout: () async {
          await nowPlaying.pause();
          try {
            await _db.auth.signOut();
          } catch (_) {
            // Internet na ho to bhi login page par jayein
          }
          recentReadings.value = [];
          if (screen.mounted) {
            // Saari purani screens hata kar login page
            Navigator.of(screen).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => LoginScreen()),
                  (route) => false,
            );
          }
        },
      ),
    ),
  );
}

// ---------- RECENT READINGS ----------

final recentReadings = ValueNotifier<List<Map<String, dynamic>>>([]);

String get _key => 'recent_${_db.auth.currentUser?.id ?? 'guest'}';

Future<void> loadRecentReadings() async {
  final prefs = await SharedPreferences.getInstance();
  recentReadings.value = (prefs.getStringList(_key) ?? [])
      .map((s) => jsonDecode(s) as Map<String, dynamic>)
      .toList();
}

Future<void> addRecentReading(String title, String text) async {
  await loadRecentReadings();
  final list = [
    {'title': title, 'text': text, 'time': DateTime.now().toIso8601String()},
    ...recentReadings.value.where((r) => r['title'] != title),
  ].take(10).toList();

  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_key, list.map(jsonEncode).toList());
  recentReadings.value = list;
}

class RecentReadingsList extends StatefulWidget {
  const RecentReadingsList({super.key});

  @override
  State<RecentReadingsList> createState() => _RecentReadingsListState();
}

class _RecentReadingsListState extends State<RecentReadingsList> {
  @override
  void initState() {
    super.initState();
    loadRecentReadings();
  }

  String _ago(String iso) {
    final d = DateTime.now().difference(DateTime.parse(iso));
    if (d.inMinutes < 1) return 'Just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} hr ago';
    return '${d.inDays} days ago';
  }

  void _play(String title, String text) {
    addRecentReading(title, text);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AudioPlayerScreen(title: title, text: text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: recentReadings,
      builder: (context, list, _) {
        if (list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('No readings yet. Upload a file to start.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kMuted)),
          );
        }
        return Column(
          children: [
            for (final r in list.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 16,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined,
                          size: 30, color: kInk),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r['title'] as String,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, color: kInk)),
                            Text(_ago(r['time'] as String),
                                style: const TextStyle(
                                    fontSize: 11, color: kMuted)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.play_arrow, color: kInk),
                        onPressed: () =>
                            _play(r['title'] as String, r['text'] as String),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}