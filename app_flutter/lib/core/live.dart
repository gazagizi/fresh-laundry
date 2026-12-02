import 'dart:async';

import 'package:flutter/widgets.dart';

import 'push.dart';

/// Pembaruan otomatis selama aplikasi terbuka: saat pesan FCM masuk,
/// saat aplikasi dibuka kembali, dan polling ringan tiap 30 detik.
class Live with WidgetsBindingObserver {
  Live._();
  static final _instance = Live._();
  static final tick = ValueNotifier<int>(0);
  static Timer? _timer;

  static void start() {
    WidgetsBinding.instance.addObserver(_instance);
    _startTimer();
  }

  static void bump() => tick.value++;

  static void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => bump());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startTimer();
      bump();
      Push.register();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }
}

/// Halaman yang ikut diperbarui otomatis. Hanya halaman yang sedang tampil yang memuat ulang.
mixin AutoRefresh<T extends StatefulWidget> on State<T> {
  void autoRefresh();

  @override
  void initState() {
    super.initState();
    Live.tick.addListener(_onTick);
  }

  @override
  void dispose() {
    Live.tick.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    autoRefresh();
  }
}
