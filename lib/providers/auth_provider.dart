import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/services/firebase_bootstrap.dart';
import '../data/services/firebase_service.dart';


/// Provider autentikasi Firebase untuk sinkronisasi cloud SmartVault.
class AuthProvider extends ChangeNotifier {
  AuthProvider({FirebaseService? firebaseService})
      : _firebase = firebaseService ?? FirebaseService.instance {
    _user = _firebase.currentUser;
    _authSub = _firebase.authStateChanges().listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  final FirebaseService _firebase;
  StreamSubscription<User?>? _authSub;

  User? _user;
  bool _isBusy = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isFirebaseReady => FirebaseBootstrap.isAvailable;
  String? get firebaseInitError => FirebaseBootstrap.initError;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  String get displayLabel {
    if (!isFirebaseReady) return 'Mode Offline (SQLite)';
    if (_user == null) return 'Belum Login Cloud';
    if (_user!.isAnonymous) return 'Pengguna Tamu (${_user!.uid.substring(0, 6)})';
    return _user!.email ?? _user!.uid;
  }

  Future<bool> signIn(String email, String password) async {
    return _runAuthAction(() async {
      await _firebase.signInWithEmail(email: email, password: password);
    });
  }

  Future<bool> register(String email, String password) async {
    return _runAuthAction(() async {
      await _firebase.registerWithEmail(email: email, password: password);
    });
  }

  Future<bool> signInAsGuest() async {
    return _runAuthAction(() async {
      await _firebase.signInAnonymously();
    });
  }

  Future<void> signOut() async {
    _errorMessage = null;
    await _firebase.signOut();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? e.code;
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
