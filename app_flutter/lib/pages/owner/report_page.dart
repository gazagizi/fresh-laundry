import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/live.dart';
import '../../core/session.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Halaman utama pemilik: Laporan Pendapatan + ringkasan, grafik, ekspor (FR18).
class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> with AutoRefresh<ReportPage> {
  @override
  void autoRefresh() => _load();

  String mode = 'bulanan';
  late DateTimeRange range;
  Future<dynamic>? _future;
  final _d = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    _setMode('bulanan');
  }

  void _setMode(String m) {
    final now = DateTime.now();
    mode = m;
    if (m == 'harian') range = DateTimeRange(start: now, end: now);
    if (m == 'bulanan') range = DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
    _load();
  }

  Map<String, String> get _q => {'from': _d.format(range.start), 'to': _d.format(range.end)};

  void _load() => setState(() {
      _future = ApiClient.instance.get('/reports', _q);
    });

  Future<void> _export(String format) async {
    try {
      final bytes = await ApiClient.instance.bytes('/reports/export', {..._q, 'format': format});
      final ext = format == 'excel' ? 'xlsx' : 'pdf';
      final mime = format == 'excel' ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' : 'application/pdf';
      final name = 'Laporan-Pendapatan-${_q['from']}-sd-${_q['to']}.$ext';
      await SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes, mimeType: mime, name: name)], fileNameOverrides: [name]));
    } catch (e) {
      if (mounted) showMsg(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Pendapatan'), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
      body: AsyncView<dynamic>(
        future: _future,
        onRetry: _load,
        builder: (r) {
          final s = r['summary'];
          final top = r['top_services'] as List;
          final tx = r['transactions'] as List;
          return PageBody(onRefresh: () async => _load(), children: [
            GreetingHeader(context.read<Session>().name.split(' ').first),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final m in ['harian', 'bulanan', 'rentang'])
                ChoiceChip(
                  label: Text(statusLabel(m)),
                  selected: mode == m,
                  onSelected: (_) async {
                    if (m == 'rentang') {
                      final picked = await showDateRangePicker(context: context, firstDate: DateTime(2025), lastDate: DateTime.now(), initialDateRange: range);
                      if (picked == null) return;
                      range = picked;
                      mode = m;
                      _load();
                    } else {
                      _setMode(m);
                    }
                  },
                ),
              Text('${tanggal(r['from'], jam: false)} – ${tanggal(r['to'], jam: false)}', style: const TextStyle(color: AppColors.muted)),
            ]),
            const SizedBox(height: 12),
            StatGrid(children: [
              StatCard('Pendapatan bulan ini', '', Icons.calendar_month, highlight: true, number: toNum(s['month_revenue']), format: rupiah),
              StatCard('Pendapatan hari ini', '', Icons.today, color: AppColors.secondary, number: toNum(s['today_revenue']), format: rupiah),
              StatCard('Jumlah transaksi', '', Icons.receipt_long, color: AppColors.warning, number: toNum(s['transactions']), format: (v) => '${v.round()}'),
              StatCard('Rata-rata/transaksi', '', Icons.trending_up, number: toNum(s['average']), format: rupiah),
            ]),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (c, box) {
              final chart = BoxCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Pendapatan per hari · total ${rupiah(s['period_revenue'])}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                SizedBox(height: 220, child: _Chart(r['daily'] as List)),
              ]));
              final topBox = BoxCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Layanan Terlaris', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (top.isEmpty) const Text('Belum ada data.', style: TextStyle(color: AppColors.muted)),
                for (var i = 0; i < top.length; i++)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(radius: 14, backgroundColor: AppColors.primarySoft, child: Text('${i + 1}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600))),
                    title: Text(top[i]['service_name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${top[i]['total_order']} order · ${rupiah(top[i]['revenue'])}'),
                  ),
              ]));
              if (box.maxWidth < 760) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [chart, const SizedBox(height: 12), topBox]);
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 2, child: chart), const SizedBox(width: 12), Expanded(child: topBox)]);
            }),
            SectionTitle('Rincian Transaksi (${tx.length})'),
            if (tx.isEmpty) const EmptyState('Belum ada transaksi lunas pada periode ini.'),
            if (tx.isNotEmpty)
              Card(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    showCheckboxColumn: false,
                    headingRowColor: const WidgetStatePropertyAll(AppColors.primarySoft),
                    headingTextStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text),
                    columns: const [
                      DataColumn(label: Text('Tanggal')),
                      DataColumn(label: Text('No Nota')),
                      DataColumn(label: Text('Pelanggan')),
                      DataColumn(label: Text('Layanan')),
                      DataColumn(label: Text('Metode')),
                      DataColumn(label: Text('Total'), numeric: true),
                    ],
                    rows: [
                      for (final (i, t) in tx.take(100).indexed)
                        DataRow(color: zebraRow(i), onSelectChanged: (_) {}, cells: [
                          DataCell(Text(tanggal(t['date'], jam: false))),
                          DataCell(Text(t['no_nota'])),
                          DataCell(Text(t['customer'])),
                          DataCell(Text(t['services'])),
                          DataCell(Text(t['method'])),
                          DataCell(Text(rupiah(t['total']))),
                        ]),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => _export('excel'), icon: const Icon(Icons.table_chart_outlined), label: const Text('Ekspor Excel'))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton.icon(onPressed: () => _export('pdf'), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Ekspor PDF'))),
            ]),
          ]);
        },
      ),
    );
  }
}

/// Grafik batang pendapatan per hari: batang tumbuh dari bawah, hari tanpa transaksi tetap terlihat tipis.
class _Chart extends StatefulWidget {
  final List daily;
  const _Chart(this.daily);

  @override
  State<_Chart> createState() => _ChartState();
}

class _ChartState extends State<_Chart> {
  bool _grown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _grown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final daily = widget.daily;
    final off = Motion.off(context);
    final values = daily.map((d) => toNum(d['revenue']).toDouble()).toList();
    final maxY = values.isEmpty ? 1.0 : max(values.reduce(max), 1.0) * 1.2;
    final thin = maxY * 0.015;
    final step = max(1, (daily.length / 7).ceil());
    final show = _grown || off;
    return BarChart(
      duration: off ? Duration.zero : Motion.slow,
      curve: Motion.curve,
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(drawVerticalLine: false, horizontalInterval: maxY / 4, getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1, dashArray: [4, 4])),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.text,
            getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(rupiah(values[g.x]), const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: maxY / 4,
              getTitlesWidget: (v, m) => Text(v >= 1000 ? '${(v / 1000).round()}rb' : '${v.round()}', style: const TextStyle(fontSize: 10, color: AppColors.muted)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, m) {
                final i = v.toInt();
                if (i % step != 0 || i >= daily.length) return const SizedBox.shrink();
                final d = DateTime.tryParse(daily[i]['date']);
                return Padding(padding: const EdgeInsets.only(top: 4), child: Text(d == null ? '' : '${d.day}/${d.month}', style: const TextStyle(fontSize: 10, color: AppColors.muted)));
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: show ? (values[i] > 0 ? values[i] : thin) : 0,
                width: daily.length > 20 ? 7 : 16,
                gradient: values[i] > 0
                    ? const LinearGradient(colors: [AppColors.primaryDark, Color(0xFF38BDF8)], begin: Alignment.bottomCenter, end: Alignment.topCenter)
                    : null,
                color: values[i] > 0 ? null : AppColors.border,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
              ),
            ]),
        ],
      ),
    );
  }
}
