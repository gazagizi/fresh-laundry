import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Profil akun (dipakai semua peran): ubah data diri, ubah password, keluar.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final u = s.user ?? {};
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: PageBody(maxWidth: 640, children: [
        BoxCard(
          child: Row(children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.primarySoft,
              child: Text(s.name.isEmpty ? '?' : s.name[0].toUpperCase(), style: const TextStyle(fontSize: 24, color: AppColors.primary, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text([u['phone'], u['email']].where((e) => e != null).join(' · '), style: const TextStyle(color: AppColors.muted)),
                if (u['customer']?['address'] != null) Text(u['customer']['address'], style: const TextStyle(color: AppColors.muted)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        BoxCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Ubah data diri'), trailing: const Icon(Icons.chevron_right), onTap: () => _edit(context, u)),
            const Divider(),
            ListTile(leading: const Icon(Icons.lock_outline), title: const Text('Ubah password'), trailing: const Icon(Icons.chevron_right), onTap: () => _password(context)),
          ]),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
          onPressed: () => context.read<Session>().logout(),
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, Map u) async {
    final name = TextEditingController(text: u['name']);
    final email = TextEditingController(text: u['email'] ?? '');
    final address = TextEditingController(text: u['customer']?['address'] ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ubah data diri'),
        content: SizedBox(
          width: 400,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 10),
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
            if (u['customer'] != null) ...[
              const SizedBox(height: 10),
              TextField(controller: address, maxLines: 2, decoration: const InputDecoration(labelText: 'Alamat')),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ApiClient.instance.put('/me', {'name': name.text.trim(), 'email': email.text.trim().isEmpty ? null : email.text.trim(), 'address': address.text.trim()});
      if (context.mounted) {
        await context.read<Session>().refresh();
        if (context.mounted) showMsg(context, 'Data diri disimpan.');
      }
    } catch (e) {
      if (context.mounted) showMsg(context, '$e', error: true);
    }
  }

  Future<void> _password(BuildContext context) async {
    final old = TextEditingController();
    final baru = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ubah password'),
        content: SizedBox(
          width: 400,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: old, obscureText: true, decoration: const InputDecoration(labelText: 'Password lama')),
            const SizedBox(height: 10),
            TextField(controller: baru, obscureText: true, decoration: const InputDecoration(labelText: 'Password baru (min. 8 karakter)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ApiClient.instance.put('/me/password', {'old_password': old.text, 'new_password': baru.text});
      if (context.mounted) showMsg(context, 'Password berhasil diubah.');
    } catch (e) {
      if (context.mounted) showMsg(context, '$e', error: true);
    }
  }
}
