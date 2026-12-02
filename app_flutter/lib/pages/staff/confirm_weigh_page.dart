import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Konfirmasi pesanan online + input berat hasil timbangan (FR08).
class ConfirmWeighPage extends StatefulWidget {
  final String orderId;
  const ConfirmWeighPage({super.key, required this.orderId});

  @override
  State<ConfirmWeighPage> createState() => _ConfirmWeighPageState();
}

class _ConfirmWeighPageState extends State<ConfirmWeighPage> {
  Map? order;
  final ctrls = <String, TextEditingController>{};
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    ApiClient.instance.get('/orders/${widget.orderId}').then((o) {
      for (final i in o['items']) {
        ctrls[i['item_id']] = TextEditingController(text: qty(toNum(i['quantity'])));
      }
      setState(() => order = o);
    }).catchError((Object e) {
      setState(() => error = '$e');
    });
  }

  num _q(String id) => toNum(ctrls[id]!.text.replaceAll(',', '.'));

  Future<void> _confirm() async {
    final items = (order!['items'] as List).map((i) => {'item_id': i['item_id'], 'quantity': _q(i['item_id'])}).toList();
    if (items.any((i) => (i['quantity'] as num) <= 0)) {
      showMsg(context, 'Isi berat/jumlah hasil timbang.', error: true);
      return;
    }
    setState(() => busy = true);
    try {
      final r = await ApiClient.instance.put('/orders/${widget.orderId}/confirm', {'items': items});
      if (mounted) {
        await showSuccess(context, 'Pesanan dikonfirmasi', 'Harga final ${rupiah(r['total_price'])}. Pelanggan sudah mendapat notifikasi.');
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = order;
    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi & Timbang')),
      body: o == null
          ? (error != null ? Center(child: Text(error!)) : const SkeletonPage())
          : PageBody(maxWidth: 720, children: [
              BoxCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${o['no_nota']} · ${o['customer']['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                    StatusBadge(o['order_status']),
                  ]),
                  const SizedBox(height: 4),
                  Text('No HP ${o['customer']['phone']}', style: const TextStyle(color: AppColors.muted)),
                  if (o['pickup_address'] != null) Text('Jemput ${tanggal(o['pickup_schedule'])} · ${o['pickup_address']}', style: const TextStyle(color: AppColors.muted)),
                  if (o['pickup_address'] == null) const Text('Antar sendiri ke outlet', style: TextStyle(color: AppColors.muted)),
                  Text('Estimasi dari pelanggan: ${rupiah(o['total_price'])}', style: const TextStyle(color: AppColors.muted)),
                ]),
              ),
              const SectionTitle('Hasil Timbang'),
              for (final i in o['items'] as List)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BoxCard(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(i['service_name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('Perkiraan ${qty(toNum(i['quantity']))} ${i['unit']} · ${rupiah(i['price_per_unit'])}/${i['unit']}', style: const TextStyle(color: AppColors.muted)),
                        ]),
                      ),
                      SizedBox(
                        width: 130,
                        child: TextField(
                          controller: ctrls[i['item_id']],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(labelText: i['unit'] == 'kg' ? 'Berat aktual' : 'Jumlah', suffixText: i['unit']),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ]),
                  ),
                ),
              BoxCard(
                child: Column(children: [
                  for (final i in o['items'] as List) KV(i['service_name'], rupiah(_q(i['item_id']) * toNum(i['price_per_unit']))),
                  if (toNum(o['delivery_fee']) > 0) KV('Ongkos antar-jemput', rupiah(o['delivery_fee'])),
                  if (o['promo_code'] != null || toNum(o['points_redeemed']) > 0)
                    const KV('Potongan promo/poin', 'dihitung sistem', color: AppColors.secondary),
                ]),
              ),
              const SizedBox(height: 8),
              const Text('Berat dan harga final selalu dari timbangan staff. Perkiraan berat dari pelanggan hanya untuk harga estimasi.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 16),
              PressScale(child: FilledButton.icon(onPressed: busy ? null : _confirm, icon: const Icon(Icons.check), label: Text(busy ? 'Menyimpan...' : 'Konfirmasi & Simpan'))),
            ]),
    );
  }
}
