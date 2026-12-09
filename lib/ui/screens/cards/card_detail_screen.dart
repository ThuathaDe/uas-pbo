import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/business_card.dart';
import '../../../providers/vault_provider.dart';
import '../../widgets/sync_badge.dart';
import 'card_form_screen.dart';

/// Halaman detail Kartu Bisnis beserta aksi telepon, email, web, edit, dan hapus.
class CardDetailScreen extends StatelessWidget {
  const CardDetailScreen({super.key, required this.cardId});

  final String cardId;

  Future<void> _launchUri(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat membuka: $uri')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, BusinessCard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kartu Bisnis?'),
        content: Text(
          'Kartu "${card.fullName}" akan dihapus dari SQLite lokal dan Cloud Firestore.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<VaultProvider>().deleteCard(card.id);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final matches = provider.cards.where((c) => c.id == cardId);
    final card = matches.isEmpty ? null : matches.first;

    if (card == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Kartu')),
        body: const Center(child: Text('Kartu tidak ditemukan.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kartu Bisnis'),
        actions: [
          IconButton(
            icon: Icon(
              card.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: card.isFavorite ? AppTheme.accentGold : Colors.white,
            ),
            onPressed: () => provider.toggleFavoriteCard(card),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CardFormScreen(existingCard: card),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, card),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Preview kartu visual
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryNavy, AppTheme.secondarySlate],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        card.company.isEmpty ? 'SMART VAULT CARD' : card.company,
                        style: const TextStyle(
                          color: Color(0xFF5EEAD4),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    SyncBadge(status: card.syncStatus),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  card.fullName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (card.jobTitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    card.jobTitle,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 14,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (card.phone.isNotEmpty)
                      _QuickActionButton(
                        icon: Icons.call_outlined,
                        label: 'Telepon',
                        onTap: () => _launchUri(
                          context,
                          Uri(scheme: 'tel', path: card.phone),
                        ),
                      ),
                    if (card.email.isNotEmpty)
                      _QuickActionButton(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        onTap: () => _launchUri(
                          context,
                          Uri(scheme: 'mailto', path: card.email),
                        ),
                      ),
                    if (card.website.isNotEmpty)
                      _QuickActionButton(
                        icon: Icons.language_outlined,
                        label: 'Website',
                        onTap: () {
                          final raw = card.website.startsWith('http')
                              ? card.website
                              : 'https://${card.website}';
                          _launchUri(context, Uri.parse(raw));
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),

          if (card.imagePath != null && File(card.imagePath!).existsSync()) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(card.imagePath!),
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],

          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Telepon',
                    value: card.phone,
                  ),
                  _DetailRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: card.email,
                  ),
                  _DetailRow(
                    icon: Icons.language_outlined,
                    label: 'Website',
                    value: card.website,
                  ),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Alamat',
                    value: card.address,
                  ),
                  _DetailRow(
                    icon: Icons.note_alt_outlined,
                    label: 'Catatan',
                    value: card.notes,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),

          if (card.rawOcrText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: ExpansionTile(
                title: const Text(
                  'Teks OCR Asli',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: card.rawOcrText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Teks OCR disalin.')),
                    );
                  },
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        card.rawOcrText,
                        style: const TextStyle(fontSize: 12.5, height: 1.45),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: AppTheme.accentTeal),
          title: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          subtitle: SelectableText(
            value,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppTheme.primaryNavy,
            ),
          ),
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}
