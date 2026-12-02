import 'package:cloud_firestore/cloud_firestore.dart';
import 'sync_status.dart';

/// Model data Dokumen Arsip (Document Vault) hasil pemindaian OCR atau unggahan.
class VaultDocument {
  const VaultDocument({
    required this.id,
    this.userId,
    required this.title,
    required this.category,
    this.documentNumber = '',
    this.extractedText = '',
    this.tags = const [],
    this.notes = '',
    this.imagePath,
    this.cloudFileUrl,
    this.isPinned = false,
    this.isArchived = false,
    this.syncStatus = SyncStatus.localOnly,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? userId;
  final String title;
  final String category;
  final String documentNumber;
  final String extractedText;
  final List<String> tags;
  final String notes;
  final String? imagePath;
  final String? cloudFileUrl;
  final bool isPinned;
  final bool isArchived;
  final SyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  VaultDocument copyWith({
    String? id,
    String? userId,
    String? title,
    String? category,
    String? documentNumber,
    String? extractedText,
    List<String>? tags,
    String? notes,
    String? imagePath,
    String? cloudFileUrl,
    bool? isPinned,
    bool? isArchived,
    SyncStatus? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VaultDocument(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      category: category ?? this.category,
      documentNumber: documentNumber ?? this.documentNumber,
      extractedText: extractedText ?? this.extractedText,
      tags: tags ?? this.tags,
      notes: notes ?? this.notes,
      imagePath: imagePath ?? this.imagePath,
      cloudFileUrl: cloudFileUrl ?? this.cloudFileUrl,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Konversi ke Map untuk disimpan di SQLite.
  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'category': category,
      'document_number': documentNumber,
      'extracted_text': extractedText,
      'tags': tags.join(','),
      'notes': notes,
      'image_path': imagePath,
      'cloud_file_url': cloudFileUrl,
      'is_pinned': isPinned ? 1 : 0,
      'is_archived': isArchived ? 1 : 0,
      'sync_status': syncStatus.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Parsing dari baris SQLite.
  factory VaultDocument.fromSqliteMap(Map<String, dynamic> map) {
    final rawTags = (map['tags'] as String?) ?? '';
    final parsedTags = rawTags
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    return VaultDocument(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      title: (map['title'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Lainnya',
      documentNumber: (map['document_number'] as String?) ?? '',
      extractedText: (map['extracted_text'] as String?) ?? '',
      tags: parsedTags,
      notes: (map['notes'] as String?) ?? '',
      imagePath: map['image_path'] as String?,
      cloudFileUrl: map['cloud_file_url'] as String?,
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      isArchived: (map['is_archived'] as int? ?? 0) == 1,
      syncStatus: SyncStatus.fromName(map['sync_status'] as String?),
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  /// Konversi ke Map untuk disimpan di Cloud Firestore.
  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'category': category,
      'documentNumber': documentNumber,
      'extractedText': extractedText,
      'tags': tags,
      'notes': notes,
      'cloudFileUrl': cloudFileUrl,
      'isPinned': isPinned,
      'isArchived': isArchived,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Parsing dari dokumen Firestore.
  factory VaultDocument.fromFirestoreMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    final rawTags = map['tags'];
    final parsedTags = rawTags is List
        ? rawTags.map((e) => e.toString()).toList()
        : <String>[];

    return VaultDocument(
      id: (map['id'] as String?) ?? docId ?? '',
      userId: map['userId'] as String?,
      title: (map['title'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Lainnya',
      documentNumber: (map['documentNumber'] as String?) ?? '',
      extractedText: (map['extractedText'] as String?) ?? '',
      tags: parsedTags,
      notes: (map['notes'] as String?) ?? '',
      cloudFileUrl: map['cloudFileUrl'] as String?,
      isPinned: (map['isPinned'] as bool?) ?? false,
      isArchived: (map['isArchived'] as bool?) ?? false,
      syncStatus: SyncStatus.synced,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
