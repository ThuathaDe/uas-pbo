import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/services/firebase_bootstrap.dart';

enum UserRole { admin, user }

class AuthProvider with ChangeNotifier {
  /// Daftar 2 email admin yang ditentukan di awal.
  /// Ganti dengan dua email admin yang Anda inginkan.
  static const Set<String> adminEmails = {
    'admin1@smartvault.app',
    'admin2@smartvault.app',
  };

  FirebaseAuth? get _auth {
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  FirebaseFirestore? get _db {
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  User? _user;
  UserRole _role = UserRole.user;
  bool _isBusy = false;
  String? _errorMessage;

  User? get user => _user;
  UserRole get role => _role;
  bool get isAdmin => _role == UserRole.admin;
  bool get isFirebaseReady => FirebaseBootstrap.isAvailable && _auth != null;
  bool get isSignedIn => _user != null;
  bool get isAuthenticated => _user != null;
  bool get isBusy => _isBusy;
  bool get isLoading => _isBusy;
  String? get errorMessage => _errorMessage;

  String get displayLabel {
    if (!isFirebaseReady) return 'Mode Offline (SQLite)';
    if (_user == null) return 'Belum masuk';
    if (_user!.isAnonymous) return 'Tamu';
    final roleBadge = isAdmin ? ' [ADMIN]' : '';
    return '${_user!.email ?? _user!.uid}$roleBadge';
  }

  AuthProvider() {
    final auth = _auth;
    if (auth != null) {
      _user = auth.currentUser;
      if (_user != null) {
        _resolveRole(_user!);
      }
      auth.authStateChanges().listen((User? user) async {
        _user = user;
        if (user != null) {
          await _resolveRole(user);
        } else {
          _role = UserRole.user;
        }
        notifyListeners();
      });
    }
  }

  UserRole _roleFromEmail(String? email) {
    final normalized = email?.trim().toLowerCase();
    if (normalized != null && adminEmails.contains(normalized)) {
      return UserRole.admin;
    }
    return UserRole.user;
  }

  /// Menentukan role secara deterministik dari 2 email admin yang sudah ditentukan,
  /// sisanya otomatis menjadi UserRole.user.
  Future<void> _resolveRole(User currentUser) async {
    if (currentUser.isAnonymous) {
      _role = UserRole.user;
      notifyListeners();
      return;
    }

    final resolved = _roleFromEmail(currentUser.email);
    _role = resolved;

    try {
      final roleString = resolved == UserRole.admin ? 'admin' : 'user';
      await _db?.collection('users').doc(currentUser.uid).set({
        'email': currentUser.email,
        'role': roleString,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Abaikan jika Firestore belum aktif/offline; role tetap terbaca dari daftar admin.
    }

    notifyListeners();
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'wrong-password':
        return 'Password salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi.';
    }
  }

  Future<bool> signIn(String email, String password) async {
    final auth = _auth;
    if (auth == null) {
      _errorMessage = 'Firebase belum siap.';
      notifyListeners();
      return false;
    }

    _setBusy(true);
    _errorMessage = null;

    try {
      final cred = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (cred.user != null) {
        await _resolveRole(cred.user!);
      }
      _setBusy(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      _setBusy(false);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal login ke Firebase.';
      _setBusy(false);
      return false;
    }
  }

  Future<bool> register(String email, String password) async {
    final auth = _auth;
    if (auth == null) {
      _errorMessage = 'Firebase belum siap.';
      notifyListeners();
      return false;
    }

    _setBusy(true);
    _errorMessage = null;

    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (cred.user != null) {
        await _resolveRole(cred.user!);
      }
      _setBusy(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      _setBusy(false);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mendaftarkan akun ke Firebase.';
      _setBusy(false);
      return false;
    }
  }

  Future<bool> signInAsGuest() async {
    final auth = _auth;
    if (auth == null) {
      _errorMessage = 'Firebase belum siap.';
      notifyListeners();
      return false;
    }

    _setBusy(true);
    _errorMessage = null;

    try {
      await auth.signInAnonymously();
      _role = UserRole.user;
      _setBusy(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      _setBusy(false);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal masuk sebagai tamu.';
      _setBusy(false);
      return false;
    }
  }

  Future<bool> signInWithEmail(String email, String password) =>
      signIn(email, password);

  Future<bool> signUpWithEmail(String email, String password) =>
      register(email, password);

  Future<bool> sendPasswordReset(String email) async {
    final auth = _auth;
    if (auth == null) {
      _errorMessage = 'Firebase belum siap.';
      notifyListeners();
      return false;
    }

    _setBusy(true);
    _errorMessage = null;

    try {
      await auth.sendPasswordResetEmail(email: email.trim());
      _setBusy(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      _setBusy(false);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengirim email reset password.';
      _setBusy(false);
      return false;
    }
  }

  Future<void> signOut() async {
    await _auth?.signOut();
    _role = UserRole.user;
    notifyListeners();
  }
}