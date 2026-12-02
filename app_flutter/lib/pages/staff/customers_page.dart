import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'customer_form.dart';

/// Kelola data pelanggan (FR04).
class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final search = TextEditingController();
  Future<dynamic>? _future;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => setState(() {
      _future = ApiClient.instance.get('/customers', {'search': search.text.trim()});
    });

  Future<void> _form([Map? c]) async {
    final r = await showCustomerForm(context, customer: c);
    if (r != null) {
      if (mounted) showMsg(context, c == null ? 'Pelanggan ${r['name']} ditambahkan.' : 'Data pelanggan disimpan.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Data Pelanggan')),
        floatingActionButton: FloatingActionButton.extended(onPressed: () => _form(), icon: const Icon(Icons.person_add_alt), label: const Text('Tambah')),
        body: AsyncView<dynamic>(
          future: _future,
          onRetry: _load,
          builder: (list) => PageBody(onRefresh: () async => _load(), children: [
            TextField(
              controller: search,
              decoration: const InputDecoration(hintText: 'Cari nama / no HP', prefixIcon: Icon(Icons.search)),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), _load);
              },
            ),
            const SizedBox(height: 12),
            if ((list as List).isEmpty) const EmptyState('Pelanggan tidak ditemukan.'),
            LayoutBuilder(builder: (c, box) {
              if (box.maxWidth >= 760) {
                return Card(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: box.maxWidth),
                      child: DataTable(
                        showCheckboxColumn: false,
                        headingRowColor: const WidgetStatePropertyAll(AppColors.primarySoft),
                        headingTextStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text),
                        columns: const [
                          DataColumn(label: Text('Nama')),
                          DataColumn(label: Text('No HP')),
                          DataColumn(label: Text('Alamat')),
                          DataColumn(label: Text('Poin'), numeric: true),
                          DataColumn(label: Text('Total Order'), numeric: true),
                          DataColumn(label: Text('')),
                        ],
                        rows: [
                          for (final (i, p) in list.indexed)
                            DataRow(color: zebraRow(i), onSelectChanged: (_) => _form(p), cells: [
                              DataCell(Text(p['name'])),
                              DataCell(Text(p['phone'])),
                              DataCell(Text(p['address'] ?? '-')),
                              DataCell(Text('${p['points']}')),
                              DataCell(Text('${p['total_orders']}')),
                              DataCell(IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _form(p))),
                            ]),
                        ],
                      ),
                    ),
                  ),
                );
              }
              return Column(children: [
                for (final (i, p) in list.indexed)
                  FadeSlideIn(index: i, child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: BoxCard(
                      onTap: () => _form(p),
                      child: Row(children: [
                        const SoftIcon(Icons.person),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${p['phone']} · ${p['points']} poin · ${p['total_orders']} order', style: const TextStyle(color: AppColors.muted)),
                            if (p['address'] != null) Text(p['address'], style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                          ]),
                        ),
                      ]),
                    ),
                  )),
              ]);
            }),
            const SizedBox(height: 70),
          ]),
        ),
      );
}
