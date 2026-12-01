import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _address = TextEditingController();
  bool _busy = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await context.read<Session>().register({
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'password': _pass.text,
        'address': _address.text.trim(),
      });
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String? req(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: Form(
        key: _form,
        child: PageBody(maxWidth: 480, children: [
          const Text('Isi data diri untuk membuat akun pelanggan.', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Nama lengkap'), validator: req),
          const SizedBox(height: 12),
          TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'No HP / WhatsApp'), validator: req),
          const SizedBox(height: 12),
          TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (opsional)')),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password', helperText: 'Minimal 8 karakter'),
            validator: (v) => (v == null || v.length < 8) ? 'Password minimal 8 karakter' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _address, maxLines: 2, decoration: const InputDecoration(labelText: 'Alamat (untuk antar-jemput)')),
          const SizedBox(height: 24),
          FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Memproses...' : 'Daftar')),
        ]),
      ),
    );
  }
}
