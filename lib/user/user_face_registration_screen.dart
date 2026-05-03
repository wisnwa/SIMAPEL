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

@JS('fixIOSCameraPreview')
external void fixIOSCameraPreviewJS();

// ── [TAMBAHAN] JS interop untuk sync posisi video & hide video ────────────────
@JS('syncCameraPosition')
external void syncCameraPositionJS(JSNumber x, JSNumber y, JSNumber w, JSNumber h);

@JS('hideCameraPreview')
external void hideCameraPreviewJS();

class UserFaceRegistrationScreen extends StatefulWidget {
  final String userId;
  const UserFaceRegistrationScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<UserFaceRegistrationScreen> createState() => _UserFaceRegistrationScreenState();
}

// [TAMBAHAN] Tambahkan WidgetsBindingObserver untuk deteksi resize/orientasi
class _UserFaceRegistrationScreenState extends State<UserFaceRegistrationScreen>
    with WidgetsBindingObserver {

  // [TAMBAHAN] GlobalKey untuk tracking posisi widget bingkai kamera
  final GlobalKey _cameraKey = GlobalKey();

  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isCameraDenied = false;

  String? _capturedImageBase64;
  List<double>? _capturedFaceEmbedding;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // [TAMBAHAN] Daftarkan observer untuk mendeteksi perubahan ukuran layar
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    // [TAMBAHAN] Hapus observer & sembunyikan video HTML saat screen di-dispose
    WidgetsBinding.instance.removeObserver(this);
    if (kIsWeb) hideCameraPreviewJS();
    _cameraController?.dispose();
    super.dispose();
  }

  // [TAMBAHAN] Dipanggil otomatis saat ukuran layar / orientasi berubah
  @override
  void didChangeMetrics() {
    _syncVideoPosition();
  }

  // ============================================================
  // [TAMBAHAN] SYNC POSISI VIDEO HTML KE BINGKAI FLUTTER
  // Logika identik dengan face_geo_screen.dart:
  //   - Ambil koordinat absolut widget via RenderBox.localToGlobal
  //   - Kirim ke JS agar <video> di HTML menempel tepat di atasnya
  // ============================================================
  void _syncVideoPosition() {
    // Hanya sync jika kamera sedang aktif dan platform Web
    if (!_isCameraInitialized || !kIsWeb) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final renderObject = _cameraKey.currentContext?.findRenderObject();
      if (renderObject is RenderBox && renderObject.hasSize) {
        final position = renderObject.localToGlobal(Offset.zero);
        final size     = renderObject.size;
        syncCameraPositionJS(
          position.dx.toJS,
          position.dy.toJS,
          size.width.toJS,
          size.height.toJS,
        );
      }
    });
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
          frontCamera, ResolutionPreset.medium, enableAudio: false);
      await _cameraController!.initialize();

      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _isCameraDenied = false;
      });

      if (kIsWeb) {
        Future.delayed(const Duration(milliseconds: 500), () {
          fixIOSCameraPreviewJS();
          // [TAMBAHAN] Sync posisi pertama kali setelah kamera siap
          _syncVideoPosition();
        });
      }

    } catch (e) {
      setState(() => _isCameraDenied = true);
      debugPrint("Error Inisialisasi Kamera: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("Log Error Kamera: $e"),
            duration: const Duration(seconds: 5),
            backgroundColor: Colors.red)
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

      // 2. Ekstrak Wajah menggunakan Face-API.js
      final descriptorJS = await getFaceDescriptorJS(base64Str.toJS).toDart;

      if (descriptorJS == null || descriptorJS.isUndefinedOrNull) {
        _showSnack("Wajah tidak terdeteksi! Pastikan pencahayaan cukup dan wajah menghadap lurus ke kamera.", Colors.orange);

        // Restart kamera agar tidak blank hitam saat gagal
        if (_cameraController != null) {
          await _cameraController!.dispose();
          _cameraController = null;
        }
        setState(() {
          _isCameraInitialized = false;
          _isProcessing = false;
        });
        await _initCamera();
        return;
      }

      // 3. Konversi JSArray menjadi List<double> Dart
      final jsArray = descriptorJS as JSArray;
      List<double> faceEmbeddingArray = [];
      for (int i = 0; i < jsArray.length; i++) {
        faceEmbeddingArray.add(((jsArray.getProperty(i.toJS) as JSNumber).toDartDouble));
      }

      // 4. Tampilkan Preview Foto
      // [TAMBAHAN] Sembunyikan video HTML saat beralih ke mode preview foto
      if (kIsWeb) hideCameraPreviewJS();

      setState(() {
        _capturedImageBase64 = base64Str;
        _capturedFaceEmbedding = faceEmbeddingArray;
        _isProcessing = false;
      });
      _showSnack("Wajah berhasil dideteksi!", Colors.green);

    } catch (e) {
      _showSnack("Terjadi kesalahan saat memproses gambar.", Colors.red);

      // Restart kamera jika terjadi error sistem
      if (_cameraController != null) {
        await _cameraController!.dispose();
        _cameraController = null;
      }
      setState(() {
        _isCameraInitialized = false;
        _isProcessing = false;
      });
      await _initCamera();
    }
  }

  Future<void> _saveAndProceed() async {
    if (_capturedImageBase64 == null || _capturedFaceEmbedding == null) return;

    setState(() => _isProcessing = true);

    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.userId).set({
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
      _showSnack("Gagal menyimpan ke database. Coba lagi.", Colors.red);
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3)));
  }

  // ============================================================
  // BUILD UI
  // ============================================================
  @override
  Widget build(BuildContext context) {
    // [TAMBAHAN] Sync posisi video setiap kali frame dirender ulang
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncVideoPosition());

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      // [TAMBAHAN] NotificationListener untuk sync saat scroll
      body: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          _syncVideoPosition();
          return false;
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              title: const Text("Registrasi Wajah",
                  style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 18)),
              backgroundColor: Colors.white,
              centerTitle: true,
              elevation: 1,
              automaticallyImplyLeading: false,
              pinned: true,
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.face_retouching_natural,
                          size: 50, color: Color(0xFF0066B3)),
                      const SizedBox(height: 16),
                      const Text(
                        "Keamanan Absensi",
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E2B3C)),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Harap upload wajah Anda terlebih dahulu sebelum masuk ke aplikasi. Foto ini akan dijadikan patokan untuk absensi harian Anda.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14, color: Colors.grey, height: 1.5),
                      ),
                      const SizedBox(height: 32),

                      // ── AREA KAMERA / PREVIEW ──────────────────────────────
                      Container(
                        width: 280,
                        height: 350,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: const Color(0xFF0066B3), width: 3),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                spreadRadius: 5)
                          ],
                        ),
                        clipBehavior: kIsWeb ? Clip.none : Clip.hardEdge,
                        child: _buildCameraOrPreview(),
                      ),

                      const SizedBox(height: 32),

                      // ── AREA TOMBOL AKSI ────────────────────────────────────
                      _buildActionButtons(),
                    ],
                  ),
                ),
              ),
            ),
          ],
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
          const Text(
              "Mohon Izinkan Akses Kamera\ndi pengaturan browser Anda",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          ElevatedButton(
              onPressed: _initCamera, child: const Text("Coba Ulang Kamera"))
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
      return ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Image.memory(
          base64Decode(_capturedImageBase64!),
          fit: BoxFit.cover,
          width: 280,
          height: 350,
        ),
      );
    }

    // MODE 1: LIVE KAMERA
    if (_isCameraInitialized) {
      return Stack(
        alignment: Alignment.center,
        children: [
          // ── [MODIFIKASI] Tambahkan _cameraKey dan transparan agar sync ──
          // Logika identik dengan face_geo_screen.dart:
          //   - Container transparan jadi "lubang" agar video HTML terlihat
          //   - GlobalKey dipakai _syncVideoPosition() untuk ambil koordinat
          Container(
            key: _cameraKey, // ← [TAMBAHAN] GlobalKey untuk tracking posisi
            width: 280,
            height: 350,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: Colors.transparent, // ← transparan = "lubang" untuk video HTML
              borderRadius: BorderRadius.circular(17),
            ),
            child: SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: CameraPreview(_cameraController!),
            ),
          ),

          // Bingkai panduan wajah (di atas video)
          IgnorePointer(
            child: Container(
              width: 280,
              height: 350,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                    color: const Color(0xFF0066B3), width: 3),
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20)),
              child: const Text(
                  "Posisikan wajah di dalam bingkai",
                  style: TextStyle(color: Colors.white, fontSize: 11)),
            ),
          )
        ],
      );
    }

    return const Center(
        child: CircularProgressIndicator(color: Colors.white));
  }

  Widget _buildActionButtons() {
    if (_isProcessing || _isCameraDenied || !_isCameraInitialized) {
      // Jika kamera belum siap tapi bukan denied dan bukan processing
      // tampilkan placeholder agar layout tidak loncat
      if (!_isCameraDenied && !_isProcessing) {
        return const SizedBox(
          height: 48,
          child: Center(
            child: CircularProgressIndicator(
                color: Color(0xFF0066B3), strokeWidth: 2),
          ),
        );
      }
      return const SizedBox(height: 48);
    }

    if (_capturedImageBase64 != null) {
      // JIKA SUDAH DIFOTO
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              setState(() {
                _isProcessing = true;
                _capturedImageBase64 = null;
                _capturedFaceEmbedding = null;
                _isCameraInitialized = false;
              });

              if (_cameraController != null) {
                await _cameraController!.dispose();
                _cameraController = null;
              }

              await _initCamera();

              if (mounted) {
                setState(() => _isProcessing = false);
              }
            },
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14),
                foregroundColor: const Color(0xFFDC2626),
                side: const BorderSide(color: Color(0xFFDC2626)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            icon: const Icon(Icons.refresh),
            label: const Text("Ulang Foto"),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _saveAndProceed,
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 14),
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            icon: const Icon(Icons.check_circle),
            label: const Text("Konfirmasi",
                style: TextStyle(fontWeight: FontWeight.bold)),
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
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25)),
          elevation: 4,
        ),
        icon: const Icon(Icons.camera_alt),
        label: const Text("Ambil Foto",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}