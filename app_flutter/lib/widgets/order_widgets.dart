import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';
import 'common.dart';

/// Kartu ringkas pesanan untuk daftar.
class OrderCard extends StatelessWidget {
  final Map o;
  final VoidCallback onTap;
  final bool showCustomer;
  final int index;
  const OrderCard(this.o, {super.key, required this.onTap, this.showCustomer = false, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final items = (o['items'] as List).map((i) => i['service_name']).join(', ');
    final price = o['is_final_price'] == true ? rupiah(o['total_price']) : 'Estimasi ${rupiah(o['total_price'])}';
    return FadeSlideIn(
      index: index,
      child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: BoxCard(
        onTap: onTap,
        child: Row(children: [
          SoftIcon(o['order_type'] == 'online' ? Icons.delivery_dining : Icons.storefront, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(showCustomer ? '${o['no_nota']} · ${o['customer']['name']}' : o['no_nota'],
                      style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 8),
                StatusBadge(o['order_status']),
              ]),
              const SizedBox(height: 4),
              Text(items, style: const TextStyle(color: AppColors.muted, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Text(price, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                StatusBadge(o['payment_status']),
              ]),
            ]),
          ),
        ]),
      ),
      ),
    );
  }
}

/// Timeline status cucian (FR10).
class StatusTimeline extends StatelessWidget {
  final Map o;
  const StatusTimeline(this.o, {super.key});

  @override
  Widget build(BuildContext context) {
    final logs = (o['status_logs'] as List? ?? []);
    final cancelled = o['order_status'] == 'dibatalkan';
    final pickup = o['pickup_address'] != null;
    final flow = [
      if (o['order_type'] == 'online') 'menunggu konfirmasi',
      'diterima', 'dicuci', 'disetrika', pickup ? 'siap diantar' : 'siap diambil', 'selesai',
    ];
    final steps = cancelled ? [...logs.map((l) => l['status'] as String)] : flow;
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Builder(builder: (c) {
            final log = logs.cast<Map?>().firstWhere((l) => l?['status'] == steps[i], orElse: () => null);
            final done = log != null;
            final last = i == steps.length - 1;
            final color = steps[i] == 'dibatalkan' ? AppColors.error : (done ? AppColors.primary : AppColors.border);
            return FadeSlideIn(
              index: i,
              child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Column(children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: Motion.off(c) ? 1 : 0.4, end: 1),
                    duration: Motion.slow,
                    curve: Curves.easeOutBack,
                    builder: (_, t, child) => Transform.scale(scale: t, child: child),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(color: done ? color : Colors.white, shape: BoxShape.circle, border: Border.all(color: color, width: 2)),
                      child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                    ),
                  ),
                  if (!last) Expanded(child: Container(width: 2, color: done ? color : AppColors.border)),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(statusLabel(steps[i]), style: TextStyle(fontWeight: done ? FontWeight.w700 : FontWeight.w500, color: done ? AppColors.text : AppColors.muted)),
                      if (done)
                        Text('${tanggal(log['timestamp'])}${log['changed_by'] != null ? ' · ${log['changed_by']}' : ''}',
                            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                  ),
                ),
              ]),
              ),
            );
          }),
      ],
    );
  }
}

/// Rincian harga pesanan.
class OrderPriceBox extends StatelessWidget {
  final Map o;
  const OrderPriceBox(this.o, {super.key});

  @override
  Widget build(BuildContext context) {
    final finalPrice = o['is_final_price'] == true;
    return BoxCard(
      child: Column(children: [
        for (final i in o['items'] as List)
          KV('${i['service_name']} ${qty(toNum(i['quantity']))} ${i['unit']} × ${rupiah(i['price_per_unit'])}', rupiah(i['subtotal'])),
        if (toNum(o['delivery_fee']) > 0) KV('Ongkos antar-jemput', rupiah(o['delivery_fee'])),
        if (toNum(o['discount']) > 0)
          KV('Potongan${o['promo_code'] != null ? ' promo ${o['promo_code']}' : ''}${toNum(o['points_redeemed']) > 0 ? ' + poin' : ''}', '-${rupiah(o['discount'])}',
              color: AppColors.secondary),
        const Divider(height: 20),
        KV(finalPrice ? 'Total' : 'Total (estimasi)', rupiah(o['total_price']), bold: true),
        if (!finalPrice)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Harga final ditetapkan setelah cucian ditimbang staff.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
        KV('Status bayar', statusLabel(o['payment_status']), color: statusColor(o['payment_status'])),
      ]),
    );
  }
}

/// Nota PDF: pratinjau/cetak atau bagikan (D14).
Future<void> openReceipt(BuildContext context, Map o, {bool share = false}) async {
  try {
    final bytes = await ApiClient.instance.bytes('/orders/${o['order_id']}/receipt');
    final name = 'Nota-${o['no_nota']}.pdf';
    if (share) {
      await Printing.sharePdf(bytes: bytes, filename: name);
    } else {
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
    }
  } catch (e) {
    if (context.mounted) showMsg(context, '$e', error: true);
  }
}
