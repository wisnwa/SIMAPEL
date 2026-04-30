import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// Jembatan Modern JS Interop untuk Face-API.js
@JS('getFaceDescriptor')
external JSPromise getFaceDescriptorJS(JSString base64Image);
// TAMBAHKAN INI — setelah deklarasi getFaceDescriptorJS
@JS('fixIOSCameraPreview')
external void fixIOSCameraPreviewJS();

class UserFaceRegistrationScreen extends StatefulWidget {
  final String userId;
  const UserFaceRegistrationScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<UserFaceRegistrationScreen> createState() => _UserFaceRegistrationScreenState();
}

class _UserFaceRegistrationScreenState extends State<UserFaceRegistrationScreen> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isCameraDenied = false;

  String? _capturedImageBase64; // Menyimpan hasil foto Base64 sementara
  List<double>? _capturedFaceEmbedding; // Menyimpan hasil ekstrak struktur wajah
  bool _isProcessing = false; // Animasi loading saat AI memproses gambar

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _isCameraDenied = true);
        return;
      }
      
      // Wajib gunakan kamera depan
      final frontCamera = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
      
      _cameraController = CameraController(frontCamera, ResolutionPreset.medium, enableAudio: false);
      await _cameraController!.initialize();
      
      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _isCameraDenied = false;
      });

      // FIX: Beri jeda agar Flutter selesai menggambar CameraPreview ke Web Canvas
      if (kIsWeb) {
        Future.delayed(const Duration(milliseconds: 500), () {
          fixIOSCameraPreviewJS();
        });
      }

    } catch (e) {
      setState(() => _isCameraDenied = true);
      debugPrint("Error Inisialisasi Kamera: $e");
      // TAMPILKAN LOG ERROR KE LAYAR AGAR ANDA TAHU
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Log Error Kamera: $e"), duration: const Duration(seconds: 5), backgroundColor: Colors.red)
      );
    }
  }

  Future<void> _captureAndValidateFace() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    setState(() => _isProcessing = true);

    try {
      // 1. Ambil Foto
      final XFile picture = await _cameraController!.takePicture();
      final bytes = await picture.readAsBytes();
      final String base64Str = base64Encode(bytes);

      // 2. Ekstrak Wajah menggunakan Face-API.js (Membuktikan bahwa itu benar-benar wajah)
      final descriptorJS = await getFaceDescriptorJS(base64Str.toJS).toDart;

      if (descriptorJS == null || descriptorJS.isUndefinedOrNull) {
        // Wajah tidak terdeteksi atau miring
        _showSnack("Wajah tidak terdeteksi! Pastikan pencahayaan cukup dan wajah menghadap lurus ke kamera.", Colors.orange);
        
        // --- PERBAIKAN: Restart kamera agar tidak blank hitam saat gagal ---
        if (_cameraController != null) {
          await _cameraController!.dispose();
          _cameraController = null;
        }
        await _initCamera();
        
        if (mounted) {
          setState(() => _isProcessing = false);
        }
        return;
      }

      // 3. Konversi JSArray menjadi List<double> Dart
      final jsArray = descriptorJS as JSArray;
      List<double> faceEmbeddingArray = [];
      for (int i = 0; i < jsArray.length; i++) {
         faceEmbeddingArray.add(((jsArray.getProperty(i.toJS) as JSNumber).toDartDouble));
      }

      // 4. Tampilkan Preview Foto
      setState(() {
        _capturedImageBase64 = base64Str;
        _capturedFaceEmbedding = faceEmbeddingArray;
        _isProcessing = false;
      });
      _showSnack("Wajah berhasil dideteksi!", Colors.green);

    } catch (e) {
      _showSnack("Terjadi kesalahan saat memproses gambar.", Colors.red);
      
      // --- PERBAIKAN: Restart kamera juga jika terjadi error sistem ---
      if (_cameraController != null) {
        await _cameraController!.dispose();
        _cameraController = null;
      }
      await _initCamera();
      
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _saveAndProceed() async {
    if (_capturedImageBase64 == null || _capturedFaceEmbedding == null) return;
    
    setState(() => _isProcessing = true);

    try {
      // Menggunakan SetOptions merge agar tidak menimpa field lain (jika ada) dan membuat field baru jika belum ada
      await FirebaseFirestore.instance.collection('users').doc(widget.userId).set({
        'fotovalidation64': _capturedImageBase64,
        'face_embedding': _capturedFaceEmbedding,
      }, SetOptions(merge: true));

      if (mounted) {
        _showSnack("Data wajah berhasil disimpan!", Colors.green);
        // Langsung arahkan ke dashboard
        Navigator.pushReplacementNamed(context, '/user_dashboard', arguments: widget.userId);
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      _showSnack("Gagal menyimpan ke database. Coba lagi.", Colors.red);
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: color, duration: const Duration(seconds: 3)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text("Registrasi Wajah", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        centerTitle: true,
        elevation: 1,
        automaticallyImplyLeading: false, // Tidak boleh kembali (Back) sebelum foto
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.face_retouching_natural, size: 50, color: Color(0xFF0066B3)),
              const SizedBox(height: 16),
              const Text(
                "Keamanan Absensi",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E2B3C)),
              ),
              const SizedBox(height: 8),
              const Text(
                "Harap upload wajah Anda terlebih dahulu sebelum masuk ke aplikasi. Foto ini akan dijadikan patokan untuk absensi harian Anda.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.5),
              ),
              const SizedBox(height: 32),

              // AREA KAMERA / PREVIEW
              Container(
                width: 280,
                height: 350,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF0066B3), width: 3),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, spreadRadius: 5)],
                ),
                // Di Flutter Web (terutama iOS Safari), CameraPreview bisa menjadi hitam jika berada di dalam Clip.
                clipBehavior: kIsWeb ? Clip.none : Clip.hardEdge,
                child: _buildCameraOrPreview(),
              ),

              const SizedBox(height: 32),

              // AREA TOMBOL AKSI
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraOrPreview() {
    if (_isCameraDenied) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.no_photography, color: Colors.white54, size: 50),
          const SizedBox(height: 16),
          const Text("Mohon Izinkan Akses Kamera\ndi pengaturan browser Anda", textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _initCamera, child: const Text("Coba Ulang Kamera"))
        ],
      );
    }

    if (_isProcessing) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text("Memproses...", style: TextStyle(color: Colors.white)),
          ],
        ),
      );
    }

    // MODE 2: PREVIEW HASIL FOTO
    if (_capturedImageBase64 != null) {
      return Image.memory(
        base64Decode(_capturedImageBase64!),
        fit: BoxFit.cover,
      );
    }

    // MODE 1: LIVE KAMERA
    if (_isCameraInitialized) {
      return Stack(
        alignment: Alignment.center,
        children: [
          // FIX SANGAT RINGAN UNTUK IOS SAFARI WEbGL
          Container(
            width: 280,
            height: 350,
            clipBehavior: Clip.hardEdge, // Berfungsi untuk Android agar tidak overflow
            decoration: BoxDecoration(
              color: Colors.transparent, // Kunci agar canvas bolong
              borderRadius: BorderRadius.circular(20),
            ),
            child: SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: CameraPreview(_cameraController!), // TANPA FittedBox
            ),
          ),
          
          // Bingkai Panduan Wajah
          IgnorePointer(
            child: Container(
              width: 280,
              height: 350,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF0066B3), width: 3),
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
              child: const Text("Posisikan wajah di dalam bingkai", style: TextStyle(color: Colors.white, fontSize: 11)),
            ),
          )
        ],
      );
    }

    return const Center(child: CircularProgressIndicator(color: Colors.white));
  }

  Widget _buildActionButtons() {
    if (_isProcessing || _isCameraDenied || !_isCameraInitialized) {
      return const SizedBox(height: 48); // Placeholder kosong
    }

    if (_capturedImageBase64 != null) {
      // JIKA SUDAH DIFOTO
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              // Tampilkan loading saat kamera di-restart
              setState(() {
                _isProcessing = true; 
                _capturedImageBase64 = null;
                _capturedFaceEmbedding = null;
              });

              // Hapus dan bersihkan controller lama untuk membuang cache foto di Web
              if (_cameraController != null) {
                await _cameraController!.dispose();
                _cameraController = null;
              }

              // Inisialisasi ulang kamera
              await _initCamera();

              // Matikan loading
              if (mounted) {
                setState(() {
                  _isProcessing = false;
                });
              }
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFDC2626)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
            ),
            icon: const Icon(Icons.refresh),
            label: const Text("Ulang Foto"),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _saveAndProceed,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
            ),
            icon: const Icon(Icons.check_circle),
            label: const Text("Konfirmasi", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      );
    }

    // JIKA BELUM DIFOTO
    return SizedBox(
      width: 200,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _captureAndValidateFace,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0066B3),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          elevation: 4,
        ),
        icon: const Icon(Icons.camera_alt),
        label: const Text("Ambil Foto", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}