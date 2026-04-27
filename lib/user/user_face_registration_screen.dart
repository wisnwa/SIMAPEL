// user_face_registration_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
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
    // Inisialisasi service untuk mobile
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
      _cameraController = CameraController(frontCamera, ResolutionPreset.medium,
          enableAudio: false);
      await _cameraController!.initialize();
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

  Future<void> _captureAndValidateFace() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized)
      return;
    setState(() => _isProcessing = true);
    try {
      final XFile picture = await _cameraController!.takePicture();
      final bytes = await picture.readAsBytes();
      final String base64Str = base64Encode(bytes);

      // Dapatkan embedding via service (bisa web atau mobile)
      final embedding =
          await FaceRecognitionService.getFaceEmbedding(base64Str);
      if (embedding == null) {
        setState(() => _isProcessing = false);
        _showSnack(
            "Wajah tidak terdeteksi! Pastikan wajah jelas dan pencahayaan cukup.",
            Colors.orange);
        return;
      }

      setState(() {
        _capturedImageBase64 = base64Str;
        _capturedFaceEmbedding = embedding;
        _isProcessing = false;
      });
      _showSnack("Wajah berhasil dideteksi!", Colors.green);
    } catch (e) {
      setState(() => _isProcessing = false);
      _showSnack("Gagal memproses gambar.", Colors.red);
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
