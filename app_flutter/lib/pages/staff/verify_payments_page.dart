import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Verifikasi bukti pembayaran transfer/QRIS (FR12).
class VerifyPaymentsPage extends StatefulWidget {
  const VerifyPaymentsPage({super.key});

  @override
  State<VerifyPaymentsPage> createState() => _VerifyPaymentsPageState();
}

class _VerifyPaymentsPageState extends State<VerifyPaymentsPage> with AutoRefresh<VerifyPaymentsPage> {
  @override
  void autoRefresh() => _load();

  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/payments', {'status': 'menunggu'});
    });

  Future<void> _review(Map p) async {
    final note = TextEditingController();
    final action = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${p['no_nota']} · ${p['customer_name']}'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (p['proof_url'] != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: NetImage(p['proof_url'], height: 320, fit: BoxFit.contain)),
              const SizedBox(height: 10),
              KV('Nominal tagihan', rupiah(p['total_price']), bold: true),
              KV('Metode', methodLabel(p)),
              KV('Diunggah', tanggal(p['created_at'])),
              const SizedBox(height: 10),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Alasan jika ditolak')),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, 'reject'), style: TextButton.styleFrom(foregroundColor: AppColors.error), child: const Text('Tolak')),
          FilledButton(onPressed: () => Navigator.pop(c, 'verify'), child: const Text('Terima (Lunas)')),
        ],
      ),
    );
    if (action == null) return;
    try {
      if (action == 'reject' && note.text.trim().isEmpty) {
        if (mounted) showMsg(context, 'Alasan penolakan wajib diisi.', error: true);
        return;
      }
      final r = action == 'verify'
          ? await ApiClient.instance.put('/payments/${p['payment_id']}/verify')
          : await ApiClient.instance.put('/payments/${p['payment_id']}/reject', {'note': note.text.trim()});
      if (mounted) showMsg(context, r['message']);
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Verifikasi Pembayaran'), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
        body: AsyncView<dynamic>(
          future: _future,
          onRetry: _load,
          builder: (list) => PageBody(onRefresh: () async => _load(), children: [
            const Text('Bukti pembayaran transfer/QRIS yang menunggu dicek', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 10),
            if ((list as List).isEmpty) const EmptyState('Tidak ada bukti bayar yang menunggu.', icon: Icons.fact_check_outlined),
            for (final (i, p) in list.indexed)
              FadeSlideIn(index: i, child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BoxCard(
                  onTap: () => _review(p),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(width: 64, height: 64, child: p['proof_url'] != null ? NetImage(p['proof_url'], height: 64) : const Icon(Icons.receipt)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${p['no_nota']} · ${p['customer_name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${methodLabel(p)} · ${rupiah(p['amount'])}', style: const TextStyle(color: AppColors.muted)),
                        Text('Diunggah ${tanggal(p['created_at'])}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                    ),
                    const StatusBadge('menunggu verifikasi', label: 'Menunggu'),
                  ]),
                ),
              )),
          ]),
        ),
      );
}
