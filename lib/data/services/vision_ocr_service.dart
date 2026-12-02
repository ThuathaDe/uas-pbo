import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/ocr_scan_result.dart';

/// Layanan Flutter Vision berbasis Google ML Kit Text Recognition.
///
/// Melakukan OCR pada foto kartu bisnis maupun dokumen arsip, kemudian
/// mengekstrak field terstruktur secara otomatis menggunakan heuristik teks.
class VisionOcrService {
  VisionOcrService._();
  static final VisionOcrService instance = VisionOcrService._();

  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  /// Menyalin file gambar sementara ke direktori permanen aplikasi agar tidak terhapus.
  Future<String> persistLocalImage(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final vaultImagesDir = Directory(p.join(appDir.path, 'vault_images'));
    if (!await vaultImagesDir.exists()) {
      await vaultImagesDir.create(recursive: true);
    }

    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final fileName = '${const Uuid().v4()}$ext';
    final targetPath = p.join(vaultImagesDir.path, fileName);

    final copied = await File(sourcePath).copy(targetPath);
    return copied.path;
  }

  /// Menjalankan OCR pada gambar dan mengembalikan hasil ekstraksi terstruktur.
  Future<OcrScanResult> scanImage({
    required String imagePath,
    required ScanMode mode,
  }) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognized = await _textRecognizer.processImage(inputImage);

    final rawText = recognized.text.trim();
    final lines = recognized.blocks
        .expand((block) => block.lines)
        .map((line) => line.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    if (mode == ScanMode.businessCard) {
      return _parseBusinessCard(
        imagePath: imagePath,
        rawText: rawText,
        lines: lines,
        blockCount: recognized.blocks.length,
      );
    }

    return _parseDocument(
      imagePath: imagePath,
      rawText: rawText,
      lines: lines,
      blockCount: recognized.blocks.length,
    );
  }

  OcrScanResult _parseBusinessCard({
    required String imagePath,
    required String rawText,
    required List<String> lines,
    required int blockCount,
  }) {
    final emailRegex = RegExp(
      r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
    );
    final phoneRegex = RegExp(
      r'(?:(?:\+|00)?62|0)[\s\-()]*(?:\d[\s\-()]*){7,13}\d',
    );
    final urlRegex = RegExp(
      r'(?:https?:\/\/)?(?:www\.)?[a-zA-Z0-9\-]+\.[a-zA-Z]{2,}(?:\/[^\s]*)?',
      caseSensitive: false,
    );

    final jobKeywords = [
      'ceo',
      'cto',
      'cfo',
      'coo',
      'founder',
      'co-founder',
      'director',
      'direktur',
      'manager',
      'manajer',
      'head of',
      'lead',
      'supervisor',
      'engineer',
      'developer',
      'architect',
      'designer',
      'consultant',
      'konsultan',
      'marketing',
      'sales',
      'executive',
      'specialist',
      'analyst',
      'staff',
      'officer',
    ];

    final companyKeywords = [
      'pt ',
      'pt.',
      'cv ',
      'cv.',
      'tbk',
      'inc',
      'ltd',
      'llc',
      'corp',
      'group',
      'studio',
      'solutions',
      'technologies',
      'teknologi',
      'digital',
      'indonesia',
      'nusantara',
      'karya',
      'mandiri',
    ];

    final addressKeywords = [
      'jl.',
      'jl ',
      'jalan',
      'gedung',
      'tower',
      'lantai',
      'lt.',
      'floor',
      'suite',
      'blok',
      'kav',
      'kec.',
      'kel.',
      'kota',
      'jakarta',
      'bandung',
      'surabaya',
      'yogyakarta',
      'semarang',
      'medan',
      'bali',
    ];

    String email = '';
    String phone = '';
    String website = '';
    String jobTitle = '';
    String company = '';
    final addressParts = <String>[];
    final nameCandidates = <String>[];

    for (final line in lines) {
      final lower = line.toLowerCase();

      if (email.isEmpty) {
        final emailMatch = emailRegex.firstMatch(line);
        if (emailMatch != null) {
          email = emailMatch.group(0) ?? '';
          continue;
        }
      }

      if (phone.isEmpty) {
        final phoneMatch = phoneRegex.firstMatch(line);
        if (phoneMatch != null) {
          phone = phoneMatch.group(0)?.trim() ?? '';
          continue;
        }
      }

      if (website.isEmpty && !line.contains('@')) {
        final urlMatch = urlRegex.firstMatch(line);
        if (urlMatch != null) {
          website = urlMatch.group(0) ?? '';
          continue;
        }
      }

      if (addressKeywords.any(lower.contains) ||
          RegExp(r'\b\d{5}\b').hasMatch(line)) {
        addressParts.add(line);
        continue;
      }

      if (company.isEmpty && companyKeywords.any(lower.contains)) {
        company = line;
        continue;
      }

      if (jobTitle.isEmpty && jobKeywords.any(lower.contains)) {
        jobTitle = line;
        continue;
      }

      // Kandidat nama: 2-4 kata huruf, tidak terlalu panjang, bukan angka dominan
      final digitCount = RegExp(r'\d').allMatches(line).length;
      final wordCount = line.split(RegExp(r'\s+')).length;
      if (digitCount == 0 && wordCount >= 1 && wordCount <= 5 && line.length <= 42) {
        nameCandidates.add(line);
      }
    }

    final fullName = nameCandidates.isNotEmpty ? nameCandidates.first : '';
    if (company.isEmpty && nameCandidates.length > 1) {
      company = nameCandidates[1];
    }

    return OcrScanResult(
      mode: ScanMode.businessCard,
      imagePath: imagePath,
      rawText: rawText,
      blockCount: blockCount,
      extractedName: fullName,
      extractedJobTitle: jobTitle,
      extractedCompany: company,
      extractedPhone: phone,
      extractedEmail: email,
      extractedWebsite: website,
      extractedAddress: addressParts.join(', '),
    );
  }

  OcrScanResult _parseDocument({
    required String imagePath,
    required String rawText,
    required List<String> lines,
    required int blockCount,
  }) {
    final lowerAll = rawText.toLowerCase();

    String category = 'Lainnya';
    if (_containsAny(lowerAll, [
      'nik',
      'kartu tanda penduduk',
      'provinsi',
      'kewarganegaraan',
      'paspor',
      'passport',
      'surat izin mengemudi',
    ])) {
      category = 'Identitas (KTP/SIM/Paspor)';
    } else if (_containsAny(lowerAll, [
      'invoice',
      'faktur',
      'kwitansi',
      'struk',
      'subtotal',
      'total',
      'rp ',
      'idr',
      'ppn',
      'tagihan',
    ])) {
      category = 'Invoice & Struk';
    } else if (_containsAny(lowerAll, [
      'perjanjian',
      'kontrak',
      'pasal',
      'pihak pertama',
      'pihak kedua',
      'agreement',
      'memorandum',
      'mou',
    ])) {
      category = 'Kontrak & Legal';
    } else if (_containsAny(lowerAll, [
      'sertifikat',
      'certificate',
      'ijazah',
      'diploma',
      'kelulusan',
      'penghargaan',
    ])) {
      category = 'Sertifikat & Ijazah';
    } else if (_containsAny(lowerAll, [
      'perihal',
      'kepada yth',
      'nomor surat',
      'lampiran',
      'memo',
    ])) {
      category = 'Surat & Memo';
    }

    // Ekstrak nomor dokumen (NIK 16 digit, No. Invoice, No. Surat, dll.)
    String docNumber = '';
    final nikMatch = RegExp(r'\b\d{16}\b').firstMatch(rawText);
    if (nikMatch != null) {
      docNumber = nikMatch.group(0) ?? '';
    } else {
      final noMatch = RegExp(
        r'(?:no\.?|nomor|inv|invoice|ref|kode)\s*[:#\-]?\s*([A-Z0-9\-\/\.]{4,30})',
        caseSensitive: false,
      ).firstMatch(rawText);
      if (noMatch != null) {
        docNumber = noMatch.group(1)?.trim() ?? '';
      }
    }

    final suggestedTitle = lines.firstWhere(
      (l) => l.length >= 4 && l.length <= 65,
      orElse: () => 'Dokumen Pindai',
    );

    return OcrScanResult(
      mode: ScanMode.document,
      imagePath: imagePath,
      rawText: rawText,
      blockCount: blockCount,
      suggestedDocTitle: suggestedTitle,
      suggestedDocCategory: category,
      extractedDocNumber: docNumber,
    );
  }

  bool _containsAny(String source, List<String> keywords) {
    return keywords.any(source.contains);
  }

  Future<void> dispose() async {
    await _textRecognizer.close();
  }
}
