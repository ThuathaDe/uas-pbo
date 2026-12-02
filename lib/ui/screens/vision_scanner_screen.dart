import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/ocr_scan_result.dart';
import '../../data/services/vision_ocr_service.dart';
import 'cards/card_form_screen.dart';
import 'documents/document_form_screen.dart';

/// Layar pemindai Flutter Vision (Kamera langsung + Galeri + Google ML Kit OCR).
class VisionScannerScreen extends StatefulWidget {
  const VisionScannerScreen({
    super.key,
    this.initialMode = ScanMode.businessCard,
  });

  final ScanMode initialMode;

  @override
  State<VisionScannerScreen> createState() => _VisionScannerScreenState();
}

class _VisionScannerScreenState extends State<VisionScannerScreen>
    with WidgetsBindingObserver {
  late ScanMode _mode;
  CameraController? _cameraController;
  bool _isInitializingCamera = true;
  bool _isProcessing = false;
  bool _flashOn = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _mode = widget.initialMode;
    _initCamera();
  }

  Future<void> _initCamera() async {
    setState(() {
      _isInitializingCamera = true;
      _cameraError = null;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _cameraError = 'Kamera tidak tersedia. Gunakan Galeri di bawah.';
          _isInitializingCamera = false;
        });
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isInitializingCamera = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError =
            'Gagal membuka kamera ($e). Anda tetap dapat memilih foto dari Galeri.';
        _isInitializingCamera = false;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _cameraController = null;
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _toggleFlash() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      final next = !_flashOn;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      setState(() => _flashOn = next);
    } catch (_) {
      // Abaikan jika perangkat tidak memiliki flash
    }
  }

  Future<void> _captureFromCamera() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || _isProcessing) {
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final file = await controller.takePicture();
      await _processImagePath(file.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil foto: $e')),
        );
      }
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isProcessing) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );
    if (picked == null) return;

    setState(() => _isProcessing = true);
    await _processImagePath(picked.path);
  }

  Future<void> _processImagePath(String sourcePath) async {
    try {
      final savedPath =
          await VisionOcrService.instance.persistLocalImage(sourcePath);
      final result = await VisionOcrService.instance.scanImage(
        imagePath: savedPath,
        mode: _mode,
      );

      if (!mounted) return;
      setState(() => _isProcessing = false);

      final Widget nextScreen = _mode == ScanMode.businessCard
          ? CardFormScreen(ocrResult: result)
          : DocumentFormScreen(ocrResult: result);

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => nextScreen),
      );

      if (saved == true && mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses OCR Vision: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _cameraController;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Flutter Vision Scanner'),
        actions: [
          if (controller != null && controller.value.isInitialized)
            IconButton(
              icon: Icon(_flashOn ? Icons.flash_on : Icons.flash_off),
              onPressed: _toggleFlash,
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: _isInitializingCamera
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : (controller != null && controller.value.isInitialized)
                    ? CameraPreview(controller)
                    : Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white54,
                                size: 56,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _cameraError ?? 'Kamera tidak siap',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ),
          ),

          // Panduan bingkai pindai
          IgnorePointer(
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: _mode == ScanMode.businessCard ? 310 : 285,
                height: _mode == ScanMode.businessCard ? 190 : 370,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.accentTeal,
                    width: 2.5,
                  ),
                  color: Colors.transparent,
                ),
                alignment: Alignment.bottomCenter,
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _mode == ScanMode.businessCard
                        ? 'Posisikan Kartu Bisnis di dalam bingkai'
                        : 'Posisikan Dokumen di dalam bingkai',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),

          // Panel kontrol bawah
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              decoration: const BoxDecoration(
                color: Color(0xCC0F172A),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<ScanMode>(
                    segments: const [
                      ButtonSegment(
                        value: ScanMode.businessCard,
                        icon: Icon(Icons.contact_mail_outlined),
                        label: Text('Kartu Bisnis'),
                      ),
                      ButtonSegment(
                        value: ScanMode.document,
                        icon: Icon(Icons.description_outlined),
                        label: Text('Dokumen'),
                      ),
                    ],
                    selected: {_mode},
                    style: ButtonStyle(
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        return states.contains(WidgetState.selected)
                            ? Colors.white
                            : const Color(0xFFCBD5E1);
                      }),
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        return states.contains(WidgetState.selected)
                            ? AppTheme.accentTeal
                            : const Color(0xFF1E293B);
                      }),
                    ),
                    onSelectionChanged: (selection) {
                      setState(() => _mode = selection.first);
                    },
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            onPressed: _isProcessing ? null : _pickFromGallery,
                            icon: const Icon(Icons.photo_library_outlined),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Galeri',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: (controller != null &&
                                controller.value.isInitialized &&
                                !_isProcessing)
                            ? _captureFromCamera
                            : _pickFromGallery,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            color: AppTheme.accentTeal,
                          ),
                          child: _isProcessing
                              ? const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 32,
                                ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            onPressed: _isProcessing
                                ? null
                                : () {
                                    final screen = _mode == ScanMode.businessCard
                                        ? const CardFormScreen()
                                        : const DocumentFormScreen();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => screen),
                                    );
                                  },
                            icon: const Icon(Icons.edit_note_outlined),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Manual',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
