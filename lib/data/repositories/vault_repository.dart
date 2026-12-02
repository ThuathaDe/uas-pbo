import 'package:flutter/foundation.dart';

import '../models/business_card.dart';
import '../models/sync_status.dart';
import '../models/vault_document.dart';
import '../services/firebase_service.dart';
import '../services/sqlite_service.dart';

/// Ringkasan hasil sinkronisasi SQLite <-> Firebase Firestore.
class SyncSummary {
  const SyncSummary({
    required this.pushedCards,
    required this.pushedDocs,
    required this.pulledCards,
    required this.pulledDocs,
    this.error,
  });

  final int pushedCards;
  final int pushedDocs;
  final int pulledCards;
  final int pulledDocs;
  final String? error;
}

/// Repository hybrid offline-first:
/// Semua operasi CRUD langsung tersimpan di SQLite lokal agar instan & tahan offline,
/// lalu disinkronkan ke Cloud Firestore saat Firebase aktif dan user login.
class VaultRepository {
  VaultRepository({
    SqliteService? sqlite,
    FirebaseService? firebase,
  })  : _sqlite = sqlite ?? SqliteService.instance,
        _firebase = firebase ?? FirebaseService.instance;

  final SqliteService _sqlite;
  final FirebaseService _firebase;

  bool get canSyncCloud =>
      _firebase.isReady && _firebase.activeUserId != null;

  // ==================== BUSINESS CARDS ====================

  Future<List<BusinessCard>> getCards({
    String? query,
    bool favoritesOnly = false,
  }) {
    return _sqlite.getAllCards(query: query, favoritesOnly: favoritesOnly);
  }

  Future<BusinessCard> saveCard(BusinessCard card) async {
    final uid = _firebase.activeUserId;
    var item = card.copyWith(
      userId: uid ?? card.userId,
      updatedAt: DateTime.now(),
      syncStatus: canSyncCloud ? SyncStatus.pending : SyncStatus.localOnly,
    );

    // 1. Simpan ke SQLite lokal terlebih dahulu
    await _sqlite.upsertCard(item);

    // 2. Sinkronkan ke Firebase Firestore (+ Storage opsional) jika tersedia
    if (canSyncCloud) {
      try {
        var cloudUrl = item.cloudImageUrl;
        if (cloudUrl == null &&
            item.imagePath != null &&
            item.imagePath!.isNotEmpty) {
          cloudUrl = await _firebase.uploadVaultImage(
            localPath: item.imagePath!,
            folder: 'cards',
            fileId: item.id,
          );
        }

        final syncedItem = item.copyWith(
          cloudImageUrl: cloudUrl,
          syncStatus: SyncStatus.synced,
        );
        await _firebase.upsertCard(syncedItem);
        await _sqlite.upsertCard(syncedItem);
        item = syncedItem;
      } catch (e) {
        debugPrint('Gagal sync kartu ke Firestore (tersimpan lokal): $e');
      }
    }

    return item;
  }

  Future<void> deleteCard(String id) async {
    await _sqlite.deleteCard(id);
    if (canSyncCloud) {
      try {
        await _firebase.deleteCard(id);
      } catch (e) {
        debugPrint('Gagal menghapus kartu di Firestore: $e');
      }
    }
  }

  // ==================== VAULT DOCUMENTS ====================

  Future<List<VaultDocument>> getDocuments({
    String? query,
    String? category,
    bool includeArchived = false,
  }) {
    return _sqlite.getAllDocuments(
      query: query,
      category: category,
      includeArchived: includeArchived,
    );
  }

  Future<VaultDocument> saveDocument(VaultDocument doc) async {
    final uid = _firebase.activeUserId;
    var item = doc.copyWith(
      userId: uid ?? doc.userId,
      updatedAt: DateTime.now(),
      syncStatus: canSyncCloud ? SyncStatus.pending : SyncStatus.localOnly,
    );

    // 1. Simpan ke SQLite lokal terlebih dahulu
    await _sqlite.upsertDocument(item);

    // 2. Sinkronkan ke Firebase Firestore (+ Storage opsional)
    if (canSyncCloud) {
      try {
        var cloudUrl = item.cloudFileUrl;
        if (cloudUrl == null &&
            item.imagePath != null &&
            item.imagePath!.isNotEmpty) {
          cloudUrl = await _firebase.uploadVaultImage(
            localPath: item.imagePath!,
            folder: 'documents',
            fileId: item.id,
          );
        }

        final syncedItem = item.copyWith(
          cloudFileUrl: cloudUrl,
          syncStatus: SyncStatus.synced,
        );
        await _firebase.upsertDocument(syncedItem);
        await _sqlite.upsertDocument(syncedItem);
        item = syncedItem;
      } catch (e) {
        debugPrint('Gagal sync dokumen ke Firestore (tersimpan lokal): $e');
      }
    }

    return item;
  }

  Future<void> deleteDocument(String id) async {
    await _sqlite.deleteDocument(id);
    if (canSyncCloud) {
      try {
        await _firebase.deleteDocument(id);
      } catch (e) {
        debugPrint('Gagal menghapus dokumen di Firestore: $e');
      }
    }
  }

  // ==================== FULL TWO-WAY SYNC ====================

  Future<SyncSummary> syncAll() async {
    if (!canSyncCloud) {
      return const SyncSummary(
        pushedCards: 0,
        pushedDocs: 0,
        pulledCards: 0,
        pulledDocs: 0,
        error: 'Cloud belum aktif. Login ke Firebase untuk sinkronisasi.',
      );
    }

    int pushedCards = 0;
    int pushedDocs = 0;
    int pulledCards = 0;
    int pulledDocs = 0;

    try {
      final uid = _firebase.activeUserId!;

      // 1. Push pending cards
      final pendingCards = await _sqlite.getPendingCards();
      for (final card in pendingCards) {
        var cloudUrl = card.cloudImageUrl;
        if (cloudUrl == null &&
            card.imagePath != null &&
            card.imagePath!.isNotEmpty) {
          cloudUrl = await _firebase.uploadVaultImage(
            localPath: card.imagePath!,
            folder: 'cards',
            fileId: card.id,
          );
        }
        final synced = card.copyWith(
          userId: uid,
          cloudImageUrl: cloudUrl,
          syncStatus: SyncStatus.synced,
        );
        await _firebase.upsertCard(synced);
        await _sqlite.upsertCard(synced);
        pushedCards++;
      }

      // 2. Push pending documents
      final pendingDocs = await _sqlite.getPendingDocuments();
      for (final doc in pendingDocs) {
        var cloudUrl = doc.cloudFileUrl;
        if (cloudUrl == null &&
            doc.imagePath != null &&
            doc.imagePath!.isNotEmpty) {
          cloudUrl = await _firebase.uploadVaultImage(
            localPath: doc.imagePath!,
            folder: 'documents',
            fileId: doc.id,
          );
        }
        final synced = doc.copyWith(
          userId: uid,
          cloudFileUrl: cloudUrl,
          syncStatus: SyncStatus.synced,
        );
        await _firebase.upsertDocument(synced);
        await _sqlite.upsertDocument(synced);
        pushedDocs++;
      }

      // 3. Pull remote cards & merge
      final remoteCards = await _firebase.fetchCards();
      for (final remote in remoteCards) {
        final local = await _sqlite.getCardById(remote.id);
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await _sqlite.upsertCard(
            remote.copyWith(
              imagePath: local?.imagePath,
              syncStatus: SyncStatus.synced,
            ),
          );
          pulledCards++;
        }
      }

      // 4. Pull remote documents & merge
      final remoteDocs = await _firebase.fetchDocuments();
      for (final remote in remoteDocs) {
        final local = await _sqlite.getDocumentById(remote.id);
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await _sqlite.upsertDocument(
            remote.copyWith(
              imagePath: local?.imagePath,
              syncStatus: SyncStatus.synced,
            ),
          );
          pulledDocs++;
        }
      }

      return SyncSummary(
        pushedCards: pushedCards,
        pushedDocs: pushedDocs,
        pulledCards: pulledCards,
        pulledDocs: pulledDocs,
      );
    } catch (e) {
      return SyncSummary(
        pushedCards: pushedCards,
        pushedDocs: pushedDocs,
        pulledCards: pulledCards,
        pulledDocs: pulledDocs,
        error: e.toString(),
      );
    }
  }
}
