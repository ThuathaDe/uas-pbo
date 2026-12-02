import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/business_card.dart';
import '../../../data/models/ocr_scan_result.dart';
import '../../../data/services/vision_ocr_service.dart';
import '../../../providers/vault_provider.dart';

/// Form Tambah / Edit Kartu Bisnis (mendukung prefill hasil Flutter Vision OCR).
class CardFormScreen extends StatefulWidget {
  const CardFormScreen({
    super.key,
    this.existingCard,
    this.ocrResult,
  });

  final BusinessCard? existingCard;
  final OcrScanResult? ocrResult;

  @override
  State<CardFormScreen> createState() => _CardFormScreenState();
}

class _CardFormScreenState extends State<CardFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _jobController;
  late final TextEditingController _companyController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _websiteController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;

  String? _imagePath;
  String _rawOcrText = '';
  bool _isFavorite = false;
  bool _isSaving = false;
  bool _isScanningImage = false;

  @override
  void initState() {
    super.initState();
    final card = widget.existingCard;
    final ocr = widget.ocrResult;

    _nameController = TextEditingController(
      text: card?.fullName ?? ocr?.extractedName ?? '',
    );
    _jobController = TextEditingController(
      text: card?.jobTitle ?? ocr?.extractedJobTitle ?? '',
    );
    _companyController = TextEditingController(
      text: card?.company ?? ocr?.extractedCompany ?? '',
    );
    _phoneController = TextEditingController(
      text: card?.phone ?? ocr?.extractedPhone ?? '',
    );
    _emailController = TextEditingController(
      text: card?.email ?? ocr?.extractedEmail ?? '',
    );
    _websiteController = TextEditingController(
      text: card?.website ?? ocr?.extractedWebsite ?? '',
    );
    _addressController = TextEditingController(
      text: card?.address ?? ocr?.extractedAddress ?? '',
    );
    _notesController = TextEditingController(text: card?.notes ?? '');

    _imagePath = card?.imagePath ?? ocr?.imagePath;
    _rawOcrText = card?.rawOcrText ?? ocr?.rawText ?? '';
    _isFavorite = card?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _jobController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickAndScanFromGallery() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (picked == null) return;

    setState(() => _isScanningImage = true);
    try {
      final persisted =
          await VisionOcrService.instance.persistLocalImage(picked.path);
      final result = await VisionOcrService.instance.scanImage(
        imagePath: persisted,
        mode: ScanMode.businessCard,
      );

      if (!mounted) return;
      setState(() {
        _imagePath = persisted;
        _rawOcrText = result.rawText;
        if (_nameController.text.isEmpty) {
          _nameController.text = result.extractedName;
        }
        if (_jobController.text.isEmpty) {
          _jobController.text = result.extractedJobTitle;
        }
        if (_companyController.text.isEmpty) {
          _companyController.text = result.extractedCompany;
        }
        if (_phoneController.text.isEmpty) {
          _phoneController.text = result.extractedPhone;
        }
        if (_emailController.text.isEmpty) {
          _emailController.text = result.extractedEmail;
        }
        if (_websiteController.text.isEmpty) {
          _websiteController.text = result.extractedWebsite;
        }
        if (_addressController.text.isEmpty) {
          _addressController.text = result.extractedAddress;
        }
      });
    } finally {
      if (mounted) setState(() => _isScanningImage = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final existing = widget.existingCard;

      final card = BusinessCard(
        id: existing?.id ?? const Uuid().v4(),
        userId: existing?.userId,
        fullName: _nameController.text.trim(),
        jobTitle: _jobController.text.trim(),
        company: _companyController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        website: _websiteController.text.trim(),
        address: _addressController.text.trim(),
        notes: _notesController.text.trim(),
        rawOcrText: _rawOcrText,
        imagePath: _imagePath,
        cloudImageUrl: existing?.cloudImageUrl,
        isFavorite: _isFavorite,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );

      await context.read<VaultProvider>().saveCard(card);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingCard != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Kartu Bisnis' : 'Simpan Kartu Bisnis'),
        actions: [
          IconButton(
            tooltip: 'Tandai Favorit',
            icon: Icon(
              _isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _isFavorite ? AppTheme.accentGold : Colors.white,
            ),
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_imagePath != null && File(_imagePath!).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  File(_imagePath!),
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _isScanningImage ? null : _pickAndScanFromGallery,
              icon: _isScanningImage
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.document_scanner_outlined),
              label: Text(
                _imagePath == null
                    ? 'Pilih Foto Kartu & Ekstrak OCR'
                    : 'Ganti Foto & Pindai Ulang OCR',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama lengkap wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _jobController,
              decoration: const InputDecoration(
                labelText: 'Jabatan / Posisi',
                prefixIcon: Icon(Icons.work_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _companyController,
              decoration: const InputDecoration(
                labelText: 'Perusahaan / Instansi',
                prefixIcon: Icon(Icons.business_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor Telepon / WhatsApp',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _websiteController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Website / Portfolio',
                prefixIcon: Icon(Icons.language_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat Kantor',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan Pertemuan / Relasi',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
            if (_rawOcrText.isNotEmpty) ...[
              const SizedBox(height: 14),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text(
                  'Teks Mentah Hasil Flutter Vision (OCR)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SelectableText(
                      _rawOcrText,
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan ke Vault & Cloud'),
            ),
          ],
        ),
      ),
    );
  }
}
