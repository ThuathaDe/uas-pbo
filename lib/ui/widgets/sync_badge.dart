import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/sync_status.dart';

/// Badge kecil untuk menampilkan status sinkronisasi SQLite <-> Firebase.
class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (status) {
      SyncStatus.synced => (
          AppTheme.successGreen.withValues(alpha: 0.12),
          AppTheme.successGreen,
          Icons.cloud_done_outlined,
        ),
      SyncStatus.pending => (
          AppTheme.accentGold.withValues(alpha: 0.14),
          AppTheme.accentGold,
          Icons.cloud_upload_outlined,
        ),
      SyncStatus.localOnly => (
          const Color(0xFF64748B).withValues(alpha: 0.14),
          const Color(0xFF475569),
          Icons.sd_storage_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
