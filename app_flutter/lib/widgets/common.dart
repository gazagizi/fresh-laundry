import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'motion.dart';

export 'motion.dart';

void showMsg(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : AppColors.text,
      behavior: SnackBarBehavior.floating,
    ));
}

Future<bool> confirmDialog(BuildContext context, String title, String message, {String ok = 'Ya'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
      ],
    ),
  );
  return r ?? false;
}

/// Lebar konten dibatasi agar rapi di layar lebar (web).
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double maxWidth;
  const PageBody({super.key, required this.children, this.onRefresh, this.maxWidth = 1100});

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ],
    );
    return onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// FutureBuilder dengan skeleton saat memuat, dan tampilan gagal + coba lagi.
class AsyncView<T> extends StatelessWidget {
  final Future<T>? future;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  const AsyncView({super.key, required this.future, required this.builder, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (c, s) {
        Widget child;
        // Saat memuat ulang otomatis, data lama tetap tampil (tidak berkedip ke skeleton)
        if (s.connectionState != ConnectionState.done && !s.hasData) {
          child = const SkeletonPage(key: ValueKey('loading'));
        } else if (s.hasError) {
          child = Center(
            key: const ValueKey('error'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.cloud_off, size: 48, color: AppColors.muted),
                const SizedBox(height: 8),
                Text('${s.error}', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
              ]),
            ),
          );
        } else {
          child = KeyedSubtree(key: const ValueKey('data'), child: builder(s.data as T));
        }
        return AnimatedSwitcher(duration: Motion.off(context) ? Duration.zero : Motion.normal, child: child);
      },
    );
  }
}

/// Chip status berwarna (pesanan dan pembayaran).
class StatusBadge extends StatelessWidget {
  final String? status;
  final String? label;
  const StatusBadge(this.status, {super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return AnimatedContainer(
      duration: Motion.normal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label ?? statusLabel(status), style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w600))),
          if (trailing != null) trailing!,
        ]),
      );
}

class KV extends StatelessWidget {
  final String k;
  final String v;
  final bool bold;
  final Color? color;
  const KV(this.k, this.v, {super.key, this.bold = false, this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: Text(k, style: TextStyle(color: bold ? AppColors.text : AppColors.muted, fontWeight: bold ? FontWeight.w600 : FontWeight.w400))),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(v,
                textAlign: TextAlign.right,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: bold ? 15 : null, color: color ?? AppColors.text)),
          ),
        ]),
      );
}

/// Kartu putih bersudut bulat dengan bayangan halus. Mengecil sedikit saat ditekan.
class BoxCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const BoxCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: AppColors.shadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
    return onTap == null ? card : PressScale(child: card);
  }
}

/// Ikon dengan latar warna lembut.
class SoftIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const SoftIcon(this.icon, {super.key, this.color = AppColors.primary, this.size = 20});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(size * 0.5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: size),
      );
}

/// Kartu angka. [highlight] = latar gradasi biru untuk angka utama. Angka naik dari 0 jika [number] diisi.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final num? number;
  final String Function(num v)? format;
  final bool highlight;
  const StatCard(this.label, this.value, this.icon,
      {super.key, this.color = AppColors.primary, this.number, this.format, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? Colors.white : AppColors.text;
    final valueStyle = TextStyle(fontFamily: 'Poppins', fontSize: 19, fontWeight: FontWeight.w700, color: fg);
    return Container(
      decoration: BoxDecoration(
        color: highlight ? null : Colors.white,
        gradient: highlight ? AppColors.gradient : null,
        borderRadius: BorderRadius.circular(16),
        border: highlight ? null : Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: highlight ? const [BoxShadow(color: Color(0x330284C7), blurRadius: 18, offset: Offset(0, 8))] : AppColors.shadow,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        highlight
            ? Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: Colors.white, size: 20),
              )
            : SoftIcon(icon, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: highlight ? Colors.white70 : AppColors.muted, fontSize: 12), maxLines: 2),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: number != null && format != null ? CountUp(number!, format: format!, style: valueStyle) : Text(value, style: valueStyle),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Grid kartu statistik: 2 kolom di HP, 4 kolom di layar lebar. Kartu muncul berurutan.
class StatGrid extends StatelessWidget {
  final List<Widget> children;
  const StatGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, box) {
        final cols = box.maxWidth > 700 ? 4 : 2;
        final w = (box.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < children.length; i++) SizedBox(width: w, child: FadeSlideIn(index: i, child: children[i])),
        ]);
      });
}

class EmptyState extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyState(this.text, {super.key, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) => FadeSlideIn(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
              child: Icon(icon, size: 36, color: AppColors.primary),
            ),
            const SizedBox(height: 10),
            Text(text, style: const TextStyle(color: AppColors.muted), textAlign: TextAlign.center),
          ]),
        ),
      );
}

/// Gambar dari server; di web memakai elemen <img> agar tidak terhalang CORS.
class NetImage extends StatelessWidget {
  final String url;
  final double? height;
  final BoxFit fit;
  const NetImage(this.url, {super.key, this.height, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) => Image.network(
        url,
        height: height,
        width: double.infinity,
        fit: fit,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (c, e, s) => Container(
          height: height ?? 120,
          color: AppColors.primarySoft,
          alignment: Alignment.center,
          child: const Icon(Icons.image_not_supported_outlined, color: AppColors.muted),
        ),
      );
}

/// Warna baris tabel: berselang + efek hover di web.
WidgetStateProperty<Color?> zebraRow(int i) => WidgetStateProperty.resolveWith((s) {
      if (s.contains(WidgetState.hovered)) return AppColors.primarySoft;
      return i.isOdd ? const Color(0xFFF8FAFC) : Colors.white;
    });

class NavItem {
  final String label;
  final IconData icon;
  final Widget page;
  final String? shortLabel; // label ringkas untuk bottom navigation di HP
  const NavItem(this.label, this.icon, this.page, {this.shortLabel});
}

/// Kerangka halaman per peran: bottom navigation di HP, sidebar di layar lebar (responsif).
/// Indikator menu aktif bergeser dan pergantian halaman memakai fade.
class RoleShell extends StatefulWidget {
  final String roleLabel;
  final List<NavItem> items;
  final int mobileCount;
  final VoidCallback onLogout;
  const RoleShell({super.key, required this.roleLabel, required this.items, required this.onLogout, this.mobileCount = 5});

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  static const _itemH = 44.0;
  int index = 0;
  final _visited = <int>{0};

  void _go(int i) => setState(() {
        index = i;
        _visited.add(i);
      });

  Widget _pages(BuildContext context) {
    final d = Motion.off(context) ? Duration.zero : Motion.normal;
    // Halaman aktif selalu digambar paling atas. Animasi fade tidak boleh berada di dalam TickerMode
    // yang dimatikan, karena fade-out halaman lama akan ikut berhenti dan menutupi halaman baru.
    final order = [
      for (var i = 0; i < widget.items.length; i++)
        if (_visited.contains(i) && i != index) i,
      index,
    ];
    return Stack(children: [
      for (final i in order)
        KeyedSubtree(
          key: ValueKey('page-$i'),
          child: IgnorePointer(
            ignoring: i != index,
            child: AnimatedOpacity(
              opacity: i == index ? 1 : 0,
              duration: d,
              curve: Motion.curve,
              child: TickerMode(enabled: i == index, child: widget.items[i].page),
            ),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final dur = Motion.off(context) ? Duration.zero : Motion.normal;
    if (wide) {
      return Scaffold(
        body: Row(children: [
          Material(
            color: Colors.white,
            child: SizedBox(
              width: 240,
              child: SafeArea(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.local_laundry_service, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Fresh Laundry', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
                        Text(widget.roleLabel, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Stack(children: [
                      AnimatedPositioned(
                        duration: dur,
                        curve: Motion.curve,
                        top: index * (_itemH + 4),
                        left: 0,
                        right: 0,
                        height: _itemH,
                        child: Container(decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(10))),
                      ),
                      Column(children: [
                        for (var i = 0; i < widget.items.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: SizedBox(
                              height: _itemH,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _go(i),
                                child: Row(children: [
                                  const SizedBox(width: 14),
                                  AnimatedDefaultTextStyle(
                                    duration: dur,
                                    style: TextStyle(color: i == index ? Colors.white : AppColors.text, fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14),
                                    child: Row(children: [
                                      Icon(widget.items[i].icon, size: 20, color: i == index ? Colors.white : AppColors.muted),
                                      const SizedBox(width: 12),
                                      Text(widget.items[i].label),
                                    ]),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                      ]),
                    ]),
                  ),
                  const Spacer(),
                  ListTile(leading: const Icon(Icons.logout), title: const Text('Keluar'), onTap: widget.onLogout),
                  const SizedBox(height: 8),
                ]),
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _pages(context)),
        ]),
      );
    }

    final count = widget.items.length <= widget.mobileCount ? widget.items.length : widget.mobileCount - 1;
    final hasMore = widget.items.length > widget.mobileCount;
    final slots = count + (hasMore ? 1 : 0);
    final selected = index < count ? index : count;
    return Scaffold(
      body: _pages(context),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x140F172A), blurRadius: 16, offset: Offset(0, -2))]),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: LayoutBuilder(builder: (c, box) {
              final w = box.maxWidth / slots;
              return Stack(children: [
                AnimatedPositioned(
                  duration: dur,
                  curve: Motion.curve,
                  left: selected * w + (w - 56) / 2,
                  top: 8,
                  width: 56,
                  height: 30,
                  child: Container(decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(16))),
                ),
                Row(children: [
                  for (var i = 0; i < slots; i++)
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          if (hasMore && i == count) {
                            await _more(count);
                            return;
                          }
                          _go(i);
                        },
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(
                            i < count ? widget.items[i].icon : Icons.more_horiz,
                            color: i == selected ? AppColors.primary : AppColors.muted,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            i < count ? (widget.items[i].shortLabel ?? widget.items[i].label) : 'Lainnya',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: i == selected ? FontWeight.w600 : FontWeight.w400,
                              color: i == selected ? AppColors.primary : AppColors.muted,
                            ),
                          ),
                        ]),
                      ),
                    ),
                ]),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  Future<void> _more(int count) async {
    final pick = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (var j = count; j < widget.items.length; j++)
            ListTile(leading: SoftIcon(widget.items[j].icon, size: 18), title: Text(widget.items[j].label), onTap: () => Navigator.pop(c, j)),
          ListTile(leading: const SoftIcon(Icons.logout, color: AppColors.error, size: 18), title: const Text('Keluar'), onTap: () => Navigator.pop(c, -1)),
        ]),
      ),
    );
    if (pick == -1) widget.onLogout();
    if (pick != null && pick >= 0) _go(pick);
  }
}
