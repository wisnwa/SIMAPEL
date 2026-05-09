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
  // FIX: Tipe konsisten List<double> bukan List<double>? yang ambigu
  List<double>? _capturedFaceEmbedding;
  bool _isProcessing = false;

  int _retryCount = 0;
  static const int _maxRetries = 3;
  static const int _retryDelayMs = 800;

  @override
  void initState() {
    super.initState();
    _initCamera();
    // FIX: Hanya panggil initMobile, tidak ada kIsWeb branch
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
      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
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

  Future<void> _captureAndValidateFace() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    setState(() => _isProcessing = true);
    _retryCount = 0;
    await _captureWithRetry();
  }

  Future<void> _captureWithRetry() async {
    try {
      final XFile picture = await _cameraController!.takePicture();
      final bytes = await picture.readAsBytes();
      final base64Original = base64Encode(bytes);

      debugPrint(
          '[FaceRegistration] Attempting face detection (try ${_retryCount + 1}/$_maxRetries)...');

      // FIX: Selalu pakai FaceRecognitionService, tidak ada JS path
      final List<double>? embedding =
          await FaceRecognitionService.getFaceEmbedding(base64Original);

      if (embedding == null || embedding.isEmpty) {
        _retryCount++;
        if (_retryCount < _maxRetries) {
          debugPrint(
              '[FaceRegistration] Retry $_retryCount: Face not detected, retrying in ${_retryDelayMs}ms...');
          await Future.delayed(const Duration(milliseconds: _retryDelayMs));
          if (mounted) await _captureWithRetry();
        } else {
          debugPrint(
              '[FaceRegistration] Max retries reached, using fallback mode');
          if (mounted) {
            _showSnack(
              "Tidak dapat mendeteksi wajah setelah $_maxRetries percobaan.\n"
              "Pastikan pencahayaan cukup dan wajah terlihat jelas.",
              Colors.orange,
            );
            setState(() {
              _capturedImageBase64 = base64Original;
              _capturedFaceEmbedding = null; // null = tidak ada embedding valid
              _isProcessing = false;
            });
          }
        }
        return;
      }

      debugPrint(
          '[FaceRegistration] Face detected successfully, embedding size: ${embedding.length}');
      if (mounted) {
        setState(() {
          _capturedImageBase64 = base64Original;
          // FIX: Simpan langsung sebagai List<double>, sudah guaranteed dari service
          _capturedFaceEmbedding = embedding;
          _isProcessing = false;
          _retryCount = 0;
        });
        _showSnack("Wajah berhasil dideteksi!", Colors.green);
      }
    } catch (e) {
      debugPrint('[FaceRegistration] Capture error: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
        _showSnack("Error: $e", Colors.red);
      }
    }
  }

  Future<void> _saveAndProceed() async {
    if (_capturedImageBase64 == null) return;

    setState(() => _isProcessing = true);
    try {
      // FIX: Simpan sebagai List<double> langsung — bukan List<num>
      // Firestore menyimpan number list dengan tipe yang konsisten
      final Map<String, dynamic> dataToSave = {
        'fotovalidation64': _capturedImageBase64,
      };

      if (_capturedFaceEmbedding != null &&
          _capturedFaceEmbedding!.isNotEmpty) {
        // FIX: Konversi eksplisit ke List<double> untuk konsistensi Firestore
        final List<double> embeddingToSave =
            _capturedFaceEmbedding!.map((e) => e.toDouble()).toList();
        dataToSave['face_embedding'] = embeddingToSave;

        debugPrint(
            '[FaceRegistration] Saving embedding with ${embeddingToSave.length} dimensions');
      } else {
        // Jika fallback (tidak terdeteksi), simpan list kosong
        // agar absen_user_screen tahu embedding belum valid
        dataToSave['face_embedding'] = <double>[];
        debugPrint('[FaceRegistration] Saving empty embedding (fallback mode)');
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .set(dataToSave, SetOptions(merge: true));

      debugPrint(
          '[FaceRegistration] Data wajah berhasil disimpan untuk user: ${widget.userId}');

      if (mounted) {
        _showSnack("Data wajah berhasil disimpan!", Colors.green);
        Navigator.pushReplacementNamed(
          context,
          '/user_dashboard',
          arguments: widget.userId,
        );
      }
    } catch (e) {
      debugPrint('[FaceRegistration] Error menyimpan: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
        _showSnack("Gagal menyimpan: $e", Colors.red);
      }
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      duration: const Duration(seconds: 3),
    ));
  }

  // ── UI tidak diubah sama sekali ─────────────────────────────────────────────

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
              const Text("Harap ambil foto wajah Anda dengan jelas.",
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
      return ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Image.memory(
          base64Decode(_capturedImageBase64!),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    }
    if (_isCameraInitialized) {
      return CameraPreview(_cameraController!);
    }
    return const Center(child: CircularProgressIndicator(color: Colors.white));
  }

  Widget _buildActionButtons() {
    if (_isProcessing || _isCameraDenied || !_isCameraInitialized) {
      return const SizedBox.shrink();
    }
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
