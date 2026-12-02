import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Pembayaran: tunai / transfer bank / QRIS + unggah bukti (FR11).
class PaymentPage extends StatefulWidget {
  final Map order;
  const PaymentPage({super.key, required this.order});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Future<dynamic> _future;
  Map? method;
  Uint8List? proof;
  String? proofName;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _future = ApiClient.instance.get('/payment-methods');
  }

  Future<void> _pick() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1600);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      if (mounted) showMsg(context, 'Ukuran gambar maksimal 2 MB.', error: true);
      return;
    }
    setState(() {
      proof = bytes;
      proofName = file.name;
    });
  }

  Future<void> _send() async {
    setState(() => busy = true);
    try {
      final r = await ApiClient.instance.multipart('/payments', {'order_id': widget.order['order_id'], 'method_id': method!['method_id']},
          fileField: 'proof', fileBytes: proof, fileName: proofName);
      if (mounted) {
        await showSuccess(context, 'Bukti bayar terkirim', r['message']);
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
    final o = widget.order;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: AsyncView<dynamic>(
        future: _future,
        onRetry: () => setState(() {
      _future = ApiClient.instance.get('/payment-methods');
    }),
        builder: (methods) => PageBody(maxWidth: 640, children: [
          BoxCard(child: Column(children: [KV('No nota', o['no_nota']), KV('Total bayar', rupiah(o['total_price']), bold: true)])),
          const SectionTitle('Metode Pembayaran'),
          RadioGroup<String>(
            groupValue: method?['method_id'],
            onChanged: (v) => setState(() => method = methods.firstWhere((m) => m['method_id'] == v)),
            child: Column(children: [
              for (final m in methods as List)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BoxCard(
                    padding: EdgeInsets.zero,
                    child: RadioListTile<String>(
                      value: m['method_id'],
                      title: Text(methodLabel(m), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(m['type'] == 'tunai'
                          ? 'Bayar langsung ke staff saat cucian diambil/diantar'
                          : m['type'] == 'qris'
                              ? 'Scan kode QR dari aplikasi bank/e-wallet'
                              : 'a.n. ${m['account_holder'] ?? '-'}'),
                    ),
                  ),
                ),
            ]),
          ),
          if (method != null && method!['type'] == 'transfer') ...[
            const SectionTitle('Info Rekening'),
            BoxCard(
              child: Column(children: [
                KV('Bank', method!['bank_name'] ?? '-'),
                KV('No. rekening', method!['account_number'] ?? '-', bold: true),
                KV('Atas nama', method!['account_holder'] ?? '-'),
              ]),
            ),
          ],
          if (method != null && method!['type'] == 'qris') ...[
            const SectionTitle('Kode QRIS'),
            BoxCard(
              child: method!['qris_url'] != null
                  ? NetImage(method!['qris_url'], height: 260, fit: BoxFit.contain)
                  : const SizedBox(height: 160, child: Center(child: Icon(Icons.qr_code_2, size: 120, color: AppColors.muted))),
            ),
          ],
          if (method != null && method!['type'] == 'tunai')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
                child: const Text('Siapkan uang tunai. Staff akan menandai pesanan Lunas saat menerima pembayaran, jadi tidak perlu unggah bukti.'),
              ),
            ),
          if (method != null && method!['type'] != 'tunai') ...[
            const SectionTitle('Bukti Pembayaran'),
            InkWell(
              onTap: _pick,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: proof == null ? 120 : null,
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary)),
                child: proof == null
                    ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.upload_file, color: AppColors.primary, size: 32),
                        SizedBox(height: 6),
                        Text('Unggah bukti pembayaran (JPG/PNG, maks 2 MB)', style: TextStyle(color: AppColors.primary)),
                      ])
                    : ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(proof!, height: 260, width: double.infinity, fit: BoxFit.contain)),
              ),
            ),
            const SizedBox(height: 16),
            PressScale(child: FilledButton(onPressed: proof == null || busy ? null : _send, child: Text(busy ? 'Mengirim...' : 'Kirim Bukti Bayar'))),
            const SizedBox(height: 6),
            const Text('Setelah dikirim, status bayar menjadi Menunggu Verifikasi sampai dicek staff.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ]),
      ),
    );
  }
}
