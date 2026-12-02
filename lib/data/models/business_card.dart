import 'package:cloud_firestore/cloud_firestore.dart';
import 'sync_status.dart';

/// Model data Kartu Nama Bisnis hasil pemindaian OCR atau input manual.
class BusinessCard {
  const BusinessCard({
    required this.id,
    this.userId,
    required this.fullName,
    this.jobTitle = '',
    this.company = '',
    this.phone = '',
    this.email = '',
    this.website = '',
    this.address = '',
    this.notes = '',
    this.rawOcrText = '',
    this.imagePath,
    this.cloudImageUrl,
    this.isFavorite = false,
    this.syncStatus = SyncStatus.localOnly,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? userId;
  final String fullName;
  final String jobTitle;
  final String company;
  final String phone;
  final String email;
  final String website;
  final String address;
  final String notes;
  final String rawOcrText;
  final String? imagePath;
  final String? cloudImageUrl;
  final bool isFavorite;
  final SyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  BusinessCard copyWith({
    String? id,
    String? userId,
    String? fullName,
    String? jobTitle,
    String? company,
    String? phone,
    String? email,
    String? website,
    String? address,
    String? notes,
    String? rawOcrText,
    String? imagePath,
    String? cloudImageUrl,
    bool? isFavorite,
    SyncStatus? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BusinessCard(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      jobTitle: jobTitle ?? this.jobTitle,
      company: company ?? this.company,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      website: website ?? this.website,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      rawOcrText: rawOcrText ?? this.rawOcrText,
      imagePath: imagePath ?? this.imagePath,
      cloudImageUrl: cloudImageUrl ?? this.cloudImageUrl,
      isFavorite: isFavorite ?? this.isFavorite,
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
      'full_name': fullName,
      'job_title': jobTitle,
      'company': company,
      'phone': phone,
      'email': email,
      'website': website,
      'address': address,
      'notes': notes,
      'raw_ocr_text': rawOcrText,
      'image_path': imagePath,
      'cloud_image_url': cloudImageUrl,
      'is_favorite': isFavorite ? 1 : 0,
      'sync_status': syncStatus.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Parsing dari baris SQLite.
  factory BusinessCard.fromSqliteMap(Map<String, dynamic> map) {
    return BusinessCard(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      fullName: (map['full_name'] as String?) ?? '',
      jobTitle: (map['job_title'] as String?) ?? '',
      company: (map['company'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      website: (map['website'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      rawOcrText: (map['raw_ocr_text'] as String?) ?? '',
      imagePath: map['image_path'] as String?,
      cloudImageUrl: map['cloud_image_url'] as String?,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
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
      'fullName': fullName,
      'jobTitle': jobTitle,
      'company': company,
      'phone': phone,
      'email': email,
      'website': website,
      'address': address,
      'notes': notes,
      'rawOcrText': rawOcrText,
      'cloudImageUrl': cloudImageUrl,
      'isFavorite': isFavorite,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Parsing dari dokumen Firestore.
  factory BusinessCard.fromFirestoreMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    return BusinessCard(
      id: (map['id'] as String?) ?? docId ?? '',
      userId: map['userId'] as String?,
      fullName: (map['fullName'] as String?) ?? '',
      jobTitle: (map['jobTitle'] as String?) ?? '',
      company: (map['company'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      website: (map['website'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      rawOcrText: (map['rawOcrText'] as String?) ?? '',
      cloudImageUrl: map['cloudImageUrl'] as String?,
      isFavorite: (map['isFavorite'] as bool?) ?? false,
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
