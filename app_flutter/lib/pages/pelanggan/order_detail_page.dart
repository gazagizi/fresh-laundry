import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/order_widgets.dart';
import 'payment_page.dart';
import 'rating_page.dart';

/// Detail & lacak status pesanan pelanggan (extend: batalkan pesanan).
class OrderDetailPage extends StatefulWidget {
  final String orderId;
  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> with AutoRefresh<OrderDetailPage> {
  @override
  void autoRefresh() => _load();

  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/orders/${widget.orderId}');
    });

  Future<void> _cancel(Map o) async {
    if (!await confirmDialog(context, 'Batalkan pesanan?', 'Pesanan ${o['no_nota']} akan dibatalkan. Potongan poin yang dipakai akan dikembalikan.', ok: 'Batalkan')) return;
    try {
      await ApiClient.instance.put('/orders/${o['order_id']}/cancel');
      if (mounted) showMsg(context, 'Pesanan dibatalkan.');
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: AsyncView<dynamic>(
        future: _future,
        onRetry: _load,
        builder: (o) {
          final Map? lastPayment = o['last_payment'];
          final rejected = o['payment_status'] == 'ditolak' && lastPayment != null ? lastPayment['note'] : null;
          final canCancel = o['can_cancel'] == true && ['belum bayar', 'ditolak'].contains(o['payment_status']);
          return PageBody(maxWidth: 720, onRefresh: () async => _load(), children: [
            BoxCard(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(o['no_nota'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('Dibuat ${tanggal(o['created_at'])}', style: const TextStyle(color: AppColors.muted)),
                    if (o['pickup_address'] != null)
                      Text('Dijemput ${tanggal(o['pickup_schedule'])} · ${o['pickup_address']}', style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
                StatusBadge(o['order_status']),
              ]),
            ),
            if (rejected != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                  child: Text('Bukti bayar ditolak: $rejected. Silakan unggah ulang.', style: const TextStyle(color: AppColors.error)),
                ),
              ),
            const SectionTitle('Status Cucian'),
            StatusTimeline(o),
            const SectionTitle('Rincian'),
            OrderPriceBox(o),
            if (o['rating'] != null) ...[
              const SectionTitle('Rating Kamu'),
              BoxCard(
                child: Row(children: [
                  for (var i = 0; i < 5; i++) Icon(i < toNum(o['rating']['score']) ? Icons.star : Icons.star_border, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(child: Text(o['rating']['review_text'] ?? '')),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              if (o['can_pay'] == true)
                FilledButton.icon(
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(o['payment_status'] == 'ditolak' ? 'Unggah Ulang Bukti' : 'Bayar Sekarang'),
                  onPressed: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentPage(order: o)));
                    _load();
                  },
                ),
              if (o['is_final_price'] == true && o['order_status'] != 'dibatalkan')
                OutlinedButton.icon(icon: const Icon(Icons.receipt_long_outlined), label: const Text('Lihat Nota'), onPressed: () => openReceipt(context, o)),
              if (o['can_rate'] == true)
                FilledButton.icon(
                  icon: const Icon(Icons.star_outline),
                  label: const Text('Beri Rating'),
                  onPressed: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => RatingPage(order: o)));
                    _load();
                  },
                ),
              if (canCancel)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                  icon: const Icon(Icons.close),
                  label: const Text('Batalkan Pesanan'),
                  onPressed: () => _cancel(o),
                ),
            ]),
          ]);
        },
      ),
    );
  }
}
