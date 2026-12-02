import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';

/// Muncul dengan fade + geser ke atas, berurutan sesuai [index].
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.normal);

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: math.min(widget.index, 8) * 40);
    Future.delayed(delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.off(context)) return widget.child;
    final a = CurvedAnimation(parent: _c, curve: Motion.curve);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(a), child: widget.child),
    );
  }
}

/// Sedikit mengecil saat ditekan.
class PressScale extends StatefulWidget {
  final Widget child;
  const PressScale({super.key, required this.child});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.off(context)) return widget.child;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(scale: _down ? 0.97 : 1, duration: Motion.fast, curve: Curves.easeOut, child: widget.child),
    );
  }
}

/// Angka naik dari 0 ke [value].
class CountUp extends StatelessWidget {
  final num value;
  final String Function(num v) format;
  final TextStyle? style;
  const CountUp(this.value, {super.key, required this.format, this.style});

  @override
  Widget build(BuildContext context) {
    if (Motion.off(context)) return Text(format(value), style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: Motion.slow,
      curve: Motion.curve,
      builder: (c, v, _) => Text(format(value is int ? v.round() : v), style: style),
    );
  }
}

/// Kotak abu-abu berkilau sebagai pengganti spinner saat memuat.
class Skeleton extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;
  const Skeleton({super.key, this.height = 16, this.width, this.radius = 8});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const base = Color(0xFFE9EEF4);
    const shine = Color(0xFFF5F8FB);
    if (Motion.off(context)) {
      return Container(height: widget.height, width: widget.width, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(widget.radius)));
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (c, _) {
        final t = _c.value * 3 - 1;
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(t - 1, 0),
              end: Alignment(t + 1, 0),
              colors: const [base, shine, base],
              stops: const [0.35, 0.5, 0.65],
            ),
          ),
        );
      },
    );
  }
}

/// Kerangka halaman saat data dimuat: kartu ringkasan + beberapa kartu daftar.
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Skeleton(height: 14, width: 180),
                const SizedBox(height: 14),
                Row(children: const [Expanded(child: Skeleton(height: 84, radius: 16)), SizedBox(width: 10), Expanded(child: Skeleton(height: 84, radius: 16))]),
                const SizedBox(height: 18),
                for (var i = 0; i < 4; i++) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                    child: const Row(children: [
                      Skeleton(height: 44, width: 44, radius: 12),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Skeleton(height: 14, width: 160),
                          SizedBox(height: 8),
                          Skeleton(height: 12),
                          SizedBox(height: 6),
                          Skeleton(height: 12, width: 120),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                ],
              ]),
            ),
          ),
        ],
      );
}

/// Header halaman: salam sesuai waktu + nama + tanggal.
class GreetingHeader extends StatelessWidget {
  final String name;
  final String? subtitle;
  const GreetingHeader(this.name, {super.key, this.subtitle});

  static String greeting([DateTime? now]) {
    final h = (now ?? DateTime.now()).hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${greeting()}, $name', style: const TextStyle(fontFamily: 'Poppins', fontSize: 20, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(subtitle ?? date, style: const TextStyle(color: AppColors.muted)),
      ]),
    );
  }
}

/// Dialog sukses dengan animasi centang (pembayaran terkirim, pesanan terkirim, order tersimpan).
Future<void> showSuccess(BuildContext context, String title, String message, {List<Widget> actions = const []}) {
  return showDialog(
    context: context,
    builder: (c) => AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const SuccessCheck(),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Poppins', fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        ...actions,
        FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Oke')),
      ],
    ),
  );
}

class SuccessCheck extends StatelessWidget {
  final double size;
  const SuccessCheck({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    final off = Motion.off(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: off ? 1 : 0, end: 1),
      duration: Motion.slow,
      curve: Curves.easeOutBack,
      builder: (c, t, _) => Transform.scale(
        scale: 0.6 + 0.4 * t.clamp(0.0, 1.2),
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(color: AppColors.secondarySoft, shape: BoxShape.circle),
          child: CustomPaint(painter: _CheckPainter(t.clamp(0.0, 1.0))),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double t;
  _CheckPainter(this.t);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = AppColors.secondary
      ..strokeWidth = s.width * 0.08
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(s.width * 0.28, s.height * 0.52)
      ..lineTo(s.width * 0.44, s.height * 0.67)
      ..lineTo(s.width * 0.73, s.height * 0.36);
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), p);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t;
}
