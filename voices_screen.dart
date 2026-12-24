import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import '../shared.dart';

// SCREEN 7: Voices (real preview)
// ---------------------------------------------------------------------------
class VoicesScreen extends StatefulWidget {
  const VoicesScreen({super.key});

  @override
  State<VoicesScreen> createState() => _VoicesScreenState();
}

class _VoicesScreenState extends State<VoicesScreen> {
  static const _filters = ['All', 'Female', 'Male', 'Neutral'];

  String _filter = 'All';
  late String _selected = selectedVoice.value;
  String? _previewing;
  Timer? _previewTimer;
  double _speed = voiceSpeed.value;
  double _pitch = voicePitch.value;

  List<VoiceOption> get _visible => _filter == 'All'
      ? kVoices
      : kVoices.where((v) => v.gender == _filter).toList();

  @override
  void initState() {
    super.initState();
    TtsService.init();
    TtsService.engine.setCompletionHandler(() {
      _previewTimer?.cancel();
      if (mounted) setState(() => _previewing = null);
    });
    TtsService.engine.setErrorHandler((_) {
      if (mounted) setState(() => _previewing = null);
    });
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    TtsService.stop();
    TtsService.clearHandlers();
    super.dispose();
  }

  Future<void> _preview(VoiceOption v) async {
    _previewTimer?.cancel();
    if (_previewing == v.label) {
      await TtsService.stop();
      if (mounted) setState(() => _previewing = null);
      return;
    }
    setState(() => _previewing = v.label);
    // safety timeout in case a platform doesn't send a completion event
    _previewTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _previewing = null);
    });
    await TtsService.speak(
      'Hello, I am ${v.name}. This is how I sound when I read your text.',
      voiceLabel: v.label,
      speed: _speed,
      pitch: _pitch,
    );
  }

  void _apply() {
    selectedVoice.value = _selected;
    voiceSpeed.value = _speed;
    voicePitch.value = _pitch;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Voice set to $_selected')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible;
    return Scaffold(
      body: GlassBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: kInk),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const Expanded(
                          child: Text('Voices',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: kInk)),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Choose your reading voice',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: kIndigo)),
                  const SizedBox(height: 2),
                  const Text('Tap play to preview, tap a card to select',
                      style: TextStyle(fontSize: 12, color: kMuted)),
                  const SizedBox(height: 18),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filters) ...[
                          _filterChip(f),
                          const SizedBox(width: 10),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('No voices found',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: kMuted)),
                    ),
                  for (final v in list) ...[
                    _voiceCard(v),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 8),
                  const Text('Voice Settings',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: kIndigo)),
                  const SizedBox(height: 12),
                  GlassCard(
                    radius: 16,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      children: [
                        _sliderRow(
                          icon: Icons.speed_rounded,
                          label: 'Speed',
                          value: _speed,
                          min: 0.5,
                          max: 2.0,
                          onChanged: (v) => setState(() => _speed = v),
                        ),
                        _sliderRow(
                          icon: Icons.tune_rounded,
                          label: 'Pitch',
                          value: _pitch,
                          min: 0.5,
                          max: 2.0,
                          onChanged: (v) => setState(() => _pitch = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: GlassButton(
                        label: 'Apply Voice', onPressed: _apply, filled: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String t) {
    final on = _filter == t;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: on ? alpha(kIndigo, 0.9) : alpha(Colors.white, 0.55),
          child: InkWell(
            onTap: () => setState(() => _filter = t),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: alpha(Colors.white, 0.8)),
              ),
              child: Text(t,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: on ? Colors.white : kInk)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _voiceCard(VoiceOption v) {
    final isSelected = _selected == v.label;
    final isPreviewing = _previewing == v.label;
    return GlassCard(
      radius: 18,
      tint: isSelected ? const Color(0xFFE4E5FF) : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => setState(() => _selected = v.label),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4A3FE0), kPurple],
              ),
              boxShadow: [
                BoxShadow(
                  color: alpha(const Color(0xFF4A3FE0), 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(v.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.name,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
                const SizedBox(height: 3),
                Text('${v.style}  •  ${v.gender}  •  ${v.language}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: kMuted)),
                if (isPreviewing) ...[
                  const SizedBox(height: 4),
                  const Row(
                    children: [
                      Icon(Icons.graphic_eq_rounded,
                          size: 12, color: Color(0xFF4A3FE0)),
                      SizedBox(width: 4),
                      Text('Playing preview...',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4A3FE0))),
                    ],
                  ),
                ],
              ],
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _preview(v),
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: alpha(kIndigo, 0.08),
              ),
              child: Icon(
                  isPreviewing
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                  size: 22,
                  color: kInk),
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            isSelected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isSelected ? const Color(0xFF5A4FCF) : kMuted,
            size: 24,
          ),
        ],
      ),
    );
  }

  Widget _sliderRow({
    required IconData icon,
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: kInk),
        const SizedBox(width: 8),
        SizedBox(
          width: 44,
          child:
          Text(label, style: const TextStyle(fontSize: 12, color: kInk)),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: const Color(0xFF4A3FE0),
              inactiveTrackColor: alpha(kIndigo, 0.15),
              thumbColor: const Color(0xFF4A3FE0),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: 15,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 38,
          child: Text('${value.toStringAsFixed(1)}x',
              textAlign: TextAlign.right,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A3FE0))),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
