import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/vault_document.dart';
import 'sync_badge.dart';

/// Kartu tampilan untuk item Dokumen Arsip di Document Vault.
class VaultDocumentTile extends StatelessWidget {
  const VaultDocumentTile({
    super.key,
    required this.document,
    required this.onTap,
    required this.onTogglePin,
  });

  final VaultDocument document;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;

  IconData _categoryIcon(String category) {
    if (category.contains('Identitas')) return Icons.badge_outlined;
    if (category.contains('Invoice')) return Icons.receipt_long_outlined;
    if (category.contains('Kontrak')) return Icons.gavel_outlined;
    if (category.contains('Sertifikat')) return Icons.workspace_premium_outlined;
    if (category.contains('Surat')) return Icons.mark_email_read_outlined;
    return Icons.description_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('dd MMM yyyy').format(document.updatedAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.accentTeal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _categoryIcon(document.category),
                  color: AppTheme.accentTeal,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            document.title.isEmpty
                                ? 'Dokumen Tanpa Judul'
                                : document.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryNavy,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            document.isPinned
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            size: 19,
                            color: document.isPinned
                                ? AppTheme.accentTeal
                                : const Color(0xFF94A3B8),
                          ),
                          onPressed: onTogglePin,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      document.documentNumber.isNotEmpty
                          ? '${document.category} • No: ${document.documentNumber}'
                          : document.category,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF475569),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (document.extractedText.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        document.extractedText.replaceAll('\n', ' '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          dateText,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        const Spacer(),
                        SyncBadge(status: document.syncStatus),
                      ],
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
