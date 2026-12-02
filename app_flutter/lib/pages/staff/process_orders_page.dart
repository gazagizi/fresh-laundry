import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/order_widgets.dart';
import 'confirm_weigh_page.dart';
import 'staff_order_detail_page.dart';

/// Halaman utama staff: Proses Pesanan (konfirmasi + timbang + update status).
class ProcessOrdersPage extends StatefulWidget {
  const ProcessOrdersPage({super.key});

  @override
  State<ProcessOrdersPage> createState() => _ProcessOrdersPageState();
}

class _ProcessOrdersPageState extends State<ProcessOrdersPage> with AutoRefresh<ProcessOrdersPage> {
  @override
  void autoRefresh() => _load();

  static const filters = {
    'aktif': 'Semua aktif',
    'menunggu konfirmasi': 'Menunggu Konfirmasi',
    'diterima': 'Diterima',
    'dicuci': 'Dicuci',
    'disetrika': 'Disetrika',
    'siap diambil': 'Siap Diambil',
    'siap diantar': 'Siap Diantar',
    'selesai': 'Selesai',
    'dibatalkan': 'Dibatalkan',
  };
  String status = 'aktif';
  final search = TextEditingController();
  Future<dynamic>? _future;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/orders', {'status': status, 'search': search.text.trim()});
    });

  Future<void> _open(Map o) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => o['order_status'] == 'menunggu konfirmasi' ? ConfirmWeighPage(orderId: o['order_id']) : StaffOrderDetailPage(orderId: o['order_id']),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<Session>().name.split(' ').first;
    return Scaffold(
      appBar: AppBar(title: const Text('Proses Pesanan'), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
      body: AsyncView<dynamic>(
        future: _future,
        onRetry: _load,
        builder: (d) {
          final sum = d['summary'];
          final list = d['data'] as List;
          return PageBody(onRefresh: () async => _load(), children: [
            GreetingHeader(name),
            StatGrid(children: [
              StatCard('Menunggu konfirmasi', '', Icons.pending_actions, highlight: true, number: toNum(sum['menunggu_konfirmasi']), format: (v) => '${v.round()}'),
              StatCard('Sedang diproses', '', Icons.local_laundry_service, number: toNum(sum['diproses']), format: (v) => '${v.round()}'),
              StatCard('Siap diambil/diantar', '', Icons.inventory_2_outlined, color: AppColors.secondary, number: toNum(sum['siap']), format: (v) => '${v.round()}'),
              StatCard('Menunggu verifikasi', '', Icons.receipt_outlined, color: AppColors.warning, number: toNum(sum['menunggu_verifikasi']), format: (v) => '${v.round()}'),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: search,
              decoration: const InputDecoration(hintText: 'Cari no nota / nama pelanggan', prefixIcon: Icon(Icons.search)),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), _load);
              },
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final e in filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: status == e.key,
                      onSelected: (_) {
                        status = e.key;
                        _load();
                      },
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            if (list.isEmpty) const EmptyState('Tidak ada pesanan.'),
            for (final (i, o) in list.indexed) OrderCard(o, index: i, showCustomer: true, onTap: () => _open(o)),
          ]);
        },
      ),
    );
  }
}
