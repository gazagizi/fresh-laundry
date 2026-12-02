import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'live.dart';

enum PushState { unsupported, unknown, active, denied, error }

/// Push notification FCM, hanya untuk Android (Batasan 5).
/// Di web notifikasi tetap lewat menu lonceng di dalam aplikasi.
class Push {
  static final messenger = GlobalKey<ScaffoldMessengerState>();
  static final state = ValueNotifier<PushState>(supported ? PushState.unknown : PushState.unsupported);
  static String? lastError;

  static const _settings = MethodChannel('fresh_laundry/settings');
  static bool _ready = false;
  static Object? _initError;
  static bool _busy = false;
  static String? _sentToken;
  static String? _sentAuth;
  static bool _warned = false;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> init() async {
    if (!supported) return;
    try {
      await Firebase.initializeApp();
      _ready = true;
      // Token registrasi FCM biasa dipakai karena API mengirim lewat FCM HTTP v1 ke field `token`
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen((t) => _send(t, force: true));
      FirebaseMessaging.onMessage.listen((m) {
        Live.bump();
        final body = m.notification?.body;
        if (body != null) _showMessage(m.notification?.title ?? 'Fresh Laundry', body);
      });
      FirebaseMessaging.onMessageOpenedApp.listen((_) => Live.bump());
    } catch (e) {
      _initError = e;
      debugPrint('FCM tidak aktif: $e');
    }
  }

  /// Dipanggil setelah login, saat sesi dipulihkan, dan setiap aplikasi dibuka kembali.
  static Future<void> register() async {
    if (!supported || ApiClient.instance.token == null || _busy) return;
    _busy = true;
    try {
      if (!_ready) return _fail('init', _initError ?? 'Firebase belum siap');
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        state.value = PushState.denied;
        lastError = 'Izin notifikasi dimatikan';
        _report('izin', 'ditolak');
        _warn();
        return;
      }
      String? token;
      try {
        // ignore: deprecated_member_use
        token = await FirebaseMessaging.instance.getToken().timeout(const Duration(seconds: 30));
      } catch (e) {
        return _fail('token', e);
      }
      if (token == null) return _fail('token', 'token kosong');
      await _send(token);
    } finally {
      _busy = false;
    }
  }

  static Future<void> _send(String token, {bool force = false}) async {
    final auth = ApiClient.instance.token;
    if (auth == null) return;
    if (!force && token == _sentToken && auth == _sentAuth && state.value == PushState.active) return;
    try {
      await ApiClient.instance.post('/me/fcm-token', {'token': token});
      _sentToken = token;
      _sentAuth = auth;
      lastError = null;
      state.value = PushState.active;
      if (_warned) messenger.currentState?.hideCurrentMaterialBanner();
    } catch (e) {
      await _fail('kirim', e);
    }
  }

  static Future<void> _fail(String stage, Object error) async {
    lastError = '$error';
    state.value = PushState.error;
    debugPrint('FCM gagal ($stage): $error');
    _report(stage, '$error');
    _warn();
  }

  /// Catat ke log API supaya penyebabnya bisa dicek tanpa kabel USB.
  static void _report(String stage, String error) {
    ApiClient.instance.post('/me/fcm-status', {'stage': stage, 'error': error}).catchError((_) => null);
  }

  /// Peringatan sekali per sesi aplikasi: notifikasi belum aktif.
  static void _warn() {
    if (_warned) return;
    _warned = true;
    final denied = state.value == PushState.denied;
    messenger.currentState?.showMaterialBanner(MaterialBanner(
      leading: const Icon(Icons.notifications_off_outlined, color: Colors.orange),
      content: Text(denied
          ? 'Notifikasi belum aktif. Izinkan notifikasi Fresh Laundry di pengaturan HP.'
          : 'Notifikasi belum aktif: ${lastError ?? 'gagal mendaftar'}'),
      actions: [
        TextButton(
          onPressed: () {
            messenger.currentState?.hideCurrentMaterialBanner();
            denied ? openNotificationSettings() : _retry();
          },
          child: Text(denied ? 'Pengaturan' : 'Coba lagi'),
        ),
        TextButton(onPressed: () => messenger.currentState?.hideCurrentMaterialBanner(), child: const Text('Tutup')),
      ],
    ));
  }

  static void _retry() {
    _warned = false;
    register();
  }

  /// Banner di atas layar saat pesan masuk ketika aplikasi sedang dibuka.
  static void _showMessage(String title, String body) {
    final m = messenger.currentState;
    if (m == null) return;
    m.hideCurrentMaterialBanner();
    m.showMaterialBanner(MaterialBanner(
      leading: const Icon(Icons.notifications_active, color: Color(0xFF0284C7)),
      content: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(body),
      ]),
      actions: [TextButton(onPressed: () => m.hideCurrentMaterialBanner(), child: const Text('Tutup'))],
    ));
    Timer(const Duration(seconds: 6), () => messenger.currentState?.hideCurrentMaterialBanner());
  }

  static Future<void> openNotificationSettings() async {
    try {
      await _settings.invokeMethod('notificationSettings');
    } catch (_) {}
  }

  static Future<void> openAppSettings() async {
    try {
      await _settings.invokeMethod('appSettings');
    } catch (_) {}
  }
}
