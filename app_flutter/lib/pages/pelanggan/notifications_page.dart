import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Daftar notifikasi perubahan status pesanan/pembayaran (FR14).
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _future = ApiClient.instance.get('/notifications').then((v) async {
      await ApiClient.instance.put('/notifications/read');
      return v;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifikasi')),
        body: AsyncView<dynamic>(
          future: _future,
          onRetry: () => setState(() {
      _future = ApiClient.instance.get('/notifications');
    }),
          builder: (d) => PageBody(maxWidth: 720, children: [
            if ((d['data'] as List).isEmpty) const EmptyState('Belum ada notifikasi.', icon: Icons.notifications_none),
            for (final (i, n) in (d['data'] as List).indexed)
              FadeSlideIn(index: i, child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BoxCard(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SoftIcon(n['is_read'] == true ? Icons.notifications_none : Icons.notifications_active, size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n['message'], style: TextStyle(fontWeight: n['is_read'] == true ? FontWeight.w500 : FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(tanggal(n['created_at']), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                    ),
                  ]),
                ),
              )),
          ]),
        ),
      );
}
