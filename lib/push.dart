import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'models.dart';
import 'screens/order_detail_screen.dart';
import 'services/api.dart';

/// Used to open screens and show messages from outside a widget
final navigatorKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();

class Push {
  static bool _ready = false;

  /// Call once when the app starts
  static Future<void> init() async {
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyCIgZs4CIxCxBPHiuRBeKHf8Pykt5_kL7A',
          appId: '1:806770273496:android:0292d53f0fde7a3e2abbad',
          messagingSenderId: '806770273496',
          projectId: 'tariq-hussan-grocery',
        ),
      );
      _ready = true;

      // Notification arrives while the app is open: show a message bar
      FirebaseMessaging.onMessage.listen((m) {
        ordersRefresh.value++;
        final n = m.notification;
        if (n == null) return;
        messengerKey.currentState?.showSnackBar(SnackBar(
          duration: const Duration(seconds: 5),
          content: Text('${n.title ?? ''}\n${n.body ?? ''}'),
          action: toI(m.data['order_id']) > 0
              ? SnackBarAction(label: 'VIEW', onPressed: () => _open(m))
              : null,
        ));
      });

      // User tapped a notification while the app was in background
      FirebaseMessaging.onMessageOpenedApp.listen(_open);

      // App was closed and opened by tapping a notification
      final first = await FirebaseMessaging.instance.getInitialMessage();
      if (first != null) {
        Future.delayed(const Duration(milliseconds: 900), () => _open(first));
      }

      FirebaseMessaging.instance.onTokenRefresh.listen(_save);
    } catch (_) {
      // App still works without notifications
    }
  }

  /// Call when the customer is logged in
  static Future<void> register() async {
    if (!_ready || Api.token == null) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      final t = await FirebaseMessaging.instance.getToken();
      if (t != null) await _save(t);
    } catch (_) {}
  }

  static Future<void> _save(String t) async {
    if (Api.token == null) return;
    try {
      await Api.post('auth.php', 'save_fcm', {'fcm_token': t});
    } catch (_) {}
  }

  static void _open(RemoteMessage m) {
    final id = toI(m.data['order_id']);
    if (id <= 0) return;
    ordersRefresh.value++;
    navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => OrderDetailScreen(id: id)),
    );
  }
}
