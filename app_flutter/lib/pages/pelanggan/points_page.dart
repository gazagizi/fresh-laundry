import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Poin member dan tukar poin dari katalog (FR15).
class PointsPage extends StatefulWidget {
  const PointsPage({super.key});

  @override
  State<PointsPage> createState() => _PointsPageState();
}

class _PointsPageState extends State<PointsPage> with AutoRefresh<PointsPage> {
  @override
  void autoRefresh() => _load();

  Future<dynamic>? _future;
  String filter = 'semua';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/points');
    });

  Future<void> _redeem(Map r) async {
    if (!await confirmDialog(context, 'Tukar poin?', 'Tukar ${r['points_required']} poin dengan ${r['reward_name']}? Potongan dipakai otomatis di pesanan berikutnya.', ok: 'Tukar')) return;
    try {
      final res = await ApiClient.instance.post('/points/redeem', {'reward_id': r['reward_id']});
      if (mounted) {
        context.read<Session>().refresh();
        await showSuccess(context, 'Penukaran berhasil', res['message']);
      }
      _load();
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Poin Member')),
      body: AsyncView<dynamic>(
        future: _future,
        onRetry: _load,
        builder: (d) {
          final bal = toNum(d['balance']);
          final history = (d['history'] as List).where((h) => filter == 'semua' || h['type'] == filter).toList();
          return PageBody(maxWidth: 720, onRefresh: () async => _load(), children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.gradient,
                boxShadow: const [BoxShadow(color: Color(0x330284C7), blurRadius: 18, offset: Offset(0, 8))],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Saldo Poin', style: TextStyle(color: Colors.white70)),
                CountUp(bal, format: (v) => '${v.round()} poin', style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700)),
                Text('Dapat 1 poin setiap belanja ${rupiah(d['rupiah_per_point'])}. Poin masuk saat pesanan Lunas.',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
            if (toNum(d['saved_discount']) > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.secondarySoft, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  const Icon(Icons.local_offer, color: AppColors.secondary),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Potongan tersimpan ${rupiah(d['saved_discount'])} akan dipakai otomatis di pesanan berikutnya.')),
                ]),
              ),
            ],
            const SectionTitle('Katalog Penukaran'),
            for (final (i, r) in (d['catalog'] as List).indexed)
              FadeSlideIn(index: i, child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BoxCard(
                  child: Row(children: [
                    const SoftIcon(Icons.card_giftcard),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r['reward_name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('Butuh ${r['points_required']} poin', style: const TextStyle(color: AppColors.muted)),
                      ]),
                    ),
                    bal >= toNum(r['points_required'])
                        ? FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => _redeem(r), child: const Text('Tukar'))
                        : Text('Kurang ${toNum(r['points_required']) - bal}', style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
              )),
            const SectionTitle('Riwayat Poin'),
            Wrap(spacing: 8, children: [
              for (final f in ['semua', 'dapat', 'tukar'])
                ChoiceChip(label: Text(statusLabel(f)), selected: filter == f, onSelected: (_) => setState(() => filter = f)),
            ]),
            const SizedBox(height: 8),
            if (history.isEmpty) const EmptyState('Belum ada riwayat poin.'),
            for (final h in history)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(h['type'] == 'dapat' ? Icons.add_circle_outline : Icons.remove_circle_outline,
                    color: h['type'] == 'dapat' ? AppColors.secondary : AppColors.error),
                title: Text('${h['type'] == 'dapat' ? '+' : '-'}${h['points']} poin', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text([
                  if (h['reward_name'] != null) 'Tukar ${h['reward_name']}',
                  if (h['no_nota'] != null) h['no_nota'],
                  if (h['type'] == 'tukar' && h['used'] == false) 'belum dipakai',
                  tanggal(h['created_at']),
                ].join(' · ')),
              ),
          ]);
        },
      ),
    );
  }
}
