// user_face_registration_screen.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image/image.dart' as img;
import '../face_recognition_service.dart';

class UserFaceRegistrationScreen extends StatefulWidget {
  final String userId;
  const UserFaceRegistrationScreen({Key? key, required this.userId})
      : super(key: key);

  @override
  State<UserFaceRegistrationScreen> createState() =>
      _UserFaceRegistrationScreenState();
}

class _UserFaceRegistrationScreenState
    extends State<UserFaceRegistrationScreen> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isCameraDenied = false;

  String? _capturedImageBase64;
  List<double>? _capturedFaceEmbedding;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
    if (!kIsWeb) {
      FaceRecognitionService.initMobile();
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    FaceRecognitionService.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _isCameraDenied = true);
        return;
      }
      final frontCamera = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first);
      _cameraController = CameraController(frontCamera, ResolutionPreset.high,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
      await _cameraController!.initialize();
      await _cameraController!.setFocusMode(FocusMode.auto);
      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _isCameraDenied = false;
      });
    } catch (e) {
      setState(() => _isCameraDenied = true);
      debugPrint("Camera init error: $e");
    }
  }

  /// Preprocessing gambar yang aman dan kompatibel
  Future<(String? base64Processed, List<double>? embedding)>
      _processImageForFace(Uint8List originalBytes) async {
    // Decode image
    img.Image? original = img.decodeImage(originalBytes);
    if (original == null) return (null, null);

    // Auto-orientasi
    original = img.bakeOrientation(original);

    // === CROP area tengah persegi (1:1) dengan estimasi wajah di tengah atas ===
    int size =
        original.width < original.height ? original.width : original.height;
    int left = (original.width - size) ~/ 2;
    int top = ((original.height - size) ~/ 3).clamp(0, original.height - size);

    // Pastikan tidak out of range
    if (left < 0) left = 0;
    if (top < 0) top = 0;
    int cropWidth = size;
    int cropHeight = size;
    if (left + cropWidth > original.width) cropWidth = original.width - left;
    if (top + cropHeight > original.height) cropHeight = original.height - top;

    // Crop menggunakan posisi (x, y, width, height)
    img.Image cropped = img.copyCrop(
      original,
      x: left,
      y: top,
      width: cropWidth,
      height: cropHeight,
    );

    // Resize ke 160x160
    img.Image resized = img.copyResize(cropped, width: 160, height: 160);

    // === Enhance kontras dan brightness dengan fungsi yang pasti ada ===
    // Fungsi contrast dan brightness menerima (Image, double)
    img.Image enhanced = img.adjustColor(
      resized,
      contrast: 1.2,
      brightness: 0.1,
    );

    // Encode ke JPG
    Uint8List processedBytes =
        Uint8List.fromList(img.encodeJpg(enhanced, quality: 90));
    String base64Processed = base64Encode(processedBytes);

    // Ekstrak embedding
    final embedding =
        await FaceRecognitionService.getFaceEmbedding(base64Processed);
    return (base64Processed, embedding);
  }

  Future<void> _captureAndValidateFace() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized)
      return;
    setState(() => _isProcessing = true);
    try {
      final XFile picture = await _cameraController!.takePicture();
      final bytes = await picture.readAsBytes();

      final (processedBase64, embedding) = await _processImageForFace(bytes);

      if (embedding == null || processedBase64 == null) {
        setState(() => _isProcessing = false);
        _showSnack(
            "Wajah tidak terdeteksi! Pastikan wajah jelas, cahaya cukup, dan tepat di tengah.",
            Colors.orange);
        return;
      }

      setState(() {
        _capturedImageBase64 = processedBase64;
        _capturedFaceEmbedding = embedding;
        _isProcessing = false;
      });
      _showSnack("Wajah berhasil dideteksi!", Colors.green);
    } catch (e) {
      setState(() => _isProcessing = false);
      _showSnack("Error: $e", Colors.red);
    }
  }

  Future<void> _saveAndProceed() async {
    if (_capturedImageBase64 == null || _capturedFaceEmbedding == null) return;
    setState(() => _isProcessing = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .set({
        'fotovalidation64': _capturedImageBase64,
        'face_embedding': _capturedFaceEmbedding,
      }, SetOptions(merge: true));
      if (mounted) {
        _showSnack("Data wajah berhasil disimpan!", Colors.green);
        Navigator.pushReplacementNamed(context, '/user_dashboard',
            arguments: widget.userId);
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      _showSnack("Gagal menyimpan: $e", Colors.red);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: color,
        duration: const Duration(seconds: 3)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text("Registrasi Wajah",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.face_retouching_natural,
                  size: 50, color: Color(0xFF0066B3)),
              const SizedBox(height: 16),
              const Text("Keamanan Absensi",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                  "Harap upload wajah Anda terlebih dahulu sebelum masuk.",
                  textAlign: TextAlign.center),
              const SizedBox(height: 32),
              Container(
                width: 280,
                height: 350,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF0066B3), width: 3),
                ),
                child: _buildCameraOrPreview(),
              ),
              const SizedBox(height: 32),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraOrPreview() {
    if (_isCameraDenied) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.no_photography, color: Colors.white54, size: 50),
            const SizedBox(height: 16),
            const Text("Akses kamera diperlukan",
                style: TextStyle(color: Colors.white70)),
            ElevatedButton(
                onPressed: _initCamera, child: const Text("Coba lagi")),
          ],
        ),
      );
    }
    if (_isProcessing) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white));
    }
    if (_capturedImageBase64 != null) {
      return Image.memory(base64Decode(_capturedImageBase64!),
          fit: BoxFit.cover);
    }
    if (_isCameraInitialized) {
      return CameraPreview(_cameraController!);
    }
    return const Center(child: CircularProgressIndicator(color: Colors.white));
  }

  Widget _buildActionButtons() {
    if (_isProcessing || _isCameraDenied || !_isCameraInitialized)
      return const SizedBox.shrink();
    if (_capturedImageBase64 != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _capturedImageBase64 = null;
              _capturedFaceEmbedding = null;
            }),
            icon: const Icon(Icons.refresh),
            label: const Text("Ulang Foto"),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _saveAndProceed,
            icon: const Icon(Icons.check_circle),
            label: const Text("Konfirmasi"),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
        ],
      );
    }
    return ElevatedButton.icon(
      onPressed: _captureAndValidateFace,
      icon: const Icon(Icons.camera_alt),
      label: const Text("Ambil Foto"),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0066B3),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      ),
    );
  }
}

