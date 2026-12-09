import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vault_provider.dart';
import 'cloud_sync_screen.dart';
import 'home_shell.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final vault = context.watch<VaultProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartVault • Admin Console'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => auth.signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryNavy, AppTheme.secondarySlate],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Panel Kontrol Administrator',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Akun: ${auth.displayLabel}',
                  style: const TextStyle(
                    color: Color(0xFF5EEAD4),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan Vault',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Total Kartu Bisnis: ${vault.totalCardsCount}'),
                  const SizedBox(height: 4),
                  Text('Total Dokumen Arsip: ${vault.totalDocumentsCount}'),
                  const SizedBox(height: 4),
                  Text('Menunggu Sinkronisasi: ${vault.pendingSyncCount}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.dashboard_customize_outlined,
                  color: AppTheme.accentTeal),
              title: const Text('Buka Workspace Brankas (User View)'),
              subtitle: const Text('Kelola kartu, dokumen & pemindai OCR'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeShell()),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_sync_outlined,
                  color: AppTheme.accentGold),
              title: const Text('Cloud & Sinkronisasi'),
              subtitle: const Text('Sinkronisasi SQLite <-> Firestore & status akun'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CloudSyncScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}