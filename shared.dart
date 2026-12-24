import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

const kIndigo = Color(0xFF1E1E8F);
const kPurple = Color(0xFF8B87E8);
const kNavy = Color(0xFF0A0A4A);
const kInk = Color(0xFF14143C);
const kMuted = Color(0xFF6B6F8D);

Color alpha(Color c, double o) => c.withAlpha((o * 255).round());

// Shared state
final ValueNotifier<String> selectedVoice =
ValueNotifier<String>('Nova (Natural, English)');
final ValueNotifier<double> voiceSpeed = ValueNotifier<double>(1.0);
final ValueNotifier<double> voicePitch = ValueNotifier<double>(1.0);

const String kSampleText =
    'Artificial intelligence is the ability of machines to perform tasks that '
    'normally require human intelligence. This includes learning from '
    'experience, understanding language, recognizing images, and making '
    'decisions. Today, artificial intelligence is used in many areas such as '
    'healthcare, education, finance, and transportation. As the technology '
    'grows, it is important to use it responsibly and to understand both its '
    'benefits and its limits.';

// ---------------------------------------------------------------------------
// Voice options (shared by Paste Text, Voices, TTS service)
// ---------------------------------------------------------------------------
class VoiceOption {
  final String name;
  final String label;
  final String style;
  final String gender;
  final String language;
  final IconData icon;
  final double pitchShift; // used only if the real voice is not on the phone
  final String voiceId; // Google TTS voice code
  const VoiceOption({
    required this.name,
    required this.label,
    required this.style,
    required this.gender,
    required this.language,
    required this.icon,
    required this.voiceId,
    this.pitchShift = 1.0,
  });
}

const List<VoiceOption> kVoices = [
  VoiceOption(
      name: 'Nova',
      label: 'Nova (Natural, English)',
      style: 'Natural',
      gender: 'Female',
      language: 'English',
      icon: Icons.record_voice_over_rounded,
      voiceId: 'en-us-x-tpf',
      pitchShift: 1.15),
  VoiceOption(
      name: 'Echo',
      label: 'Echo (Calm, English)',
      style: 'Calm',
      gender: 'Male',
      language: 'English',
      icon: Icons.spa_rounded,
      voiceId: 'en-us-x-iom',
      pitchShift: 0.8),
  VoiceOption(
      name: 'Onyx',
      label: 'Onyx (Deep, English)',
      style: 'Deep',
      gender: 'Male',
      language: 'English',
      icon: Icons.graphic_eq_rounded,
      voiceId: 'en-us-x-iol',
      pitchShift: 0.6),
  VoiceOption(
      name: 'Alloy',
      label: 'Alloy (Neutral, English)',
      style: 'Neutral',
      gender: 'Neutral',
      language: 'English',
      icon: Icons.equalizer_rounded,
      voiceId: 'en-us-x-sfg'),
  VoiceOption(
      name: 'Atlas',
      label: 'Atlas (Strong, English)',
      style: 'Strong',
      gender: 'Male',
      language: 'English',
      icon: Icons.mic_rounded,
      voiceId: 'en-us-x-tpd',
      pitchShift: 0.7),
];

// ---------------------------------------------------------------------------
// TTS Service (real speech)
// ---------------------------------------------------------------------------
class TtsService {
  static final FlutterTts engine = FlutterTts();
  static bool _ready = false;
  static final List<Map<String, String>> _enVoices = [];

  static Future<void> init() async {
    if (_ready) return;
    _ready = true;
    try {
      await engine.setLanguage('en-US');
      await engine.setVolume(1.0);
      final dynamic v = await engine.getVoices;
      if (v is List) {
        for (final e in v) {
          if (e is Map) {
            final name = e['name']?.toString();
            final locale = e['locale']?.toString();
            if (name == null || locale == null) continue;
            final l = locale.toLowerCase().replaceAll('_', '-');
            if (l.startsWith('en')) {
              _enVoices.add({'name': name, 'locale': locale});
            }
          }
        }
        _enVoices.sort((a, b) => a['name']!.compareTo(b['name']!));
      }
    } catch (_) {}
  }

  static Future<void> _apply(String label, double speed, double pitch) async {
    await init();
    final idx = kVoices.indexWhere((v) => v.label == label);
    final opt = kVoices[idx < 0 ? 0 : idx];

    final matches = _enVoices
        .where((v) => v['name']!.toLowerCase().startsWith(opt.voiceId))
        .toList();

    var shift = opt.pitchShift;
    try {
      if (matches.isNotEmpty) {
        await engine.setVoice({
          'name': matches.first['name']!,
          'locale': matches.first['locale']!,
        });
        // Asli voice mil gayi to pitch thori hi badlein
        shift = opt.name == 'Onyx' ? 0.9 : 1.0;
      } else {
        // Pichli voice na reh jaye
        await engine.setLanguage('en-US');
      }
    } catch (_) {}

    try {
      await engine.setSpeechRate((0.5 * speed).clamp(0.1, 1.0).toDouble());
      await engine.setPitch((pitch * shift).clamp(0.5, 2.0).toDouble());
    } catch (_) {}
  }

  static Future<void> speak(
      String text, {
        required String voiceLabel,
        required double speed,
        required double pitch,
      }) async {
    if (text.trim().isEmpty) return;
    try {
      await engine.stop();
      await _apply(voiceLabel, speed, pitch);
      await engine.speak(text);
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await engine.stop();
    } catch (_) {}
  }

  static void clearHandlers() {
    engine.setCompletionHandler(() {});
    engine.setErrorHandler((_) {});
    engine.setProgressHandler((a, b, c, d) {});
  }
}

// ---------------------------------------------------------------------------
// Reusable glass widgets
// ---------------------------------------------------------------------------
class GlassBackground extends StatelessWidget {
  final Widget child;
  const GlassBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEAEAFB), Color(0xFFF6F7FD), Color(0xFFD9DBF7)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(top: -70, left: -60, child: _blob(240, kPurple, 0.45)),
          Positioned(
              top: 260,
              right: -90,
              child: _blob(260, const Color(0xFF6C8CFF), 0.30)),
          Positioned(bottom: -80, left: -40, child: _blob(260, kIndigo, 0.25)),
          Positioned.fill(child: SafeArea(child: child)),
        ],
      ),
    );
  }

  Widget _blob(double size, Color color, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: alpha(color, opacity),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.tint,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final base = tint ?? Colors.white;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [alpha(base, 0.70), alpha(base, 0.35)],
                ),
                border: Border.all(color: alpha(Colors.white, 0.75), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: alpha(kIndigo, 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class GlassButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  const GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: filled ? alpha(kIndigo, 0.92) : alpha(Colors.white, 0.6),
          child: InkWell(
            onTap: onPressed,
            child: Container(
              height: 50,
              width: 170,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: alpha(Colors.white, 0.8)),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: filled ? Colors.white : kIndigo,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassField extends StatefulWidget {
  final String hint;
  final TextEditingController controller;
  final bool isPassword;
  final TextInputType keyboard;
  final String? Function(String?)? validator;

  const GlassField({
    super.key,
    required this.hint,
    required this.controller,
    this.isPassword = false,
    this.keyboard = TextInputType.text,
    this.validator,
  });

  @override
  State<GlassField> createState() => _GlassFieldState();
}

class _GlassFieldState extends State<GlassField> {
  bool _hidden = true;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: TextFormField(
          controller: widget.controller,
          keyboardType: widget.keyboard,
          obscureText: widget.isPassword && _hidden,
          validator: widget.validator,
          style: const TextStyle(fontSize: 14, color: kInk),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: const TextStyle(fontSize: 13, color: kMuted),
            filled: true,
            fillColor: alpha(Colors.white, 0.55),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            suffixIcon: widget.isPassword
                ? IconButton(
              icon: Icon(
                _hidden ? Icons.visibility_off : Icons.visibility,
                size: 20,
                color: kMuted,
              ),
              onPressed: () => setState(() => _hidden = !_hidden),
            )
                : null,
            border: _border(alpha(Colors.white, 0.8)),
            enabledBorder: _border(alpha(Colors.white, 0.8)),
            focusedBorder: _border(kIndigo, 1.4),
            errorBorder: _border(Colors.redAccent),
            focusedErrorBorder: _border(Colors.redAccent, 1.4),
          ),
        ),
      ),
    );
  }
}

String? requiredValidator(String? v, String msg) =>
    (v == null || v.trim().isEmpty) ? msg : null;

String? emailValidator(String? v) {
  if (v == null || v.trim().isEmpty) return 'Email is required';
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
  return ok ? null : 'Enter a valid email';
}

String? passwordValidator(String? v) {
  if (v == null || v.isEmpty) return 'Password is required';
  if (v.length < 6) return 'At least 6 characters';
  return null;
}