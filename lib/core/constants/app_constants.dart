/// Konstanta aplikasi untuk SQLite, Firestore, dan kategori arsip.
class AppConstants {
  AppConstants._();

  static const String appName = 'SmartVault';
  static const String appSubtitle = 'Business Card & Document Vault';

  // SQLite
  static const String dbName = 'smart_card_vault.db';
  static const int dbVersion = 1;
  static const String tableBusinessCards = 'business_cards';
  static const String tableVaultDocuments = 'vault_documents';

  // Firestore collections
  static const String colUsers = 'users';
  static const String colBusinessCards = 'business_cards';
  static const String colVaultDocuments = 'vault_documents';

  // Kategori dokumen arsip
  static const List<String> documentCategories = [
    'Identitas (KTP/SIM/Paspor)',
    'Invoice & Struk',
    'Kontrak & Legal',
    'Sertifikat & Ijazah',
    'Surat & Memo',
    'Lainnya',
  ];
}
