/// Jenis pemindaian Flutter Vision.
enum ScanMode {
  businessCard('Kartu Bisnis'),
  document('Dokumen Arsip');

  const ScanMode(this.label);
  final String label;
}

/// Hasil ekstraksi teks cerdas dari Flutter Vision (ML Kit OCR).
class OcrScanResult {
  const OcrScanResult({
    required this.mode,
    required this.imagePath,
    required this.rawText,
    required this.blockCount,
    this.extractedName = '',
    this.extractedJobTitle = '',
    this.extractedCompany = '',
    this.extractedPhone = '',
    this.extractedEmail = '',
    this.extractedWebsite = '',
    this.extractedAddress = '',
    this.suggestedDocTitle = '',
    this.suggestedDocCategory = 'Lainnya',
    this.extractedDocNumber = '',
  });

  final ScanMode mode;
  final String imagePath;
  final String rawText;
  final int blockCount;

  // Field terstruktur untuk Kartu Bisnis
  final String extractedName;
  final String extractedJobTitle;
  final String extractedCompany;
  final String extractedPhone;
  final String extractedEmail;
  final String extractedWebsite;
  final String extractedAddress;

  // Field terstruktur untuk Dokumen Arsip
  final String suggestedDocTitle;
  final String suggestedDocCategory;
  final String extractedDocNumber;
}
