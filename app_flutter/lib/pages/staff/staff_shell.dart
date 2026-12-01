import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../widgets/common.dart';
import '../pelanggan/profile_page.dart';
import 'counter_order_page.dart';
import 'customers_page.dart';
import 'process_orders_page.dart';
import 'verify_payments_page.dart';

class StaffShell extends StatelessWidget {
  const StaffShell({super.key});

  @override
  Widget build(BuildContext context) => RoleShell(
        roleLabel: 'Staff Laundry',
        onLogout: () => context.read<Session>().logout(),
        items: const [
          NavItem('Beranda', Icons.home_outlined, ProcessOrdersPage()),
          NavItem('Order Konter', Icons.add_business_outlined, CounterOrderPage(), shortLabel: 'Konter'),
          NavItem('Verifikasi', Icons.fact_check_outlined, VerifyPaymentsPage()),
          NavItem('Pelanggan', Icons.people_outline, CustomersPage()),
          NavItem('Akun', Icons.person_outline, ProfilePage()),
        ],
      );
}
