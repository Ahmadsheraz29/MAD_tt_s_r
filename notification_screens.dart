import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../shared.dart';

String get _key =>
    'notifications_${Supabase.instance.client.auth.currentUser?.id ?? 'guest'}';

final _plugin = FlutterLocalNotificationsPlugin();
bool _ready = false;

// Phone ke notification bar mein message dikhata hai
Future<void> _showOnPhone(String message) async {
  if (!_ready) {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    // Android 13+ par user se permission
    await _plugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }
  await _plugin.show(
    id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
    title: 'Voice Reader',
    body: message,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'uploads',
        'Uploads',
        channelDescription: 'File upload updates',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
  );
}

// Nayi notification: app mein save aur phone par show
Future<void> addNotification(String message) async {
  final prefs = await SharedPreferences.getInstance();
  final list = [message, ...?prefs.getStringList(_key)].take(30).toList();
  await prefs.setStringList(_key, list);
  try {
    await _showOnPhone(message);
  } catch (e) {
    debugPrint('Notification error: $e');
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<String> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _items = prefs.getStringList(_key) ?? []);
  }

  Future<void> _clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: kInk),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Expanded(
                  child: Text('Notifications',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: kIndigo)),
                ),
                if (_items.isNotEmpty)
                  TextButton(onPressed: _clear, child: const Text('Clear all')),
              ],
            ),
            const SizedBox(height: 16),
            if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Text('No notifications yet',
                    textAlign: TextAlign.center),
              ),
            for (final message in _items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active_outlined,
                          color: kIndigo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(message,
                            style: const TextStyle(color: kInk)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}