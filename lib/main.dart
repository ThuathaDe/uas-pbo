import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/vault_provider.dart';
import 'ui/screens/admin_dashboard_screen.dart';
import 'ui/screens/auth/login_screen.dart';
import 'ui/screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();

  runApp(const SmartCardVaultApp());
}

/// Root widget aplikasi Smart Business Card & Document Vault.
class SmartCardVaultApp extends StatelessWidget {
  const SmartCardVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => VaultProvider()..loadAll()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            // Jika Firebase belum dikonfigurasi, tetap bisa masuk ke aplikasi (mode SQLite offline)
            if (!auth.isFirebaseReady) {
              return const HomeShell();
            }

            if (!auth.isAuthenticated) {
              return const LoginScreen();
            }

            if (auth.isAdmin) {
              return const AdminDashboardScreen();
            }

            return const HomeShell();
          },
        ),
      ),
    );
  }
}