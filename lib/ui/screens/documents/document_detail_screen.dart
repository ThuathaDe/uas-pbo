import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/vault_document.dart';
import '../../../providers/vault_provider.dart';
import '../../widgets/sync_badge.dart';
import 'document_form_screen.dart';

/// Halaman detail Dokumen Arsip beserta pratinjau gambar dan teks OCR.
class DocumentDetailScreen extends StatelessWidget {
  const DocumentDetailScreen({super.key, required this.documentId});

  final String documentId;

  Future<void> _confirmDelete(
    BuildContext context,
    VaultDocument doc,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Dokumen Arsip?'),
        content: Text(
          'Dokumen "${doc.title}" akan dihapus dari SQLite lokal dan Cloud Firestore.',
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
      await context.read<VaultProvider>().deleteDocument(doc.id);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final matches = provider.documents.where((d) => d.id == documentId);
    final doc = matches.isEmpty ? null : matches.first;

    if (doc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Dokumen')),
        body: const Center(child: Text('Dokumen tidak ditemukan.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Dokumen'),
        actions: [
          IconButton(
            tooltip: doc.isPinned ? 'Lepas Sematan' : 'Sematkan',
            icon: Icon(
              doc.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: doc.isPinned ? AppTheme.accentGold : Colors.white,
            ),
            onPressed: () => provider.togglePinDocument(doc),
          ),
          IconButton(
            tooltip: doc.isArchived ? 'Keluarkan dari Arsip' : 'Arsipkan',
            icon: Icon(
              doc.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
            ),
            onPressed: () => provider.toggleArchiveDocument(doc),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DocumentFormScreen(existingDocument: doc),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, doc),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          doc.category,
                          style: const TextStyle(
                            color: AppTheme.accentTeal,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      SyncBadge(status: doc.syncStatus),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    doc.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryNavy,
                    ),
                  ),
                  if (doc.documentNumber.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Nomor Dokumen: ${doc.documentNumber}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Diperbarui: ${DateFormat('dd MMM yyyy, HH:mm').format(doc.updatedAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  if (doc.tags.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: doc.tags
                          .map(
                            (tag) => Chip(
                              label: Text(
                                '#$tag',
                                style: const TextStyle(fontSize: 12),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (doc.imagePath != null && File(doc.imagePath!).existsSync()) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(doc.imagePath!),
                height: 240,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],

          const SizedBox(height: 14),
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
                          'Teks Hasil Ekstraksi Vision (OCR)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: AppTheme.primaryNavy,
                          ),
                        ),
                      ),
                      if (doc.extractedText.isNotEmpty)
                        IconButton(
                          tooltip: 'Salin Teks',
                          icon: const Icon(Icons.copy_outlined, size: 19),
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: doc.extractedText),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Teks dokumen disalin.'),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    doc.extractedText.isEmpty
                        ? '(Belum ada teks terekstrak)'
                        : doc.extractedText,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (doc.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.note_alt_outlined,
                  color: AppTheme.accentTeal,
                ),
                title: const Text(
                  'Catatan',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                subtitle: Text(
                  doc.notes,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.primaryNavy,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
