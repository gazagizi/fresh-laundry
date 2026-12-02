import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api.dart';

/// Push notification FCM, hanya untuk Android (Batasan 5).
/// Di web notifikasi tetap lewat menu lonceng di dalam aplikasi.
class Push {
  static final messenger = GlobalKey<ScaffoldMessengerState>();
  static bool _ready = false;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> init() async {
    if (!supported) return;
    try {
      await Firebase.initializeApp();
      _ready = true;
      // Token registrasi FCM biasa dipakai karena API mengirim lewat FCM HTTP v1 ke field `token`
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen(_save);
      // Saat aplikasi sedang dibuka, Android tidak menampilkan notifikasi, jadi tampilkan sebagai snackbar
      FirebaseMessaging.onMessage.listen((m) {
        final body = m.notification?.body;
        if (body != null) {
          messenger.currentState?.showSnackBar(SnackBar(content: Text(body), behavior: SnackBarBehavior.floating));
        }
      });
    } catch (e) {
      debugPrint('FCM tidak aktif: $e');
    }
  }

  /// Dipanggil setelah login: minta izin (Android 13+) lalu kirim token perangkat ke API.
  static Future<void> register() async {
    if (!_ready) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _save(token);
    } catch (e) {
      debugPrint('Token FCM gagal: $e');
    }
  }

  static Future<void> _save(String token) async {
    if (ApiClient.instance.token == null) return;
    try {
      await ApiClient.instance.post('/me/fcm-token', {'token': token});
    } catch (_) {}
  }
}
