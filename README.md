# SmartVault — Smart Business Card & Document Vault

Aplikasi Flutter lengkap (`lib/` + `pubspec.yaml`) dengan tema **Smart Business Card & Document Vault (Pemindai Kartu & Arsip Dokumen)** yang menggabungkan:

1. **Flutter Vision (OCR)** — `camera`, `image_picker`, dan `google_mlkit_text_recognition` untuk memindai kartu nama bisnis dan dokumen arsip (KTP, invoice, kontrak, sertifikat, surat), lengkap dengan parser heuristik otomatis ke field terstruktur.
2. **SQLite Offline-First** — `sqflite` menyimpan seluruh kartu bisnis & dokumen secara lokal sehingga aplikasi tetap cepat dan berfungsi penuh tanpa koneksi internet.
3. **Firebase CRUD & Cloud Sync** — `firebase_core`, `firebase_auth`, `cloud_firestore`, dan `firebase_storage` untuk autentikasi (Email/Password atau Tamu) serta sinkronisasi dua arah SQLite ↔ Firestore.

## Struktur Folder `lib/`

```text
lib/
├── main.dart
├── core/
│   ├── constants/app_constants.dart
│   ├── services/firebase_bootstrap.dart
│   └── theme/app_theme.dart
├── data/
│   ├── models/
│   │   ├── business_card.dart
│   │   ├── ocr_scan_result.dart
│   │   ├── sync_status.dart
│   │   └── vault_document.dart
│   ├── repositories/
│   │   └── vault_repository.dart
│   └── services/
│       ├── firebase_service.dart
│       ├── sqlite_service.dart
│       └── vision_ocr_service.dart
├── providers/
│   ├── auth_provider.dart
│   └── vault_provider.dart
└── ui/
    ├── screens/
    │   ├── home_shell.dart
    │   ├── dashboard_screen.dart
    │   ├── vision_scanner_screen.dart
    │   ├── cloud_sync_screen.dart
    │   ├── cards/
    │   │   ├── cards_list_screen.dart
    │   │   ├── card_detail_screen.dart
    │   │   └── card_form_screen.dart
    │   └── documents/
    │       ├── documents_list_screen.dart
    │       ├── document_detail_screen.dart
    │       └── document_form_screen.dart
    └── widgets/
        ├── business_card_tile.dart
        ├── sync_badge.dart
        └── vault_document_tile.dart
```

## Cara Memakai di Project Flutter Anda

1. Salin `pubspec.yaml` dan seluruh folder `lib/` ke project Flutter Anda (atau buat platform folder di direktori ini dengan `flutter create .`).
2. Jalankan `flutter pub get`.
3. **Android (`android/app/build.gradle`)**:
   - Pastikan `minSdkVersion` minimal `21` (dibutuhkan oleh `google_mlkit_text_recognition`, `camera`, dan Firebase).
   - Tambahkan izin di `android/app/src/main/AndroidManifest.xml`:
     ```xml
     <uses-permission android:name="android.permission.CAMERA" />
     <uses-permission android:name="android.permission.INTERNET" />
     ```
4. **iOS (`ios/Runner/Info.plist`)**:
   - Tambahkan `NSCameraUsageDescription` dan `NSPhotoLibraryUsageDescription`.
5. **Firebase Setup (Opsional — jika belum ada, app otomatis berjalan di Mode Offline SQLite)**:
   - Jalankan `flutterfire configure` atau pasang `google-services.json` (`android/app/`) dan `GoogleService-Info.plist` (`ios/Runner/`).
   - Aktifkan **Authentication** (Email/Password & Anonymous) dan **Cloud Firestore** di Firebase Console.
