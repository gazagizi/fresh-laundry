import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;
  bool _busy = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await context.read<Session>().login(_login.text.trim(), _pass.text);
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (!wide) ...[
                const Center(
                  child: CircleAvatar(radius: 40, backgroundColor: AppColors.primarySoft, child: Icon(Icons.local_laundry_service, size: 40, color: AppColors.primary)),
                ),
                const SizedBox(height: 16),
              ],
              const Text('Masuk', style: TextStyle(fontFamily: 'Poppins', fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Gunakan akun Fresh Laundry kamu', style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 24),
              TextFormField(
                controller: _login,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email atau no HP', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _hide = !_hide)),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 24),
              PressScale(
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Masuk'),
                ),
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('Belum punya akun?', style: TextStyle(color: AppColors.muted)),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage())),
                  child: const Text('Daftar'),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );

    if (!wide) return Scaffold(backgroundColor: Colors.white, body: SafeArea(child: form));
    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(children: [
        Expanded(
          child: Container(
            decoration: const BoxDecoration(gradient: AppColors.gradient),
            padding: const EdgeInsets.all(48),
            child: const Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.local_laundry_service, size: 64, color: Colors.white),
              SizedBox(height: 20),
              Text('Fresh Laundry', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              Text('Pesan, pantau, dan bayar laundry dari satu aplikasi.\nPelanggan, staff, dan pemilik masuk dari halaman yang sama.',
                  style: TextStyle(color: Colors.white70, fontSize: 16, height: 1.5)),
            ]),
          ),
        ),
        Expanded(child: form),
      ]),
    );
  }
}
