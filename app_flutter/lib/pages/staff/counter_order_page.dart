import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/order_widgets.dart';
import 'customer_form.dart';

/// Order konter dengan berat hasil timbang staff (FR06) + nota (FR16).
class CounterOrderPage extends StatefulWidget {
  const CounterOrderPage({super.key});

  @override
  State<CounterOrderPage> createState() => _CounterOrderPageState();
}

class _Line {
  Map? service;
  final qty = TextEditingController();
}

class _CounterOrderPageState extends State<CounterOrderPage> {
  List services = [];
  Map? customer;
  List results = [];
  final search = TextEditingController();
  final promo = TextEditingController();
  final lines = <_Line>[_Line()];
  bool payNow = true;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    try {
      final v = await ApiClient.instance.get('/services');
      setState(() => services = v);
    } catch (_) {}
  }

  Future<void> _search(String q) async {
    if (q.trim().length < 2) {
      setState(() => results = []);
      return;
    }
    final r = await ApiClient.instance.get('/customers', {'search': q.trim()});
    setState(() => results = r);
  }

  num _qty(_Line l) => toNum(l.qty.text.replaceAll(',', '.'));
  num get _subtotal => lines.fold<num>(0, (s, l) => s + (l.service == null ? 0 : _qty(l) * toNum(l.service!['price_per_unit'])));

  Future<void> _submit() async {
    final items = lines.where((l) => l.service != null && _qty(l) > 0).map((l) => {'service_id': l.service!['service_id'], 'quantity': _qty(l)}).toList();
    if (customer == null || items.isEmpty) {
      showMsg(context, 'Pilih pelanggan dan isi layanan beserta berat/jumlahnya.', error: true);
      return;
    }
    setState(() => busy = true);
    try {
      final o = await ApiClient.instance.post('/orders', {
        'customer_id': customer!['customer_id'],
        'items': items,
        'pay_now': payNow,
        'promo_code': promo.text.trim().isEmpty ? null : promo.text.trim(),
      });
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Order ${o['no_nota']} tersimpan'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            KV('Pelanggan', o['customer']['name']),
            KV('Total', rupiah(o['total_price']), bold: true),
            KV('Status bayar', statusLabel(o['payment_status'])),
          ]),
          actions: [
            TextButton(onPressed: () => openReceipt(c, o, share: true), child: const Text('Bagikan nota')),
            FilledButton(onPressed: () => openReceipt(c, o), child: const Text('Cetak nota')),
          ],
        ),
      );
      setState(() {
        customer = null;
        search.clear();
        promo.clear();
        lines
          ..clear()
          ..add(_Line());
      });
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final left = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Pelanggan'),
      if (customer != null)
        BoxCard(
          child: Row(children: [
            const Icon(Icons.person, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Text('${customer!['name']} · ${customer!['phone']}', style: const TextStyle(fontWeight: FontWeight.w700))),
            TextButton(onPressed: () => setState(() => customer = null), child: const Text('Ganti')),
          ]),
        )
      else ...[
        TextField(controller: search, decoration: const InputDecoration(hintText: 'Cari nama / no HP pelanggan', prefixIcon: Icon(Icons.search)), onChanged: _search),
        for (final c in results.take(5))
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(c['name']),
            subtitle: Text(c['phone']),
            onTap: () => setState(() {
              customer = c;
              results = [];
            }),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.person_add_alt),
            label: const Text('Pelanggan baru (buat akun: nama + no HP)'),
            onPressed: () async {
              final c = await showCustomerForm(context);
              if (c != null) setState(() => customer = c);
            },
          ),
        ),
      ],
      const SectionTitle('Layanan'),
      for (var i = 0; i < lines.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<String>(
                initialValue: lines[i].service?['service_id'],
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Jenis layanan'),
                items: [
                  for (final s in services)
                    DropdownMenuItem(value: s['service_id'] as String, child: Text('${s['service_name']} (${rupiah(s['price_per_unit'])}/${s['unit']})')),
                ],
                onChanged: (v) => setState(() => lines[i].service = services.firstWhere((s) => s['service_id'] == v)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: lines[i].qty,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Berat/jumlah', suffixText: lines[i].service?['unit'] ?? ''),
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (lines.length > 1) IconButton(onPressed: () => setState(() => lines.removeAt(i)), icon: const Icon(Icons.delete_outline, color: AppColors.error)),
          ]),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(onPressed: () => setState(() => lines.add(_Line())), icon: const Icon(Icons.add), label: const Text('Tambah layanan lain')),
      ),
      TextField(controller: promo, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Kode promo (opsional)')),
    ]);

    final right = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Ringkasan'),
      BoxCard(
        child: Column(children: [
          for (final l in lines.where((l) => l.service != null && _qty(l) > 0))
            KV('${l.service!['service_name']} ${qty(_qty(l))} ${l.service!['unit']}', rupiah(_qty(l) * toNum(l.service!['price_per_unit']))),
          const Divider(height: 20),
          KV('Subtotal', rupiah(_subtotal), bold: true),
          const Text('Promo dan potongan poin tersimpan dihitung otomatis oleh sistem.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ),
      const SectionTitle('Pembayaran'),
      RadioGroup<bool>(
        groupValue: payNow,
        onChanged: (v) => setState(() => payNow = v ?? true),
        child: const Column(children: [
          RadioListTile<bool>(value: true, title: Text('Bayar sekarang (Tunai)'), subtitle: Text('Langsung Lunas')),
          RadioListTile<bool>(value: false, title: Text('Bayar nanti'), subtitle: Text('Status: Belum Bayar')),
        ]),
      ),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: busy ? null : _submit, icon: const Icon(Icons.save_outlined), label: Text(busy ? 'Menyimpan...' : 'Simpan & Cetak Nota')),
    ]);

    return Scaffold(
      appBar: AppBar(title: const Text('Order Konter')),
      body: PageBody(children: [
        LayoutBuilder(builder: (c, box) {
          if (box.maxWidth < 760) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, right]);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: left), const SizedBox(width: 24), Expanded(flex: 2, child: right)]);
        }),
      ]),
    );
  }
}
