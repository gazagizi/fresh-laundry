import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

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

/// FutureBuilder dengan tampilan memuat, gagal + coba lagi.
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
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
        }
        if (s.hasError) {
          return Center(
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
        }
        return builder(s.data as T);
      },
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String? status;
  final String? label;
  const StatusBadge(this.status, {super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label ?? statusLabel(status), style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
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
          Expanded(flex: 3, child: Text(k, style: TextStyle(color: bold ? AppColors.text : AppColors.muted, fontWeight: bold ? FontWeight.w700 : FontWeight.w400))),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(v,
                textAlign: TextAlign.right,
                style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: color ?? AppColors.text)),
          ),
        ]),
      );
}

class BoxCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const BoxCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const StatCard(this.label, this.value, this.icon, {super.key, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12), maxLines: 2),
                const SizedBox(height: 2),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              ]),
            ),
          ]),
        ),
      );
}

/// Grid kartu statistik: 2 kolom di HP, 4 kolom di layar lebar.
class StatGrid extends StatelessWidget {
  final List<Widget> children;
  const StatGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, box) {
        final cols = box.maxWidth > 700 ? 4 : 2;
        final w = (box.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(spacing: 10, runSpacing: 10, children: children.map((e) => SizedBox(width: w, child: e)).toList());
      });
}

class EmptyState extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyState(this.text, {super.key, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(children: [
          Icon(icon, size: 48, color: AppColors.muted),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(color: AppColors.muted), textAlign: TextAlign.center),
        ]),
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

class NavItem {
  final String label;
  final IconData icon;
  final Widget page;
  final String? shortLabel; // label ringkas untuk bottom navigation di HP
  const NavItem(this.label, this.icon, this.page, {this.shortLabel});
}

/// Kerangka halaman per peran: bottom navigation di HP, sidebar di layar lebar (responsif).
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
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final page = IndexedStack(index: index, children: widget.items.map((e) => e.page).toList());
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
                    const CircleAvatar(backgroundColor: AppColors.primarySoft, child: Icon(Icons.local_laundry_service, color: AppColors.primary)),
                    const SizedBox(width: 10),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Fresh Laundry', style: TextStyle(fontWeight: FontWeight.w800)),
                      Text(widget.roleLabel, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                  ]),
                ),
                for (var i = 0; i < widget.items.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    child: ListTile(
                      dense: true,
                      selected: i == index,
                      selectedTileColor: AppColors.primary,
                      selectedColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      leading: Icon(widget.items[i].icon, size: 20),
                      title: Text(widget.items[i].label, style: const TextStyle(fontWeight: FontWeight.w600)),
                      onTap: () => setState(() => index = i),
                    ),
                  ),
                const Spacer(),
                ListTile(leading: const Icon(Icons.logout), title: const Text('Keluar'), onTap: widget.onLogout),
                const SizedBox(height: 8),
              ]),
            ),
          ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: page),
        ]),
      );
    }
    final count = widget.items.length <= widget.mobileCount ? widget.items.length : widget.mobileCount - 1;
    final hasMore = widget.items.length > widget.mobileCount;
    final selected = index < count ? index : count;
    return Scaffold(
      body: page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        height: 66,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) async {
          if (hasMore && i == count) {
            final pick = await showModalBottomSheet<int>(
              context: context,
              builder: (c) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (var j = count; j < widget.items.length; j++)
                    ListTile(leading: Icon(widget.items[j].icon), title: Text(widget.items[j].label), onTap: () => Navigator.pop(c, j)),
                  ListTile(leading: const Icon(Icons.logout, color: AppColors.error), title: const Text('Keluar'), onTap: () => Navigator.pop(c, -1)),
                ]),
              ),
            );
            if (pick == -1) widget.onLogout();
            if (pick != null && pick >= 0) setState(() => index = pick);
            return;
          }
          setState(() => index = i);
        },
        destinations: [
          for (var i = 0; i < count; i++) NavigationDestination(icon: Icon(widget.items[i].icon), label: widget.items[i].shortLabel ?? widget.items[i].label),
          if (hasMore) const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Lainnya'),
        ],
      ),
    );
  }
}
