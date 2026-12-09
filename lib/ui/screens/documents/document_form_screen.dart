import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/ocr_scan_result.dart';
import '../../../data/models/vault_document.dart';
import '../../../data/services/vision_ocr_service.dart';
import '../../../providers/vault_provider.dart';

/// Form Tambah / Edit Dokumen Arsip (mendukung prefill hasil Flutter Vision OCR).
class DocumentFormScreen extends StatefulWidget {
  const DocumentFormScreen({
    super.key,
    this.existingDocument,
    this.ocrResult,
  });

  final VaultDocument? existingDocument;
  final OcrScanResult? ocrResult;

  @override
  State<DocumentFormScreen> createState() => _DocumentFormScreenState();
}

class _DocumentFormScreenState extends State<DocumentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _docNumberController;
  late final TextEditingController _tagsController;
  late final TextEditingController _extractedTextController;
  late final TextEditingController _notesController;

  late String _category;
  String? _imagePath;
  bool _isPinned = false;
  bool _isSaving = false;
  bool _isScanningImage = false;

  @override
  void initState() {
    super.initState();
    final doc = widget.existingDocument;
    final ocr = widget.ocrResult;

    _titleController = TextEditingController(
      text: doc?.title ?? ocr?.suggestedDocTitle ?? '',
    );
    _docNumberController = TextEditingController(
      text: doc?.documentNumber ?? ocr?.extractedDocNumber ?? '',
    );
    _tagsController = TextEditingController(
      text: doc?.tags.join(', ') ?? '',
    );
    _extractedTextController = TextEditingController(
      text: doc?.extractedText ?? ocr?.rawText ?? '',
    );
    _notesController = TextEditingController(text: doc?.notes ?? '');

    final initialCategory =
        doc?.category ?? ocr?.suggestedDocCategory ?? 'Lainnya';
    _category = AppConstants.documentCategories.contains(initialCategory)
        ? initialCategory
        : 'Lainnya';

    _imagePath = doc?.imagePath ?? ocr?.imagePath;
    _isPinned = doc?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _docNumberController.dispose();
    _tagsController.dispose();
    _extractedTextController.dispose();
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
        mode: ScanMode.document,
      );

      if (!mounted) return;
      setState(() {
        _imagePath = persisted;
        _extractedTextController.text = result.rawText;
        if (_titleController.text.isEmpty) {
          _titleController.text = result.suggestedDocTitle;
        }
        if (_docNumberController.text.isEmpty) {
          _docNumberController.text = result.extractedDocNumber;
        }
        if (AppConstants.documentCategories
            .contains(result.suggestedDocCategory)) {
          _category = result.suggestedDocCategory;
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
      final existing = widget.existingDocument;
      final parsedTags = _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      final doc = VaultDocument(
        id: existing?.id ?? const Uuid().v4(),
        userId: existing?.userId,
        title: _titleController.text.trim(),
        category: _category,
        documentNumber: _docNumberController.text.trim(),
        extractedText: _extractedTextController.text.trim(),
        tags: parsedTags,
        notes: _notesController.text.trim(),
        imagePath: _imagePath,
        cloudFileUrl: existing?.cloudFileUrl,
        isPinned: _isPinned,
        isArchived: existing?.isArchived ?? false,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );

      await context.read<VaultProvider>().saveDocument(doc);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingDocument != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Dokumen Arsip' : 'Simpan Dokumen Arsip'),
        actions: [
          IconButton(
            tooltip: 'Sematkan Dokumen',
            icon: Icon(
              _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: _isPinned ? AppTheme.accentGold : Colors.white,
            ),
            onPressed: () => setState(() => _isPinned = !_isPinned),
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
                  height: 180,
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
                    ? 'Pilih Foto Dokumen & Ekstrak OCR'
                    : 'Ganti Foto & Pindai Ulang OCR',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul Dokumen *',
                prefixIcon: Icon(Icons.title_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Judul dokumen wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Kategori Arsip',
                prefixIcon: Icon(Icons.folder_outlined),
              ),
              items: AppConstants.documentCategories
                  .map(
                    (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _docNumberController,
              decoration: const InputDecoration(
                labelText: 'Nomor Dokumen / NIK / Invoice',
                prefixIcon: Icon(Icons.numbers_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tagsController,
              decoration: const InputDecoration(
                labelText: 'Tag (pisahkan dengan koma)',
                hintText: 'pajak, 2026, penting',
                prefixIcon: Icon(Icons.sell_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _extractedTextController,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Isi Teks Dokumen (Hasil OCR / Dapat Diedit)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Tambahan',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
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
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan ke Arsip & Cloud'),
            ),
          ],
        ),
      ),
    );
  }
}
