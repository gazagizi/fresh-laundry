import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Menu Pengaturan pemilik: Promo (FR20), Katalog Poin (FR15), Metode Bayar (FR13).
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/settings');
    });

  Future<(Uint8List, String)?> _pickImage() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
    if (f == null) return null;
    final b = await f.readAsBytes();
    if (b.length > 2 * 1024 * 1024) {
      if (mounted) showMsg(context, 'Ukuran gambar maksimal 2 MB.', error: true);
      return null;
    }
    return (b, f.name);
  }

  Future<void> _save(String jenis, String? id, Map<String, String> fields, {String? fileField, (Uint8List, String)? file}) async {
    try {
      await ApiClient.instance.multipart('/settings/$jenis${id == null ? '' : '/$id'}', fields, fileField: fileField, fileBytes: file?.$1, fileName: file?.$2);
      if (mounted) showMsg(context, 'Pengaturan disimpan.');
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  // ---------------- Promo ----------------
  Future<void> _promoForm([Map? p]) async {
    final code = TextEditingController(text: p?['promo_code']);
    final pct = TextEditingController(text: p == null ? '' : qty(toNum(p['discount_percentage'])));
    DateTime until = p == null ? DateTime.now().add(const Duration(days: 30)) : DateTime.parse(p['valid_until']);
    (Uint8List, String)? banner;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(p == null ? 'Tambah promo' : 'Ubah promo'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: code, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Kode voucher')),
                const SizedBox(height: 10),
                TextField(controller: pct, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Diskon', suffixText: '%')),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Berlaku sampai'),
                  subtitle: Text(tanggal(until.toIso8601String(), jam: false)),
                  trailing: const Icon(Icons.calendar_month_outlined),
                  onTap: () async {
                    final d = await showDatePicker(context: c, firstDate: DateTime(2025), lastDate: DateTime(2030), initialDate: until);
                    if (d != null) set(() => until = d);
                  },
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final b = await _pickImage();
                    if (b != null) set(() => banner = b);
                  },
                  icon: const Icon(Icons.image_outlined),
                  label: Text(banner == null ? 'Pilih banner (opsional)' : banner!.$2),
                ),
                if (banner != null) Padding(padding: const EdgeInsets.only(top: 8), child: Image.memory(banner!.$1, height: 100)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _save('promo', p?['promo_id'], {
      'promo_code': code.text.trim(),
      'discount_percentage': pct.text.trim(),
      'valid_until': '${until.year}-${until.month.toString().padLeft(2, '0')}-${until.day.toString().padLeft(2, '0')}',
    }, fileField: banner == null ? null : 'banner', file: banner);
  }

  Future<void> _deletePromo(Map p) async {
    if (!await confirmDialog(context, 'Hapus promo?', 'Promo ${p['promo_code']} akan dihapus.', ok: 'Hapus')) return;
    try {
      await ApiClient.instance.delete('/settings/promo/${p['promo_id']}');
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  // ---------------- Katalog poin ----------------
  Future<void> _rewardForm([Map? r]) async {
    final name = TextEditingController(text: r?['reward_name']);
    final pts = TextEditingController(text: r == null ? '' : '${r['points_required']}');
    final val = TextEditingController(text: r == null ? '' : '${toNum(r['discount_value']).round()}');
    bool active = r?['is_active'] ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(r == null ? 'Tambah hadiah' : 'Ubah hadiah'),
          content: SizedBox(
            width: 400,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama hadiah', hintText: 'Potongan Rp5.000')),
              const SizedBox(height: 10),
              TextField(controller: pts, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Poin yang dibutuhkan')),
              const SizedBox(height: 10),
              TextField(controller: val, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nilai potongan', prefixText: 'Rp')),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Aktif'), value: active, onChanged: (v) => set(() => active = v)),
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
    await _save('reward', r?['reward_id'], {'reward_name': name.text.trim(), 'points_required': pts.text.trim(), 'discount_value': val.text.trim(), 'is_active': active ? '1' : '0'});
  }

  // ---------------- Metode bayar ----------------
  Future<void> _methodForm([Map? m]) async {
    String type = m?['type'] ?? 'transfer';
    final bank = TextEditingController(text: m?['bank_name']);
    final number = TextEditingController(text: m?['account_number']);
    final holder = TextEditingController(text: m?['account_holder'] ?? 'Fresh Laundry');
    bool active = m?['is_active'] ?? true;
    (Uint8List, String)? qris;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(m == null ? 'Tambah metode bayar' : 'Ubah metode bayar'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SegmentedButton<String>(
                  segments: const [ButtonSegment(value: 'tunai', label: Text('Tunai')), ButtonSegment(value: 'transfer', label: Text('Transfer')), ButtonSegment(value: 'qris', label: Text('QRIS'))],
                  selected: {type},
                  onSelectionChanged: (v) => set(() => type = v.first),
                ),
                const SizedBox(height: 10),
                if (type == 'transfer') ...[
                  TextField(controller: bank, decoration: const InputDecoration(labelText: 'Nama bank')),
                  const SizedBox(height: 10),
                  TextField(controller: number, decoration: const InputDecoration(labelText: 'Nomor rekening')),
                  const SizedBox(height: 10),
                ],
                TextField(controller: holder, decoration: const InputDecoration(labelText: 'Atas nama')),
                if (type == 'qris') ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await _pickImage();
                      if (b != null) set(() => qris = b);
                    },
                    icon: const Icon(Icons.qr_code_2),
                    label: Text(qris == null ? 'Unggah gambar QRIS (JPG/PNG)' : qris!.$2),
                  ),
                  if (qris != null) Padding(padding: const EdgeInsets.only(top: 8), child: Image.memory(qris!.$1, height: 140)),
                ],
                SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Aktif (tampil di halaman pembayaran)'), value: active, onChanged: (v) => set(() => active = v)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _save('payment-method', m?['method_id'], {
      'type': type,
      if (type == 'transfer') 'bank_name': bank.text.trim(),
      if (type == 'transfer') 'account_number': number.text.trim(),
      'account_holder': holder.text.trim(),
      'is_active': active ? '1' : '0',
    }, fileField: qris == null ? null : 'qris', file: qris);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengaturan'),
          bottom: const TabBar(tabs: [Tab(text: 'Promo'), Tab(text: 'Katalog Poin'), Tab(text: 'Metode Bayar')]),
        ),
        body: AsyncView<dynamic>(
          future: _future,
          onRetry: _load,
          builder: (d) => TabBarView(children: [
            _promoTab(d['promos'] as List),
            _rewardTab(d['rewards'] as List, d['config']),
            _methodTab(d['payment_methods'] as List),
          ]),
        ),
      ),
    );
  }

  Widget _addButton(String label, VoidCallback onTap) =>
      Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: onTap, icon: const Icon(Icons.add), label: Text(label)));

  Widget _promoTab(List promos) => PageBody(onRefresh: () async => _load(), children: [
        _addButton('Tambah Promo', () => _promoForm()),
        const SizedBox(height: 12),
        if (promos.isEmpty) const EmptyState('Belum ada promo.'),
        for (final p in promos)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BoxCard(
              onTap: () => _promoForm(p),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p['promo_code'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('Diskon ${qty(toNum(p['discount_percentage']))}% · berlaku s/d ${tanggal(p['valid_until'], jam: false)}', style: const TextStyle(color: AppColors.muted)),
                    ]),
                  ),
                  StatusBadge(p['is_valid'] == true ? 'selesai' : 'dibatalkan', label: p['is_valid'] == true ? 'Aktif' : 'Berakhir'),
                  IconButton(onPressed: () => _deletePromo(p), icon: const Icon(Icons.delete_outline, color: AppColors.error)),
                ]),
                if (p['banner_url'] != null) Padding(padding: const EdgeInsets.only(top: 10), child: ClipRRect(borderRadius: BorderRadius.circular(8), child: NetImage(p['banner_url'], height: 110))),
              ]),
            ),
          ),
      ]);

  Widget _rewardTab(List rewards, Map config) => PageBody(onRefresh: () async => _load(), children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
          child: Text('Aturan dapat poin: 1 poin setiap belanja ${rupiah(config['rupiah_per_point'])} (konfigurasi aplikasi). '
              'Ongkos antar-jemput tetap ${rupiah(config['delivery_fee'])}.'),
        ),
        const SizedBox(height: 12),
        _addButton('Tambah Hadiah', () => _rewardForm()),
        const SizedBox(height: 12),
        for (final r in rewards)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BoxCard(
              onTap: () => _rewardForm(r),
              child: Row(children: [
                const Icon(Icons.card_giftcard, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r['reward_name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${r['points_required']} poin · potongan ${rupiah(r['discount_value'])}', style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
                StatusBadge(r['is_active'] == true ? 'selesai' : 'dibatalkan', label: r['is_active'] == true ? 'Aktif' : 'Nonaktif'),
              ]),
            ),
          ),
      ]);

  Widget _methodTab(List methods) => PageBody(onRefresh: () async => _load(), children: [
        _addButton('Tambah Metode', () => _methodForm()),
        const SizedBox(height: 12),
        for (final m in methods)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BoxCard(
              onTap: () => _methodForm(m),
              child: Row(children: [
                Icon(m['type'] == 'qris' ? Icons.qr_code_2 : (m['type'] == 'tunai' ? Icons.payments_outlined : Icons.account_balance), color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(methodLabel(m), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      m['type'] == 'transfer'
                          ? '${m['account_number']} a.n. ${m['account_holder'] ?? '-'}'
                          : m['type'] == 'qris'
                              ? (m['qris_url'] == null ? 'Gambar QRIS belum diunggah' : 'Gambar QRIS tersedia')
                              : 'Dibayar langsung ke staff',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ]),
                ),
                StatusBadge(m['is_active'] == true ? 'selesai' : 'dibatalkan', label: m['is_active'] == true ? 'Aktif' : 'Nonaktif'),
              ]),
            ),
          ),
      ]);
}
