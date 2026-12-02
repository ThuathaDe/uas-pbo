import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/business_card.dart';
import 'sync_badge.dart';

/// Kartu visual untuk item Kartu Nama Bisnis di daftar.
class BusinessCardTile extends StatelessWidget {
  const BusinessCardTile({
    super.key,
    required this.card,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final BusinessCard card;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  String get _initials {
    final parts = card.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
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
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryNavy, AppTheme.accentTeal],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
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
                            card.fullName.isEmpty
                                ? 'Tanpa Nama'
                                : card.fullName,
                            style: const TextStyle(
                              fontSize: 16,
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
                            card.isFavorite
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: card.isFavorite
                                ? AppTheme.accentGold
                                : const Color(0xFF94A3B8),
                          ),
                          onPressed: onToggleFavorite,
                        ),
                      ],
                    ),
                    if (card.jobTitle.isNotEmpty || card.company.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          [card.jobTitle, card.company]
                              .where((s) => s.isNotEmpty)
                              .join(' • '),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF475569),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (card.phone.isNotEmpty)
                          _MiniInfo(
                            icon: Icons.phone_outlined,
                            text: card.phone,
                          ),
                        if (card.email.isNotEmpty)
                          _MiniInfo(
                            icon: Icons.email_outlined,
                            text: card.email,
                          ),
                        SyncBadge(status: card.syncStatus),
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

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: const Color(0xFF64748B)),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
