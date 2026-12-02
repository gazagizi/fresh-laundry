import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Pesan layanan laundry (FR07) dalam 3 langkah: layanan, pengambilan, konfirmasi.
class OrderCreatePage extends StatefulWidget {
  const OrderCreatePage({super.key});

  @override
  State<OrderCreatePage> createState() => _OrderCreatePageState();
}

class _Line {
  Map? service;
  final qty = TextEditingController();
}

class _OrderCreatePageState extends State<OrderCreatePage> {
  int step = 0;
  List services = [];
  String category = 'kiloan';
  final lines = <_Line>[_Line()];
  bool pickup = true;
  final address = TextEditingController();
  final promo = TextEditingController();
  String? appliedPromo;
  DateTime date = DateTime.now().add(const Duration(days: 1));
  String? slot;
  Map? estimate;
  String? estimateError;
  bool busy = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    address.text = context.read<Session>().user?['customer']?['address'] ?? '';
    ApiClient.instance.get('/services').then((v) => setState(() => services = v));
  }

  List<Map<String, dynamic>> get _items => lines
      .where((l) => l.service != null && toNum(l.qty.text.replaceAll(',', '.')) > 0)
      .map((l) => {'service_id': l.service!['service_id'], 'quantity': toNum(l.qty.text.replaceAll(',', '.'))})
      .toList();

  void _estimateLater() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _estimate);
  }

  Future<void> _estimate() async {
    if (_items.isEmpty) {
      setState(() => estimate = null);
      return;
    }
    try {
      final r = await ApiClient.instance.post('/orders/estimate', {'items': _items, 'pickup': pickup, 'promo_code': appliedPromo});
      setState(() {
        estimate = r;
        estimateError = null;
        slot ??= (r['pickup_slots'] as List).first;
      });
    } catch (e) {
      setState(() => estimateError = '$e');
      if (appliedPromo != null && '$e'.toLowerCase().contains('promo')) {
        appliedPromo = null;
        _estimate();
      }
    }
  }

  Future<void> _submit() async {
    setState(() => busy = true);
    try {
      final body = {
        'items': _items,
        'pickup': pickup,
        'promo_code': appliedPromo,
        if (pickup) 'pickup_address': address.text.trim(),
        if (pickup) 'pickup_date': '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        if (pickup) 'pickup_slot': slot,
      };
      final r = await ApiClient.instance.post('/orders', body);
      if (mounted) {
        await showSuccess(context, 'Pesanan terkirim', 'Pesanan ${r['no_nota']} menunggu konfirmasi staff.');
        if (mounted) Navigator.pop(context, r);
      }
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool get _canNext {
    if (step == 0) return _items.isNotEmpty && estimateError == null;
    if (step == 1) return !pickup || (address.text.trim().isNotEmpty && slot != null);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Pilih Layanan', 'Pengambilan Cucian', 'Konfirmasi'];
    return Scaffold(
      appBar: AppBar(title: Text('Pesan Laundry (${step + 1}/3)')),
      body: PageBody(maxWidth: 640, children: [
        Row(children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: Container(
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(color: i <= step ? AppColors.primary : AppColors.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        Text('Langkah ${step + 1} dari 3 · ${titles[step]}', style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        if (step == 0) ..._stepService(),
        if (step == 1) ..._stepPickup(),
        if (step == 2) ..._stepConfirm(),
        const SizedBox(height: 20),
        Row(children: [
          if (step > 0) Expanded(child: OutlinedButton(onPressed: () => setState(() => step--), child: const Text('Kembali'))),
          if (step > 0) const SizedBox(width: 12),
          Expanded(
            child: PressScale(child: FilledButton(
              onPressed: !_canNext || busy
                  ? null
                  : () {
                      if (step < 2) {
                        setState(() => step++);
                        _estimate();
                      } else {
                        _submit();
                      }
                    },
              child: Text(step < 2 ? 'Lanjut' : (busy ? 'Mengirim...' : 'Kirim Pesanan')),
            )),
          ),
        ]),
      ]),
    );
  }

  List<Widget> _stepService() {
    final filtered = services.where((s) => s['category'] == category).toList();
    return [
      Wrap(spacing: 8, children: [
        for (final c in ['kiloan', 'satuan'])
          ChoiceChip(label: Text(c == 'kiloan' ? 'Kiloan' : 'Satuan'), selected: category == c, onSelected: (_) => setState(() => category = c)),
      ]),
      const SizedBox(height: 12),
      for (var i = 0; i < lines.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: BoxCard(
            child: Column(children: [
              DropdownButtonFormField<String>(
                initialValue: lines[i].service?['service_id'],
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Layanan'),
                items: [
                  for (final s in services.where((s) => s['category'] == category || s['service_id'] == lines[i].service?['service_id']))
                    DropdownMenuItem(value: s['service_id'] as String, child: Text('${s['service_name']} · ${rupiah(s['price_per_unit'])}/${s['unit']}')),
                ],
                onChanged: (v) {
                  setState(() => lines[i].service = services.firstWhere((s) => s['service_id'] == v));
                  _estimateLater();
                },
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: lines[i].qty,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: lines[i].service?['unit'] == 'pcs' ? 'Jumlah (pcs)' : 'Perkiraan berat (kg)',
                      suffixText: lines[i].service?['unit'] ?? 'kg',
                    ),
                    onChanged: (_) => _estimateLater(),
                  ),
                ),
                if (lines.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.error),
                    onPressed: () {
                      setState(() => lines.removeAt(i));
                      _estimateLater();
                    },
                  ),
              ]),
            ]),
          ),
        ),
      if (filtered.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(onPressed: () => setState(() => lines.add(_Line())), icon: const Icon(Icons.add), label: const Text('Tambah layanan lain')),
        ),
      if (estimateError != null) Text(estimateError!, style: const TextStyle(color: AppColors.error)),
      if (estimate != null)
        BoxCard(
          child: Column(children: [
            KV('Harga estimasi', rupiah(estimate!['subtotal']), bold: true),
            const SizedBox(height: 4),
            const Text('Harga final dihitung dari berat hasil timbangan staff.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
    ];
  }

  List<Widget> _stepPickup() {
    final slots = (estimate?['pickup_slots'] as List?) ?? ['08.00-10.00', '10.00-12.00', '13.00-15.00', '15.00-17.00'];
    return [
      RadioGroup<bool>(
        groupValue: pickup,
        onChanged: (v) {
          setState(() => pickup = v ?? true);
          _estimate();
        },
        child: Column(children: [
          BoxCard(
            padding: EdgeInsets.zero,
            child: const RadioListTile<bool>(value: false, title: Text('Antar sendiri ke outlet'), subtitle: Text('Datang ke Fresh Laundry · tanpa ongkos')),
          ),
          const SizedBox(height: 8),
          BoxCard(
            padding: EdgeInsets.zero,
            child: RadioListTile<bool>(
              value: true,
              title: const Text('Antar-jemput oleh staff'),
              subtitle: Text('Ongkos tetap ${rupiah(estimate?['delivery_fee'] ?? 5000)}'),
            ),
          ),
        ]),
      ),
      if (pickup) ...[
        const SizedBox(height: 16),
        TextField(controller: address, maxLines: 2, decoration: const InputDecoration(labelText: 'Alamat penjemputan'), onChanged: (_) => setState(() {})),
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final d = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30)), initialDate: date);
            if (d != null) setState(() => date = d);
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Tanggal jemput', suffixIcon: Icon(Icons.calendar_month_outlined)),
            child: Text(tanggal(date.toIso8601String(), jam: false)),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Jam jemput', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in slots) ChoiceChip(label: Text('$s'), selected: slot == s, onSelected: (_) => setState(() => slot = '$s')),
        ]),
      ],
    ];
  }

  List<Widget> _stepConfirm() {
    final e = estimate;
    return [
      BoxCard(
        child: Column(children: [
          for (final i in (e?['items'] as List? ?? [])) KV('${i['service_name']} ${qty(toNum(i['quantity']))} ${i['unit']}', rupiah(i['subtotal'])),
          KV('Pengambilan', pickup ? 'Dijemput staff' : 'Antar sendiri'),
          if (pickup) KV('Jadwal', '${tanggal(date.toIso8601String(), jam: false)}, $slot'),
          if (pickup) KV('Alamat', address.text),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: TextField(controller: promo, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Kode promo (opsional)'))),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: () async {
            appliedPromo = promo.text.trim().isEmpty ? null : promo.text.trim();
            await _estimate();
            if (mounted && appliedPromo != null && estimateError == null) showMsg(context, 'Promo $appliedPromo dipakai.');
          },
          child: const Text('Pakai'),
        ),
      ]),
      if (estimateError != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(estimateError!, style: const TextStyle(color: AppColors.error))),
      const SizedBox(height: 12),
      if (e != null)
        BoxCard(
          child: Column(children: [
            KV('Perkiraan subtotal', rupiah(e['subtotal'])),
            if (toNum(e['promo_discount']) > 0) KV('Promo $appliedPromo', '-${rupiah(e['promo_discount'])}', color: AppColors.secondary),
            if (toNum(e['point_discount']) > 0) KV('Potongan poin', '-${rupiah(e['point_discount'])}', color: AppColors.secondary),
            if (toNum(e['delivery_fee']) > 0) KV('Ongkos antar-jemput', rupiah(e['delivery_fee'])),
            const Divider(height: 20),
            KV('Total perkiraan', rupiah(e['total']), bold: true),
          ]),
        ),
      const SizedBox(height: 8),
      const Text('Potongan poin berasal dari penukaran di menu Poin yang belum terpakai, dan dipakai otomatis di pesanan ini.',
          style: TextStyle(color: AppColors.muted, fontSize: 12)),
    ];
  }
}
