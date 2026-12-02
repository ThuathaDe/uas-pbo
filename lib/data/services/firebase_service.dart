import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/firebase_bootstrap.dart';
import '../models/business_card.dart';
import '../models/vault_document.dart';

/// Layanan Firebase Auth, Cloud Firestore CRUD, dan Storage untuk SmartVault.
class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  bool get isReady => FirebaseBootstrap.isAvailable;

  FirebaseAuth? get _auth => isReady ? FirebaseAuth.instance : null;
  FirebaseFirestore? get _firestore =>
      isReady ? FirebaseFirestore.instance : null;
  FirebaseStorage? get _storage => isReady ? FirebaseStorage.instance : null;

  User? get currentUser => _auth?.currentUser;
  String? get activeUserId => _auth?.currentUser?.uid;

  Stream<User?> authStateChanges() {
    if (_auth == null) return const Stream<User?>.empty();
    return _auth!.authStateChanges();
  }

  // ==================== AUTHENTICATION ====================

  Future<UserCredential?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase belum dikonfigurasi.');
    }
    return auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential?> registerWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase belum dikonfigurasi.');
    }
    return auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential?> signInAnonymously() async {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase belum dikonfigurasi.');
    }
    return auth.signInAnonymously();
  }

  Future<void> signOut() async {
    await _auth?.signOut();
  }

  CollectionReference<Map<String, dynamic>>? _cardsCollection(String uid) {
    return _firestore
        ?.collection(AppConstants.colUsers)
        .doc(uid)
        .collection(AppConstants.colBusinessCards);
  }

  CollectionReference<Map<String, dynamic>>? _docsCollection(String uid) {
    return _firestore
        ?.collection(AppConstants.colUsers)
        .doc(uid)
        .collection(AppConstants.colVaultDocuments);
  }

  // ==================== FIRESTORE CRUD: BUSINESS CARDS ====================

  Future<void> upsertCard(BusinessCard card) async {
    final uid = activeUserId;
    final col = uid == null ? null : _cardsCollection(uid);
    if (col == null) return;

    final payload = card.copyWith(userId: uid).toFirestoreMap();
    await col.doc(card.id).set(payload, SetOptions(merge: true));
  }

  Future<List<BusinessCard>> fetchCards() async {
    final uid = activeUserId;
    final col = uid == null ? null : _cardsCollection(uid);
    if (col == null) return [];

    final snapshot =
        await col.orderBy('updatedAt', descending: true).get();
    return snapshot.docs
        .map((doc) => BusinessCard.fromFirestoreMap(doc.data(), docId: doc.id))
        .toList();
  }

  Stream<List<BusinessCard>> watchCards() {
    final uid = activeUserId;
    final col = uid == null ? null : _cardsCollection(uid);
    if (col == null) return const Stream<List<BusinessCard>>.empty();

    return col.orderBy('updatedAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((d) => BusinessCard.fromFirestoreMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Future<void> deleteCard(String cardId) async {
    final uid = activeUserId;
    final col = uid == null ? null : _cardsCollection(uid);
    if (col == null) return;

    await col.doc(cardId).delete();
  }

  // ==================== FIRESTORE CRUD: VAULT DOCUMENTS ====================

  Future<void> upsertDocument(VaultDocument doc) async {
    final uid = activeUserId;
    final col = uid == null ? null : _docsCollection(uid);
    if (col == null) return;

    final payload = doc.copyWith(userId: uid).toFirestoreMap();
    await col.doc(doc.id).set(payload, SetOptions(merge: true));
  }

  Future<List<VaultDocument>> fetchDocuments() async {
    final uid = activeUserId;
    final col = uid == null ? null : _docsCollection(uid);
    if (col == null) return [];

    final snapshot =
        await col.orderBy('updatedAt', descending: true).get();
    return snapshot.docs
        .map((doc) => VaultDocument.fromFirestoreMap(doc.data(), docId: doc.id))
        .toList();
  }

  Stream<List<VaultDocument>> watchDocuments() {
    final uid = activeUserId;
    final col = uid == null ? null : _docsCollection(uid);
    if (col == null) return const Stream<List<VaultDocument>>.empty();

    return col.orderBy('updatedAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((d) => VaultDocument.fromFirestoreMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Future<void> deleteDocument(String docId) async {
    final uid = activeUserId;
    final col = uid == null ? null : _docsCollection(uid);
    if (col == null) return;

    await col.doc(docId).delete();
  }

  // ==================== OPTIONAL STORAGE UPLOAD ====================

  Future<String?> uploadVaultImage({
    required String localPath,
    required String folder,
    required String fileId,
  }) async {
    final uid = activeUserId;
    final storage = _storage;
    if (uid == null || storage == null) return null;

    final file = File(localPath);
    if (!await file.exists()) return null;

    try {
      final ref = storage.ref('users/$uid/$folder/$fileId.jpg');
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      // Storage opsional: jika bucket belum aktif, metadata tetap bisa tersinkron.
      debugPrint('Upload gambar ke Firebase Storage dilewati: $e');
      return null;
    }
  }
}
