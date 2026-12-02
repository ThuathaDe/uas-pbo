import 'package:flutter/foundation.dart';

import '../data/models/business_card.dart';
import '../data/models/sync_status.dart';
import '../data/models/vault_document.dart';
import '../data/repositories/vault_repository.dart';

/// State manager utama untuk seluruh data Kartu Bisnis & Dokumen Arsip.
class VaultProvider extends ChangeNotifier {
  VaultProvider({VaultRepository? repository})
      : _repository = repository ?? VaultRepository();

  final VaultRepository _repository;

  List<BusinessCard> _cards = [];
  List<VaultDocument> _documents = [];

  bool _isLoading = false;
  bool _isSyncing = false;
  String? _statusMessage;

  String _cardQuery = '';
  bool _favoritesOnly = false;

  String _docQuery = '';
  String _docCategory = 'Semua';
  bool _showArchived = false;

  List<BusinessCard> get cards => _cards;
  List<VaultDocument> get documents => _documents;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get statusMessage => _statusMessage;

  String get cardQuery => _cardQuery;
  bool get favoritesOnly => _favoritesOnly;
  String get docQuery => _docQuery;
  String get docCategory => _docCategory;
  bool get showArchived => _showArchived;

  int get totalCardsCount => _cards.length;
  int get favoriteCardsCount => _cards.where((c) => c.isFavorite).length;
  int get totalDocumentsCount => _documents.length;
  int get pendingSyncCount =>
      _cards.where((c) => c.syncStatus != SyncStatus.synced).length +
      _documents.where((d) => d.syncStatus != SyncStatus.synced).length;

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getCards(
          query: _cardQuery,
          favoritesOnly: _favoritesOnly,
        ),
        _repository.getDocuments(
          query: _docQuery,
          category: _docCategory,
          includeArchived: _showArchived,
        ),
      ]);

      _cards = results[0] as List<BusinessCard>;
      _documents = results[1] as List<VaultDocument>;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setCardFilter({String? query, bool? favoritesOnly}) async {
    if (query != null) _cardQuery = query;
    if (favoritesOnly != null) _favoritesOnly = favoritesOnly;
    _cards = await _repository.getCards(
      query: _cardQuery,
      favoritesOnly: _favoritesOnly,
    );
    notifyListeners();
  }

  Future<void> setDocumentFilter({
    String? query,
    String? category,
    bool? showArchived,
  }) async {
    if (query != null) _docQuery = query;
    if (category != null) _docCategory = category;
    if (showArchived != null) _showArchived = showArchived;
    _documents = await _repository.getDocuments(
      query: _docQuery,
      category: _docCategory,
      includeArchived: _showArchived,
    );
    notifyListeners();
  }

  // ==================== CRUD KARTU BISNIS ====================

  Future<BusinessCard> saveCard(BusinessCard card) async {
    final saved = await _repository.saveCard(card);
    await loadAll();
    return saved;
  }

  Future<void> toggleFavoriteCard(BusinessCard card) async {
    await saveCard(card.copyWith(isFavorite: !card.isFavorite));
  }

  Future<void> deleteCard(String id) async {
    await _repository.deleteCard(id);
    await loadAll();
  }

  // ==================== CRUD DOKUMEN ARSIP ====================

  Future<VaultDocument> saveDocument(VaultDocument doc) async {
    final saved = await _repository.saveDocument(doc);
    await loadAll();
    return saved;
  }

  Future<void> togglePinDocument(VaultDocument doc) async {
    await saveDocument(doc.copyWith(isPinned: !doc.isPinned));
  }

  Future<void> toggleArchiveDocument(VaultDocument doc) async {
    await saveDocument(doc.copyWith(isArchived: !doc.isArchived));
  }

  Future<void> deleteDocument(String id) async {
    await _repository.deleteDocument(id);
    await loadAll();
  }

  // ==================== CLOUD SYNC ====================

  Future<SyncSummary> syncNow() async {
    _isSyncing = true;
    _statusMessage = null;
    notifyListeners();

    try {
      final summary = await _repository.syncAll();
      await loadAll();

      if (summary.error != null) {
        _statusMessage = summary.error;
      } else {
        _statusMessage =
            'Sync selesai: ${summary.pushedCards + summary.pushedDocs} unggah, '
            '${summary.pulledCards + summary.pulledDocs} unduh.';
      }
      return summary;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
