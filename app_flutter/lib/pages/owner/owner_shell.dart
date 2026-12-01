import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../widgets/common.dart';
import '../pelanggan/profile_page.dart';
import '../staff/counter_order_page.dart';
import '../staff/customers_page.dart';
import '../staff/process_orders_page.dart';
import '../staff/verify_payments_page.dart';
import 'report_page.dart';
import 'services_page.dart';
import 'settings_page.dart';
import 'staff_accounts_page.dart';

/// Pemilik mewarisi semua halaman staff + menu khusus pemilik.
class OwnerShell extends StatelessWidget {
  const OwnerShell({super.key});

  @override
  Widget build(BuildContext context) => RoleShell(
        roleLabel: 'Pemilik',
        onLogout: () => context.read<Session>().logout(),
        items: const [
          NavItem('Beranda', Icons.insights_outlined, ReportPage()),
          NavItem('Pesanan', Icons.local_laundry_service_outlined, ProcessOrdersPage()),
          NavItem('Layanan', Icons.price_change_outlined, ServicesPage()),
          NavItem('Pengaturan', Icons.settings_outlined, SettingsPage()),
          NavItem('Order Konter', Icons.add_business_outlined, CounterOrderPage()),
          NavItem('Verifikasi Bayar', Icons.fact_check_outlined, VerifyPaymentsPage()),
          NavItem('Data Pelanggan', Icons.people_outline, CustomersPage()),
          NavItem('Akun Staff', Icons.badge_outlined, StaffAccountsPage()),
          NavItem('Akun', Icons.person_outline, ProfilePage()),
        ],
      );
}
