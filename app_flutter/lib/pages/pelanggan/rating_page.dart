import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Rating & ulasan setelah pesanan selesai (FR19).
class RatingPage extends StatefulWidget {
  final Map order;
  const RatingPage({super.key, required this.order});

  @override
  State<RatingPage> createState() => _RatingPageState();
}

class _RatingPageState extends State<RatingPage> {
  int score = 5;
  final review = TextEditingController();
  final tags = <String>{};
  bool busy = false;

  Future<void> _send() async {
    setState(() => busy = true);
    try {
      final text = [...tags, if (review.text.trim().isNotEmpty) review.text.trim()].join('. ');
      final r = await ApiClient.instance.post('/orders/${widget.order['order_id']}/rating', {'score': score, 'review_text': text.isEmpty ? null : text});
      if (mounted) {
        showMsg(context, r['message']);
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Beri Rating')),
        body: PageBody(maxWidth: 560, children: [
          BoxCard(child: Text('${widget.order['no_nota']} · Selesai', style: const TextStyle(fontWeight: FontWeight.w700))),
          const SizedBox(height: 20),
          const Text('Bagaimana layanan kami?', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                iconSize: 40,
                onPressed: () => setState(() => score = i),
                icon: Icon(i <= score ? Icons.star_rounded : Icons.star_border_rounded, color: AppColors.warning),
              ),
          ]),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            for (final t in ['Bersih', 'Wangi', 'Tepat waktu', 'Ramah'])
              FilterChip(label: Text(t), selected: tags.contains(t), onSelected: (v) => setState(() => v ? tags.add(t) : tags.remove(t))),
          ]),
          const SizedBox(height: 16),
          TextField(controller: review, maxLines: 4, decoration: const InputDecoration(labelText: 'Ulasan (opsional)', alignLabelWithHint: true)),
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : _send, child: Text(busy ? 'Mengirim...' : 'Kirim Rating')),
        ]),
      );
}
