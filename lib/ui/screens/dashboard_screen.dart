import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ocr_scan_result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vault_provider.dart';
import '../widgets/business_card_tile.dart';
import '../widgets/vault_document_tile.dart';
import 'cards/card_detail_screen.dart';
import 'documents/document_detail_screen.dart';
import 'vision_scanner_screen.dart';

/// Halaman Beranda Smart Business Card & Document Vault.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onNavigateTab});

  final ValueChanged<int> onNavigateTab;

  void _openScanner(BuildContext context, ScanMode mode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VisionScannerScreen(initialMode: mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vault = context.watch<VaultProvider>();
    final auth = context.watch<AuthProvider>();

    final recentCards = vault.cards.take(3).toList();
    final recentDocs = vault.documents.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.appName,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            Text(
              AppConstants.appSubtitle,
              style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sinkronisasi Cloud',
            icon: vault.isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.sync),
            onPressed: vault.isSyncing
                ? null
                : () async {
                    final res = await vault.syncNow();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res.error ??
                              'Sync selesai: ${res.pushedCards + res.pushedDocs} unggah, ${res.pulledCards + res.pulledDocs} unduh.',
                        ),
                      ),
                    );
                  },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: vault.loadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            // Hero Banner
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
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: Color(0xFF5EEAD4),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          auth.displayLabel,
                          style: const TextStyle(
                            color: Color(0xFF5EEAD4),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Pindai Kartu & Arsipkan Dokumen Cerdas',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ekstrak kontak dan teks dokumen dengan Flutter Vision (ML Kit OCR), simpan offline di SQLite, dan sinkronkan ke Firebase.',
                    style: TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.accentTeal,
                          ),
                          onPressed: () =>
                              _openScanner(context, ScanMode.businessCard),
                          icon: const Icon(Icons.contact_mail_outlined, size: 18),
                          label: const Text('Pindai Kartu'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF475569)),
                          ),
                          onPressed: () =>
                              _openScanner(context, ScanMode.document),
                          icon: const Icon(Icons.document_scanner_outlined,
                              size: 18),
                          label: const Text('Pindai Dokumen'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Grid Statistik
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Kartu Bisnis',
                    value: '${vault.totalCardsCount}',
                    icon: Icons.badge_outlined,
                    color: AppTheme.primaryNavy,
                    onTap: () => onNavigateTab(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    title: 'Arsip Dokumen',
                    value: '${vault.totalDocumentsCount}',
                    icon: Icons.folder_copy_outlined,
                    color: AppTheme.accentTeal,
                    onTap: () => onNavigateTab(2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Kartu Favorit',
                    value: '${vault.favoriteCardsCount}',
                    icon: Icons.star_outline_rounded,
                    color: AppTheme.accentGold,
                    onTap: () => onNavigateTab(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    title: 'Menunggu Sync',
                    value: '${vault.pendingSyncCount}',
                    icon: Icons.cloud_upload_outlined,
                    color: const Color(0xFF6366F1),
                    onTap: () => onNavigateTab(3),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Kartu Terbaru
            _SectionHeader(
              title: 'Kartu Bisnis Terbaru',
              onSeeAll: () => onNavigateTab(1),
            ),
            const SizedBox(height: 8),
            if (recentCards.isEmpty)
              const _EmptyHint(
                text: 'Belum ada kartu bisnis. Ketuk "Pindai Kartu" di atas.',
              )
            else
              ...recentCards.map(
                (card) => BusinessCardTile(
                  card: card,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CardDetailScreen(cardId: card.id),
                    ),
                  ),
                  onToggleFavorite: () => vault.toggleFavoriteCard(card),
                ),
              ),

            const SizedBox(height: 16),

            // Dokumen Terbaru
            _SectionHeader(
              title: 'Dokumen Arsip Terbaru',
              onSeeAll: () => onNavigateTab(2),
            ),
            const SizedBox(height: 8),
            if (recentDocs.isEmpty)
              const _EmptyHint(
                text: 'Belum ada dokumen arsip. Ketuk "Pindai Dokumen" di atas.',
              )
            else
              ...recentDocs.map(
                (doc) => VaultDocumentTile(
                  document: doc,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DocumentDetailScreen(documentId: doc.id),
                    ),
                  ),
                  onTogglePin: () => vault.togglePinDocument(doc),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryNavy,
                      ),
                    ),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onSeeAll});

  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryNavy,
            ),
          ),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: const Text('Lihat Semua'),
        ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
        ),
      ),
    );
  }
}
