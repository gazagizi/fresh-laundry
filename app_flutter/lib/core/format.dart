import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'theme.dart';

final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

String rupiah(num? v) => _rp.format(v ?? 0);

String qty(num? v) {
  if (v == null) return '-';
  final s = v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
  return s.replaceAll('.', ',');
}

num toNum(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

String tanggal(String? v, {bool jam = true}) {
  if (v == null || v.isEmpty) return '-';
  final d = DateTime.tryParse(v.replaceFirst(' ', 'T'));
  if (d == null) return v;
  return DateFormat(jam ? 'd MMM yyyy, HH.mm' : 'd MMM yyyy', 'id_ID').format(d);
}

String statusLabel(String? s) {
  if (s == null) return '-';
  return s.split(' ').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
}

/// Warna badge status pesanan / pembayaran.
Color statusColor(String? s) {
  switch (s) {
    case 'menunggu konfirmasi':
    case 'menunggu verifikasi':
    case 'belum bayar':
      return AppColors.warning;
    case 'siap diambil':
    case 'siap diantar':
    case 'lunas':
    case 'selesai':
      return AppColors.secondary;
    case 'dibatalkan':
    case 'ditolak':
      return AppColors.error;
    default:
      return AppColors.primary;
  }
}

String methodLabel(Map? m) {
  if (m == null) return '-';
  switch (m['type'] ?? m['method']) {
    case 'transfer':
      return 'Transfer ${m['bank_name'] ?? ''}'.trim();
    case 'qris':
      return 'QRIS';
    default:
      return 'Tunai';
  }
}
