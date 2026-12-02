import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/order_widgets.dart';
import 'notifications_page.dart';
import 'order_create_page.dart';
import 'order_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with AutoRefresh<HomePage> {
  @override
  void autoRefresh() => _load();

  Future<List>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _future = Future.wait([
        ApiClient.instance.get('/orders/history', {'tab': 'aktif'}),
        ApiClient.instance.get('/services'),
        ApiClient.instance.get('/promos'),
        ApiClient.instance.get('/notifications'),
      ]);
    });
    // Saldo poin diperbarui di belakang layar tanpa menahan tampilan
    _future!.then((_) => mounted ? context.read<Session>().refresh() : null).catchError((_) {});
  }

  Future<void> _openOrder() async {
    final created = await Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderCreatePage()));
    if (created != null && mounted) {
      _load();
      Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: created['order_id'])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [
          FutureBuilder<List>(
            future: _future,
            builder: (c, snap) {
              final unread = snap.hasData ? toNum(snap.data![3]['unread']) : 0;
              return IconButton(
                icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_outlined)),
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
                  _load();
                },
              );
            },
          ),
        ],
      ),
      body: AsyncView<List>(
        future: _future,
        onRetry: _load,
        builder: (d) {
          final active = d[0] as List;
          final services = d[1] as List;
          final promos = d[2] as List;
          return PageBody(onRefresh: () async => _load(), children: [
            GreetingHeader(s.name.split(' ').first, subtitle: 'Mau cuci apa hari ini?'),
            StatGrid(children: [
              StatCard('Poin member', '', Icons.stars,
                  highlight: true, number: toNum(s.user?['customer']?['points']), format: (v) => '${v.round()} poin'),
              StatCard('Pesanan aktif', '', Icons.local_laundry_service, number: active.length, format: (v) => '${v.round()}'),
            ]),
            const SizedBox(height: 14),
            PressScale(child: FilledButton.icon(onPressed: _openOrder, icon: const Icon(Icons.add), label: const Text('Pesan Laundry'))),
            if (promos.isNotEmpty) ...[
              const SectionTitle('Promo'),
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: promos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (c, i) => _PromoCard(promos[i]),
                ),
              ),
            ],
            SectionTitle('Pesanan Aktif', trailing: active.isEmpty ? null : Text('${active.length} pesanan', style: const TextStyle(color: AppColors.muted))),
            if (active.isEmpty) const EmptyState('Belum ada pesanan aktif.', icon: Icons.local_laundry_service_outlined),
            for (final (i, o) in active.take(3).indexed)
              OrderCard(o, index: i, onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: o['order_id'])));
                _load();
              }),
            const SectionTitle('Layanan & Harga'),
            for (final (i, sv) in services.indexed)
              FadeSlideIn(
                index: i,
                child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BoxCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    SoftIcon(sv['category'] == 'kiloan' ? Icons.scale_outlined : Icons.checkroom_outlined, size: 18),
                    const SizedBox(width: 12),
                    Expanded(child: Text(sv['service_name'], style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text('${rupiah(sv['price_per_unit'])} / ${sv['unit']}', style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
              ),
              ),
          ]);
        },
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  final Map p;
  const _PromoCard(this.p);

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 260,
          child: p['banner_url'] != null
              ? NetImage(p['banner_url'], height: 120)
              : Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.secondary])),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('Diskon ${qty(toNum(p['discount_percentage']))}%', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    Text('Kode: ${p['promo_code']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    Text('Berlaku s/d ${tanggal(p['valid_until'], jam: false)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                ),
        ),
      );
}
