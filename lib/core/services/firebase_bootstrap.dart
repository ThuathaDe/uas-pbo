import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';

/// Menginisialisasi Firebase secara aman.
///
/// Jika konfigurasi native (`google-services.json` / `GoogleService-Info.plist`
/// atau `firebase_options.dart`) belum dipasang, aplikasi tetap berjalan normal
/// dalam mode offline SQLite-only tanpa crash.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool _isAvailable = false;
  static String? _initError;

  static bool get isAvailable => _isAvailable;
  static String? get initError => _initError;

  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _isAvailable = true;
      _initError = null;
      debugPrint('Firebase berhasil terhubung (Mode Cloud Aktif).');
    } catch (e, stack) {
      _isAvailable = false;
      _initError = e.toString();
      debugPrint('Firebase belum terkonfigurasi, beralih ke mode offline SQLite: $e');
      debugPrint('$stack');
    }
  }
}