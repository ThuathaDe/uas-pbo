/// Status sinkronisasi data antara SQLite lokal dan Firebase Firestore.
enum SyncStatus {
  synced('Tersinkron'),
  pending('Menunggu Sync'),
  localOnly('Lokal');

  const SyncStatus(this.label);
  final String label;

  static SyncStatus fromName(String? value) {
    return SyncStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SyncStatus.localOnly,
    );
  }
}
