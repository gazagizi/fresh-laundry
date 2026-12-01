import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../widgets/common.dart';

/// Dialog tambah/ubah pelanggan. Pelanggan baru otomatis dibuatkan akun (password awal = no HP).
Future<Map?> showCustomerForm(BuildContext context, {Map? customer}) async {
  final name = TextEditingController(text: customer?['name']);
  final phone = TextEditingController(text: customer?['phone']);
  final email = TextEditingController(text: customer?['email']);
  final address = TextEditingController(text: customer?['address']);
  return showDialog<Map>(
    context: context,
    builder: (c) {
      bool busy = false;
      return StatefulBuilder(builder: (c, set) {
        Future<void> save() async {
          set(() => busy = true);
          try {
            final body = {
              'name': name.text.trim(),
              'phone': phone.text.trim(),
              'email': email.text.trim().isEmpty ? null : email.text.trim(),
              'address': address.text.trim(),
            };
            final r = customer == null
                ? await ApiClient.instance.post('/customers', body)
                : await ApiClient.instance.put('/customers/${customer['customer_id']}', body);
            if (c.mounted) Navigator.pop(c, r);
          } catch (e) {
            if (c.mounted) showMsg(c, '$e', error: true);
            set(() => busy = false);
          }
        }

        return AlertDialog(
          title: Text(customer == null ? 'Pelanggan baru' : 'Ubah pelanggan'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama')),
                const SizedBox(height: 10),
                TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'No HP')),
                const SizedBox(height: 10),
                TextField(controller: email, decoration: const InputDecoration(labelText: 'Email (opsional)')),
                const SizedBox(height: 10),
                TextField(controller: address, maxLines: 2, decoration: const InputDecoration(labelText: 'Alamat (opsional)')),
                if (customer == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('Akun pelanggan otomatis dibuat. Pelanggan bisa login dengan no HP, password awal = no HP.', style: TextStyle(fontSize: 12)),
                  ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
            FilledButton(onPressed: busy ? null : save, child: const Text('Simpan')),
          ],
        );
      });
    },
  );
}
