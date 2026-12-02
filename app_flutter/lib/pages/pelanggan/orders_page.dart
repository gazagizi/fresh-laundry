import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../widgets/common.dart';
import '../../widgets/order_widgets.dart';
import 'order_detail_page.dart';

/// Daftar pesanan aktif dan riwayat (FR10, FR16).
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> with AutoRefresh<OrdersPage> {
  @override
  void autoRefresh() => _load();

  String tab = 'aktif';
  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/orders/history', {'tab': tab});
    });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Saya')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'aktif', label: Text('Aktif')), ButtonSegment(value: 'riwayat', label: Text('Riwayat'))],
            selected: {tab},
            onSelectionChanged: (v) {
              tab = v.first;
              _load();
            },
          ),
        ),
        Expanded(
          child: AsyncView<dynamic>(
            future: _future,
            onRetry: _load,
            builder: (list) => PageBody(onRefresh: () async => _load(), children: [
              if ((list as List).isEmpty) EmptyState(tab == 'aktif' ? 'Belum ada pesanan aktif.' : 'Belum ada riwayat pesanan.'),
              for (final (i, o) in list.indexed)
                OrderCard(o, index: i, onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: o['order_id'])));
                  _load();
                }),
            ]),
          ),
        ),
      ]),
    );
  }
}
