import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kelola akun staff: tambah, nonaktifkan, ganti password (FR03).
class StaffAccountsPage extends StatefulWidget {
  const StaffAccountsPage({super.key});

  @override
  State<StaffAccountsPage> createState() => _StaffAccountsPageState();
}

class _StaffAccountsPageState extends State<StaffAccountsPage> {
  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/staff');
    });

  Future<void> _form([Map? s]) async {
    final name = TextEditingController(text: s?['name']);
    final email = TextEditingController(text: s?['email']);
    final phone = TextEditingController(text: s?['phone']);
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s == null ? 'Tambah staff' : 'Ubah staff'),
        content: SizedBox(
          width: 400,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 10),
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 10),
            TextField(controller: phone, decoration: const InputDecoration(labelText: 'No HP')),
            const SizedBox(height: 10),
            TextField(controller: pass, obscureText: true, decoration: InputDecoration(labelText: s == null ? 'Password (min. 8 karakter)' : 'Password baru (kosongkan jika tidak diganti)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final body = {'name': name.text.trim(), 'email': email.text.trim(), 'phone': phone.text.trim(), if (pass.text.isNotEmpty) 'password': pass.text};
    try {
      s == null ? await ApiClient.instance.post('/staff', body) : await ApiClient.instance.put('/staff/${s['user_id']}', body);
      if (mounted) showMsg(context, 'Akun staff disimpan.');
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  Future<void> _toggle(Map s, bool v) async {
    if (!v && !await confirmDialog(context, 'Nonaktifkan akun?', '${s['name']} tidak bisa login lagi, tetapi riwayat datanya tetap tersimpan.', ok: 'Nonaktifkan')) return;
    try {
      await ApiClient.instance.put('/staff/${s['user_id']}', {'is_active': v});
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Akun Staff')),
        floatingActionButton: FloatingActionButton.extended(onPressed: () => _form(), icon: const Icon(Icons.person_add_alt), label: const Text('Tambah Staff')),
        body: AsyncView<dynamic>(
          future: _future,
          onRetry: _load,
          builder: (list) => PageBody(onRefresh: () async => _load(), children: [
            if ((list as List).isEmpty) const EmptyState('Belum ada akun staff.'),
            for (final (i, s) in list.indexed)
              FadeSlideIn(index: i, child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BoxCard(
                  onTap: () => _form(s),
                  child: Row(children: [
                    CircleAvatar(backgroundColor: AppColors.primarySoft, child: Text(s['name'][0], style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${s['email']} · ${s['phone']}', style: const TextStyle(color: AppColors.muted)),
                      ]),
                    ),
                    StatusBadge(s['is_active'] == true ? 'selesai' : 'dibatalkan', label: s['is_active'] == true ? 'Aktif' : 'Nonaktif'),
                    Switch(value: s['is_active'] == true, onChanged: (v) => _toggle(s, v)),
                  ]),
                ),
              )),
            const SizedBox(height: 70),
          ]),
        ),
      );
}
