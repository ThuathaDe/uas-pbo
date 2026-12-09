import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vault_provider.dart';

/// Layar Autentikasi Firebase & Sinkronisasi SQLite <-> Cloud Firestore.
class CloudSyncScreen extends StatefulWidget {
  const CloudSyncScreen({super.key});

  @override
  State<CloudSyncScreen> createState() => _CloudSyncScreenState();
}

class _CloudSyncScreenState extends State<CloudSyncScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegisterMode = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final auth = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final pass = _passwordController.text;
    if (email.isEmpty || pass.length < 6) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan email valid & password minimal 6 karakter.'),
        ),
      );
      return;
    }

    final ok = _isRegisterMode
        ? await auth.register(email, pass)
        : await auth.signIn(email, pass);

    if (ok && mounted) {
      await context.read<VaultProvider>().syncNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final vault = context.watch<VaultProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cloud & Sinkronisasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // Status SQLite & Firebase
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Status Penyimpanan Hybrid',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _StatusTile(
                    icon: Icons.storage_rounded,
                    title: 'SQLite Lokal (Offline-First)',
                    subtitle:
                        'Aktif • ${vault.totalCardsCount} kartu, ${vault.totalDocumentsCount} dokumen',
                    color: AppTheme.successGreen,
                  ),
                  const Divider(),
                  _StatusTile(
                    icon: Icons.cloud_outlined,
                    title: 'Firebase Cloud Firestore',
                    subtitle: auth.isFirebaseReady
                        ? (auth.isSignedIn
                            ? 'Terhubung sebagai ${auth.displayLabel}'
                            : 'Siap digunakan (silakan login untuk sinkronisasi)')
                        : 'Belum dikonfigurasi (tambahkan google-services.json / firebase_options.dart)',
                    color: auth.isFirebaseReady
                        ? (auth.isSignedIn
                            ? AppTheme.successGreen
                            : AppTheme.accentGold)
                        : const Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Tombol Sinkronisasi Manual
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Sinkronisasi Data',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryNavy,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text('${vault.pendingSyncCount} Pending'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mengunggah perubahan lokal dari SQLite ke Firestore dan menarik pembaruan cloud.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                  if (vault.statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      vault.statusMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.accentTeal,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: vault.isSyncing ? null : () => vault.syncNow(),
                      icon: vault.isSyncing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.sync),
                      label: Text(
                        vault.isSyncing
                            ? 'Menyinkronkan...'
                            : 'Sinkronkan SQLite <-> Firestore',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Autentikasi Firebase
          if (!auth.isFirebaseReady)
            const Card(
              color: Color(0xFFFFFBEB),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Petunjuk Aktivasi Firebase',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentGold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      '1. Buat project di Firebase Console (aktifkan Auth & Firestore).\n'
                      '2. Jalankan `flutterfire configure` atau pasang `google-services.json` di android/app/.\n'
                      '3. Selama belum dikonfigurasi, seluruh CRUD SQLite & OCR Flutter Vision tetap berjalan 100% offline.',
                      style: TextStyle(fontSize: 12.5, height: 1.45),
                    ),
                  ],
                ),
              ),
            )
          else if (auth.isSignedIn)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.primaryNavy,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(auth.displayLabel),
                subtitle: const Text('Sinkronisasi otomatis aktif saat CRUD'),
                trailing: OutlinedButton(
                  onPressed: auth.signOut,
                  child: const Text('Keluar'),
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isRegisterMode
                          ? 'Buat Akun Firebase Baru'
                          : 'Masuk Akun Firebase',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryNavy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    if (auth.errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        auth.errorMessage!,
                        style: const TextStyle(
                          color: AppTheme.errorRose,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: auth.isBusy ? null : _submitAuth,
                        child: Text(
                          auth.isBusy
                              ? 'Memproses...'
                              : (_isRegisterMode ? 'Daftar' : 'Masuk'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        TextButton(
                          onPressed: () {
                            auth.clearError();
                            setState(() => _isRegisterMode = !_isRegisterMode);
                          },
                          child: Text(
                            _isRegisterMode
                                ? 'Sudah punya akun? Masuk'
                                : 'Belum punya akun? Daftar',
                          ),
                        ),
                        TextButton(
                          onPressed: auth.isBusy
                              ? null
                              : () async {
                                  final ok = await auth.signInAsGuest();
                                  if (ok && context.mounted) {
                                    await context
                                        .read<VaultProvider>()
                                        .syncNow();
                                  }
                                },
                          child: const Text('Masuk Tamu'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}