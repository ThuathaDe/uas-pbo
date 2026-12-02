import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../models/business_card.dart';
import '../models/sync_status.dart';
import '../models/vault_document.dart';

/// Layanan penyimpanan lokal SQLite untuk Smart Business Card & Document Vault.
class SqliteService {
  SqliteService._();
  static final SqliteService instance = SqliteService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, AppConstants.dbName);

    return openDatabase(
      fullPath,
      version: AppConstants.dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ${AppConstants.tableBusinessCards} (
            id TEXT PRIMARY KEY,
            user_id TEXT,
            full_name TEXT NOT NULL,
            job_title TEXT,
            company TEXT,
            phone TEXT,
            email TEXT,
            website TEXT,
            address TEXT,
            notes TEXT,
            raw_ocr_text TEXT,
            image_path TEXT,
            cloud_image_url TEXT,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            sync_status TEXT NOT NULL DEFAULT 'localOnly',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE ${AppConstants.tableVaultDocuments} (
            id TEXT PRIMARY KEY,
            user_id TEXT,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            document_number TEXT,
            extracted_text TEXT,
            tags TEXT,
            notes TEXT,
            image_path TEXT,
            cloud_file_url TEXT,
            is_pinned INTEGER NOT NULL DEFAULT 0,
            is_archived INTEGER NOT NULL DEFAULT 0,
            sync_status TEXT NOT NULL DEFAULT 'localOnly',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_cards_updated ON ${AppConstants.tableBusinessCards}(updated_at DESC)',
        );
        await db.execute(
          'CREATE INDEX idx_docs_updated ON ${AppConstants.tableVaultDocuments}(updated_at DESC)',
        );
      },
    );
  }

  // ==================== BUSINESS CARDS CRUD ====================

  Future<void> upsertCard(BusinessCard card) async {
    final db = await database;
    await db.insert(
      AppConstants.tableBusinessCards,
      card.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<BusinessCard>> getAllCards({
    String? query,
    bool favoritesOnly = false,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (favoritesOnly) {
      whereClauses.add('is_favorite = ?');
      whereArgs.add(1);
    }

    if (query != null && query.trim().isNotEmpty) {
      final like = '%${query.trim()}%';
      whereClauses.add(
        '(full_name LIKE ? OR company LIKE ? OR job_title LIKE ? OR phone LIKE ? OR email LIKE ?)',
      );
      whereArgs.addAll([like, like, like, like, like]);
    }

    final rows = await db.query(
      AppConstants.tableBusinessCards,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'is_favorite DESC, updated_at DESC',
    );

    return rows.map(BusinessCard.fromSqliteMap).toList();
  }

  Future<BusinessCard?> getCardById(String id) async {
    final db = await database;
    final rows = await db.query(
      AppConstants.tableBusinessCards,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return BusinessCard.fromSqliteMap(rows.first);
  }

  Future<int> deleteCard(String id) async {
    final db = await database;
    return db.delete(
      AppConstants.tableBusinessCards,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<BusinessCard>> getPendingCards() async {
    final db = await database;
    final rows = await db.query(
      AppConstants.tableBusinessCards,
      where: 'sync_status != ?',
      whereArgs: [SyncStatus.synced.name],
    );
    return rows.map(BusinessCard.fromSqliteMap).toList();
  }

  // ==================== VAULT DOCUMENTS CRUD ====================

  Future<void> upsertDocument(VaultDocument doc) async {
    final db = await database;
    await db.insert(
      AppConstants.tableVaultDocuments,
      doc.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<VaultDocument>> getAllDocuments({
    String? query,
    String? category,
    bool includeArchived = false,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (!includeArchived) {
      whereClauses.add('is_archived = ?');
      whereArgs.add(0);
    }

    if (category != null && category.isNotEmpty && category != 'Semua') {
      whereClauses.add('category = ?');
      whereArgs.add(category);
    }

    if (query != null && query.trim().isNotEmpty) {
      final like = '%${query.trim()}%';
      whereClauses.add(
        '(title LIKE ? OR document_number LIKE ? OR extracted_text LIKE ? OR tags LIKE ?)',
      );
      whereArgs.addAll([like, like, like, like]);
    }

    final rows = await db.query(
      AppConstants.tableVaultDocuments,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'is_pinned DESC, updated_at DESC',
    );

    return rows.map(VaultDocument.fromSqliteMap).toList();
  }

  Future<VaultDocument?> getDocumentById(String id) async {
    final db = await database;
    final rows = await db.query(
      AppConstants.tableVaultDocuments,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return VaultDocument.fromSqliteMap(rows.first);
  }

  Future<int> deleteDocument(String id) async {
    final db = await database;
    return db.delete(
      AppConstants.tableVaultDocuments,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<VaultDocument>> getPendingDocuments() async {
    final db = await database;
    final rows = await db.query(
      AppConstants.tableVaultDocuments,
      where: 'sync_status != ?',
      whereArgs: [SyncStatus.synced.name],
    );
    return rows.map(VaultDocument.fromSqliteMap).toList();
  }
}
