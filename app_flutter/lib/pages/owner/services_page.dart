import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kelola layanan dan harga (FR05).
class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/services', {'all': 1});
    });

  Future<void> _form([Map? s]) async {
    final name = TextEditingController(text: s?['service_name']);
    final price = TextEditingController(text: s == null ? '' : '${toNum(s['price_per_unit']).round()}');
    String category = s?['category'] ?? 'kiloan';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(s == null ? 'Tambah layanan' : 'Ubah layanan'),
          content: SizedBox(
            width: 400,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama layanan')),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [ButtonSegment(value: 'kiloan', label: Text('Kiloan (kg)')), ButtonSegment(value: 'satuan', label: Text('Satuan (pcs)'))],
                selected: {category},
                onSelectionChanged: (v) => set(() => category = v.first),
              ),
              const SizedBox(height: 10),
              TextField(controller: price, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Harga', prefixText: 'Rp', suffixText: category == 'kiloan' ? '/kg' : '/pcs')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final body = {'service_name': name.text.trim(), 'category': category, 'unit': category == 'kiloan' ? 'kg' : 'pcs', 'price_per_unit': toNum(price.text)};
    try {
      s == null ? await ApiClient.instance.post('/services', body) : await ApiClient.instance.put('/services/${s['service_id']}', body);
      if (mounted) showMsg(context, 'Layanan disimpan.');
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  Future<void> _toggle(Map s, bool v) async {
    try {
      await ApiClient.instance.put('/services/${s['service_id']}', {'is_active': v});
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Layanan & Harga')),
        floatingActionButton: FloatingActionButton.extended(onPressed: () => _form(), icon: const Icon(Icons.add), label: const Text('Tambah Layanan')),
        body: AsyncView<dynamic>(
          future: _future,
          onRetry: _load,
          builder: (list) => PageBody(onRefresh: () async => _load(), children: [
            for (final (i, s) in (list as List).indexed)
              FadeSlideIn(index: i, child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BoxCard(
                  onTap: () => _form(s),
                  child: Row(children: [
                    SoftIcon(s['category'] == 'kiloan' ? Icons.scale_outlined : Icons.checkroom_outlined, color: s['is_active'] == true ? AppColors.primary : AppColors.muted, size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s['service_name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${statusLabel(s['category'])} · ${rupiah(s['price_per_unit'])}/${s['unit']}', style: const TextStyle(color: AppColors.muted)),
                      ]),
                    ),
                    Text(s['is_active'] == true ? 'Aktif' : 'Nonaktif', style: TextStyle(color: s['is_active'] == true ? AppColors.secondary : AppColors.muted)),
                    Switch(value: s['is_active'] == true, onChanged: (v) => _toggle(s, v)),
                  ]),
                ),
              )),
            const SizedBox(height: 70),
          ]),
        ),
      );
}
