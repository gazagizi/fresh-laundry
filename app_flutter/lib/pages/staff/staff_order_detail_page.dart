import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/order_widgets.dart';

/// Detail pesanan untuk staff: ubah status (FR09), terima tunai, nota (FR16).
class StaffOrderDetailPage extends StatefulWidget {
  final String orderId;
  const StaffOrderDetailPage({super.key, required this.orderId});

  @override
  State<StaffOrderDetailPage> createState() => _StaffOrderDetailPageState();
}

class _StaffOrderDetailPageState extends State<StaffOrderDetailPage> with AutoRefresh<StaffOrderDetailPage> {
  @override
  void autoRefresh() => _load();

  Future<dynamic>? _future;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/orders/${widget.orderId}');
    });

  Future<void> _run(Future<void> Function() fn) async {
    setState(() => busy = true);
    try {
      await fn();
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _nextStatus(Map o) => _run(() async {
        await ApiClient.instance.put('/orders/${o['order_id']}/status', {'status': o['next_status']});
        if (mounted) showMsg(context, 'Status diubah ke ${statusLabel(o['next_status'])}.');
      });

  Future<void> _cash(Map o) async {
    if (!await confirmDialog(context, 'Terima pembayaran tunai?', 'Tandai ${o['no_nota']} lunas sebesar ${rupiah(o['total_price'])}.', ok: 'Lunas')) return;
    await _run(() async {
      final methods = await ApiClient.instance.get('/payment-methods') as List;
      final cash = methods.firstWhere((m) => m['type'] == 'tunai');
      final r = await ApiClient.instance.multipart('/payments', {'order_id': o['order_id'], 'method_id': cash['method_id']});
      if (mounted) showMsg(context, r['message']);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: AsyncView<dynamic>(
        future: _future,
        onRetry: _load,
        builder: (o) {
          final next = o['next_status'];
          final blockedDone = next == 'selesai' && o['payment_status'] != 'lunas';
          return PageBody(onRefresh: () async => _load(), children: [
            BoxCard(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${o['no_nota']} · ${o['customer']['name']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Text('${o['customer']['phone']} · ${o['order_type'] == 'online' ? 'Online' : 'Konter'}', style: const TextStyle(color: AppColors.muted)),
                    if (o['pickup_address'] != null) Text('Antar-jemput: ${o['pickup_address']}', style: const TextStyle(color: AppColors.muted)),
                    Text('Dibuat ${tanggal(o['created_at'])}', style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
                StatusBadge(o['order_status']),
              ]),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (c, box) {
              final left = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SectionTitle('Rincian'),
                OrderPriceBox(o),
                if (toNum(o['total_actual_weight']) > 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Berat aktual ${qty(toNum(o['total_actual_weight']))} kg', style: const TextStyle(color: AppColors.muted))),
              ]);
              final right = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SectionTitle('Ubah Status'),
                if (next != null)
                  FilledButton.icon(
                    onPressed: busy || blockedDone ? null : () => _nextStatus(o),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text('Ubah ke: ${statusLabel(next)}'),
                  )
                else
                  Text(o['order_status'] == 'selesai' ? 'Pesanan sudah selesai.' : 'Tidak ada perubahan status.', style: const TextStyle(color: AppColors.muted)),
                if (blockedDone) const Padding(padding: EdgeInsets.only(top: 6), child: Text('Pesanan hanya bisa Selesai jika sudah Lunas.', style: TextStyle(color: AppColors.warning))),
                if (o['can_pay'] == true) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(onPressed: busy ? null : () => _cash(o), icon: const Icon(Icons.payments_outlined), label: const Text('Terima Tunai (Lunas)')),
                ],
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => openReceipt(context, o), icon: Icon(kIsWeb ? Icons.print_outlined : Icons.receipt_long_outlined), label: Text(kIsWeb ? 'Cetak / PDF' : 'Lihat Nota'))),
                  const SizedBox(width: 10),
                  Expanded(child: OutlinedButton.icon(onPressed: () => openReceipt(context, o, share: true), icon: const Icon(Icons.share_outlined), label: const Text('Bagikan'))),
                ]),
                const SectionTitle('Riwayat Status'),
                StatusTimeline(o),
              ]);
              if (box.maxWidth < 760) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, right]);
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: left), const SizedBox(width: 24), Expanded(child: right)]);
            }),
          ]);
        },
      ),
    );
  }
}
