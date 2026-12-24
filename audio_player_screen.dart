import 'dart:async';
import 'package:flutter/material.dart';
import '../shared.dart';

const _defaultTitle = 'Chapter 1: The Beginning';

// Poori app ka ek hi player: screen band hone par bhi chalta rehta hai
final nowPlaying = PlayerController();

class PlayerController extends ChangeNotifier {
  String title = '';
  String _text = '';
  int total = 1; // estimated seconds
  int position = 0;
  bool playing = false;
  int _baseOffset = 0;
  bool _hasProgress = false;
  Timer? _timer;

  bool get hasTrack => _text.isNotEmpty;

  // Nayi file load kar ke chalata hai. Wahi file ho to resume karta hai.
  Future<void> open(String newTitle, String? newText) async {
    var t = (newText ?? '').trim();
    if (t.isEmpty) t = kSampleText;
    if (t.length > 3900) t = t.substring(0, 3900);

    if (newTitle != title || t != _text) {
      title = newTitle;
      _text = t;
      final words = RegExp(r'\S+').allMatches(t).length;
      total = ((words / (150 * voiceSpeed.value)) * 60)
          .ceil()
          .clamp(3, 100000)
          .toInt();
      position = 0;
      playing = false;
    }
    if (!playing) await play();
  }

  void _setHandlers() {
    final engine = TtsService.engine;
    engine.setCompletionHandler(() {
      _timer?.cancel();
      playing = false;
      position = total;
      notifyListeners();
    });
    engine.setErrorHandler((_) {
      _timer?.cancel();
      playing = false;
      notifyListeners();
    });
    engine.setProgressHandler((String t, int start, int end, String word) {
      if (!playing) return;
      _hasProgress = true;
      position = (((_baseOffset + start) / _text.length) * total)
          .round()
          .clamp(0, total);
      notifyListeners();
    });
  }

  Future<void> play() async {
    if (!hasTrack) return;
    if (position >= total) position = 0;
    var o = ((_text.length * position) / total).floor();
    while (o > 0 && _text[o - 1].trim().isNotEmpty) {
      o--; // lafz ke shuru se
    }
    _baseOffset = o;
    _hasProgress = false;
    playing = true;
    _setHandlers();
    notifyListeners();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!playing || _hasProgress || position >= total - 1) return;
      position++;
      notifyListeners();
    });

    await TtsService.speak(
      _text.substring(o),
      voiceLabel: selectedVoice.value,
      speed: voiceSpeed.value,
      pitch: voicePitch.value,
    );
  }

  Future<void> pause() async {
    _timer?.cancel();
    playing = false;
    notifyListeners();
    await TtsService.stop();
  }

  void toggle() => playing ? pause() : play();

  void drag(double value) {
    position = value.round();
    notifyListeners();
  }

  // Seconds aage ya peeche
  void skip(int seconds) {
    if (!hasTrack) return;
    position = (position + seconds).clamp(0, total - 1);
    if (playing) {
      play();
    } else {
      notifyListeners();
    }
  }
}

// SCREEN 6: Full Audio Player (REAL speech)
class AudioPlayerScreen extends StatefulWidget {
  final String title;
  final String? text;
  const AudioPlayerScreen({super.key, this.title = _defaultTitle, this.text});

  @override
  State<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends State<AudioPlayerScreen> {
  bool _bookmarked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Mini bar se khola ho to chalti hui file hi dikhayein
      final fromBar = widget.text == null &&
          widget.title == _defaultTitle &&
          nowPlaying.hasTrack;
      if (!fromBar) nowPlaying.open(widget.title, widget.text);
    });
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF4A3FE0);
    return Scaffold(
      body: GlassBackground(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: ListenableBuilder(
            listenable: nowPlaying,
            builder: (context, _) => Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          size: 30, color: kInk),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Expanded(
                      child: Text('Now Playing',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: kMuted)),
                    ),
                    IconButton(
                      icon: Icon(
                          _bookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: kInk),
                      onPressed: () =>
                          setState(() => _bookmarked = !_bookmarked),
                    ),
                  ],
                ),
                const Spacer(),
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF2A1F8F), accent],
                      ),
                    ),
                    child: Icon(
                        nowPlaying.playing
                            ? Icons.graphic_eq_rounded
                            : Icons.music_note_rounded,
                        size: 54,
                        color: Colors.white),
                  ),
                ),
                const SizedBox(height: 26),
                Text(nowPlaying.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
                const SizedBox(height: 4),
                Text('Voice: ${selectedVoice.value}',
                    style: const TextStyle(fontSize: 12, color: kIndigo)),
                const SizedBox(height: 22),
                Slider(
                  activeColor: accent,
                  value: nowPlaying.position
                      .toDouble()
                      .clamp(0, nowPlaying.total.toDouble()),
                  max: nowPlaying.total.toDouble(),
                  onChanged: nowPlaying.drag,
                  onChangeEnd: (_) {
                    if (nowPlaying.playing) nowPlaying.play();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(nowPlaying.position),
                          style: const TextStyle(fontSize: 10, color: accent)),
                      Text(
                          _fmt((nowPlaying.total - nowPlaying.position)
                              .clamp(0, nowPlaying.total)),
                          style:
                          const TextStyle(fontSize: 10, color: kMuted)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                IconButton.filled(
                  style: IconButton.styleFrom(
                      backgroundColor: accent, foregroundColor: Colors.white),
                  iconSize: 40,
                  onPressed: nowPlaying.toggle,
                  icon: Icon(nowPlaying.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}