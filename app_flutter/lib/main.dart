import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/live.dart';
import 'core/push.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'pages/auth/login_page.dart';
import 'pages/owner/owner_shell.dart';
import 'pages/pelanggan/pelanggan_shell.dart';
import 'pages/staff/staff_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Push.init();
  Live.start();
  final session = Session();
  runApp(ChangeNotifierProvider.value(value: session, child: const FreshLaundryApp()));
  await session.restore();
}

class FreshLaundryApp extends StatelessWidget {
  const FreshLaundryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fresh Laundry',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: Push.messenger,
      theme: buildTheme(),
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RoleGate(),
    );
  }
}

/// Setelah login, pengguna diarahkan ke halaman sesuai perannya (FR01).
class RoleGate extends StatelessWidget {
  const RoleGate({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    if (s.loading) return const SplashPage();
    if (!s.isLoggedIn) return const LoginPage();
    switch (s.role) {
      case 'pemilik':
        return const OwnerShell();
      case 'staff':
        return const StaffShell();
      default:
        return const PelangganShell();
    }
  }
}

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.primary,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.local_laundry_service, size: 48, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text('Fresh Laundry', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Cuci bersih, pantau dari HP', style: TextStyle(color: Colors.white70)),
          ]),
        ),
      );
}
