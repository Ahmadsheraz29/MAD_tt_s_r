import 'dart:ui';
import 'package:flutter/material.dart';
import '../shared.dart';
import 'home_features.dart';
import 'paste_text_screen.dart';
import 'upload_document_screen.dart';
import 'audio_player_screen.dart';
import 'voices_screen.dart';
import 'library_screen.dart';
import 'notification_screens.dart';

// SCREEN 3: Home
class ReadingItem {
  final String title;
  final String info;
  final IconData icon;
  const ReadingItem(this.title, this.info, this.icon);
}

class HomeScreen extends StatefulWidget {
  final String userName;
  const HomeScreen({super.key, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    TtsService.init(); // warm up the speech engine
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what is coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.userName.isEmpty ? 'User' : widget.userName;
    return Scaffold(
      body: GlassBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_greeting, $name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: kIndigo),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'what would you like to listen today?',
                              style: TextStyle(fontSize: 12, color: kMuted),
                            ),
                          ],
                        ),
                      ),
                      GlassCard(
                        padding: const EdgeInsets.all(8),
                        radius: 30,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const NotificationsScreen()),
                        ),
                        child: const Icon(Icons.notifications,
                            size: 22, color: kInk),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: GlassCard(
                          tint: kPurple,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const PasteTextScreen()),
                          ),
                          child: const SizedBox(
                            height: 100,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.content_paste_rounded,
                                    size: 26, color: kNavy),
                                Spacer(),
                                Text('Paste Text',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white)),
                                SizedBox(height: 2),
                                Text('Read clipboard\nInstantly',
                                    style: TextStyle(
                                        fontSize: 10, color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: GlassCard(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const UploadDocumentScreen()),
                          ),
                          child: const SizedBox(
                            height: 100,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.upload_file_rounded,
                                    size: 26, color: kInk),
                                Spacer(),
                                Text('Upload File',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: kInk)),
                                SizedBox(height: 2),
                                Text('PDF,DOCx,TXT',
                                    style: TextStyle(
                                        fontSize: 10, color: kMuted)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Recent Readings',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: kIndigo)),
                  const SizedBox(height: 12),
                  const RecentReadingsList(),
                ],
              ),
            ),

            // Now playing bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  color: kNavy,
                  child: ListenableBuilder(
                    listenable: nowPlaying,
                    builder: (context, _) => Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: nowPlaying.hasTrack
                                ? () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                  const AudioPlayerScreen()),
                            )
                                : null,
                            child: Text(
                                nowPlaying.hasTrack
                                    ? nowPlaying.title
                                    : 'Nothing playing',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                          ),
                        ),
                        InkWell(
                          onTap: nowPlaying.toggle,
                          child: Icon(
                              nowPlaying.playing
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              size: 24,
                              color: Colors.white),
                        ),
                        const SizedBox(width: 14),
                        InkWell(
                          onTap: () => nowPlaying.skip(10),
                          child: const Icon(Icons.skip_next,
                              size: 24, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom navigation (rounded floating glass)
            Padding(
              padding: EdgeInsets.fromLTRB(
                  14, 0, 14, 10 + MediaQuery.of(context).padding.bottom),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: alpha(Colors.white, 0.7),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _navItem(0, Icons.home_rounded, 'Home'),
                        _navItem(1, Icons.mic_none_rounded, 'Voices'),
                        _navItem(2, Icons.menu_book_rounded, 'Library'),
                        _navItem(
                          -1,
                          _muted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          _muted ? 'Volume Off' : 'Volume On',
                          onTap: () => setState(() => _muted = !_muted),
                        ),
                        _navItem(3, Icons.person_outline_rounded, 'Profile'),
                      ],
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

  Widget _navItem(int index, IconData icon, String label,
      {VoidCallback? onTap}) {
    final selected = index == _tab;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap ??
              () {
            if (index == 1) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VoicesScreen()),
              );
              return;
            }
            if (index == 2) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LibraryScreen()),
              );
              return;
            }
            if (index == 3) {
              openProfile(context);
              return;
            }
            setState(() => _tab = index);
          },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? kIndigo : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon,
                  size: 24, color: selected ? Colors.white : kInk),
            ),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? kIndigo : kInk)),
          ],
        ),
      ),
    );
  }
}