import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../widgets/common.dart';
import 'home_page.dart';
import 'orders_page.dart';
import 'points_page.dart';
import 'profile_page.dart';

class PelangganShell extends StatelessWidget {
  const PelangganShell({super.key});

  @override
  Widget build(BuildContext context) => RoleShell(
        roleLabel: 'Pelanggan',
        mobileCount: 4,
        onLogout: () => context.read<Session>().logout(),
        items: const [
          NavItem('Beranda', Icons.home_outlined, HomePage()),
          NavItem('Pesanan', Icons.receipt_long_outlined, OrdersPage()),
          NavItem('Poin', Icons.stars_outlined, PointsPage()),
          NavItem('Profil', Icons.person_outline, ProfilePage()),
        ],
      );
}
