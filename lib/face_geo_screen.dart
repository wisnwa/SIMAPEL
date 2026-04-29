import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';

// --- IMPORT UNTUK LEAFLET (OPENSTREETMAP) ---
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

// --- IMPORT SERVICE FACE RECOGNITION (platform aware) ---
import 'face_recognition_service.dart';
import 'js_face_api.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class LokasiAbsen {
  final String id;
  String nama;
  double lat;
  double lng;
  int radius;
  bool aktif;

  LokasiAbsen(
      {required this.id,
      required this.nama,
      required this.lat,
      required this.lng,
      required this.radius,
      this.aktif = true});

  Map<String, dynamic> toMap() => {
        'id': id,
        'nama': nama,
        'lat': lat,
        'lng': lng,
        'radius': radius,
        'aktif': aktif
      };

  factory LokasiAbsen.fromMap(Map<String, dynamic> map) => LokasiAbsen(
        id: map['id'],
        nama: map['nama'],
        lat: (map['lat'] as num).toDouble(),
        lng: (map['lng'] as num).toDouble(),
        radius: (map['radius'] as num).toInt(),
        aktif: map['aktif'] ?? true,
      );
}

class FaceGeoScreen extends StatefulWidget {
  const FaceGeoScreen({Key? key}) : super(key: key);

  @override
  State<FaceGeoScreen> createState() => _FaceGeoScreenState();
}

class _FaceGeoScreenState extends State<FaceGeoScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // --- STATE FACE ID ---
  double _sensitivity = 0.6;
  bool _faceIdEnabled = true;
  bool _livenessCheck = true;
  bool _multiAngle = false;

  String? _adminFotoBase64;
  List<double>?
      _adminFaceEmbedding; // ubah tipe menjadi List<double> agar konsisten

  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isPreviewActive = false;
  String _matchStatus = 'menunggu';
  Timer? _faceScanTimer;

  // --- STATE GEOFENCING ---
  final _namaLokasiController = TextEditingController();
  final _latController = TextEditingController(text: '-7.198165');
  final _lngController = TextEditingController(text: '112.733109');
  final _radiusController = TextEditingController(text: '100');

  List<LokasiAbsen> _daftarLokasi = [];
  double _pickedLat = -7.198165;
  double _pickedLng = 112.733109;

  final MapController _mapController = MapController();

  bool _isLoading = true;
  bool _isSaving = false;

  static const Color primaryBlue = Color(0xFF0066B3);
  static const Color lightBlue = Color(0xFFE8F4FD);
  static const Color bgGrey = Color(0xFFF5F6FA);
  static const Color borderColor = Color(0xFFDDE3EE);
  static const Color textDark = Color(0xFF1E2B3C);
  static const Color textGrey = Color(0xFF6B7A8D);
  static const Color green = Color(0xFF16A34A);
  static const Color orange = Color(0xFFD97706);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (!kIsWeb) {
      FaceRecognitionService.initMobile();
    }
    _loadDataFromFirebase();
  }

  @override
  void dispose() {
    _faceScanTimer?.cancel();
    _cameraController?.dispose();
    _tabController.dispose();
    _namaLokasiController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _radiusController.dispose();
    _mapController.dispose();
    FaceRecognitionService.dispose();
    super.dispose();
  }

  bool get _isMobile => MediaQuery.of(context).size.width < 600;

  Future<void> _loadDataFromFirebase() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('face_geo_config')
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data['faceId'] != null) {
          _faceIdEnabled = data['faceId']['isEnabled'] ?? true;
          _livenessCheck = data['faceId']['livenessDetection'] ?? true;
          _multiAngle = data['faceId']['multiAngle'] ?? false;
          _sensitivity =
              (data['faceId']['sensitivity'] as num?)?.toDouble() ?? 0.6;
        }
        if (data['daftarLokasi'] != null) {
          _daftarLokasi = (data['daftarLokasi'] as List)
              .map((e) => LokasiAbsen.fromMap(e))
              .toList();
        }
      }

      final adminDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc('admin_002')
          .get();
      if (adminDoc.exists) {
        _adminFotoBase64 = adminDoc.data()?['fotovalidation64'];
        final embedding = adminDoc.data()?['face_embedding'];
        if (embedding != null && embedding is List) {
          _adminFaceEmbedding = embedding.cast<double>();
        }
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint("Error loading data: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveFaceIdConfig() async {
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('face_geo_config')
          .set({
        'faceId': {
          'isEnabled': _faceIdEnabled,
          'livenessDetection': _livenessCheck,
          'multiAngle': _multiAngle,
          'sensitivity': _sensitivity
        }
      }, SetOptions(merge: true));
      _showSnack("Pengaturan Face ID Berhasil Disimpan!", isSuccess: true);
    } catch (e) {
      _showSnack("Gagal menyimpan: $e");
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _saveLokasiToFirebase() async {
    setState(() => _isSaving = true);
    try {
      final listMap = _daftarLokasi.map((l) => l.toMap()).toList();
      await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('face_geo_config')
          .set({'daftarLokasi': listMap}, SetOptions(merge: true));
      _showSnack("Daftar Lokasi Geofencing Diperbarui!", isSuccess: true);
    } catch (e) {
      _showSnack("Gagal menyimpan lokasi: $e");
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _uploadFotoWajah() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image != null) {
      setState(() => _isLoading = true);
      try {
        final Uint8List bytes = await image.readAsBytes();
        final String base64Str = base64Encode(bytes);
        final embedding =
            await FaceRecognitionService.getFaceEmbedding(base64Str);
        if (embedding == null) {
          setState(() => _isLoading = false);
          _showSnack(
              "Wajah tidak terdeteksi! (Pastikan AI selesai memuat atau foto jelas).");
          return;
        }
        await FirebaseFirestore.instance
            .collection('users')
            .doc('admin_002')
            .update(
                {'fotovalidation64': base64Str, 'face_embedding': embedding});
        setState(() {
          _adminFotoBase64 = base64Str;
          _adminFaceEmbedding = embedding;
          _isLoading = false;
        });
        _showSnack("Foto Wajah Berhasil Disimpan & Di-Training!",
            isSuccess: true);
      } catch (e) {
        setState(() => _isLoading = false);
        _showSnack("Gagal mengunggah foto: $e");
      }
    }
  }

  Future<void> _togglePreview() async {
    if (_isPreviewActive) {
      _faceScanTimer?.cancel();
      await _cameraController?.dispose();
      setState(() {
        _isPreviewActive = false;
        _isCameraInitialized = false;
        _matchStatus = 'menunggu';
      });
    } else {
      setState(() => _isLoading = true);
      await _initCamera();
      setState(() {
        _isPreviewActive = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final frontCamera = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first);
      _cameraController = CameraController(frontCamera, ResolutionPreset.low,
          enableAudio: false);
      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() => _isCameraInitialized = true);
      if (kIsWeb) {
        fixIOSCameraPreviewJS(); // fungsi dari service
      }
      setState(() => _isCameraInitialized = true);

      _faceScanTimer =
          Timer.periodic(const Duration(milliseconds: 1500), (timer) {
        if (_faceIdEnabled &&
            mounted &&
            _adminFaceEmbedding != null &&
            _isPreviewActive) {
          _verifyFaceMatchLive();
        }
      });
    } catch (e) {
      debugPrint("Camera Error: $e");
      setState(() => _isPreviewActive = false);
    }
  }

  Future<void> _verifyFaceMatchLive() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized)
      return;
    if (_isSaving) return;

    try {
      final XFile picture = await _cameraController!.takePicture();
      final Uint8List bytes = await picture.readAsBytes();
      final String currentFrameBase64 = base64Encode(bytes);

      setState(() => _matchStatus = 'menunggu');

      // Dapatkan embedding dari frame live (platform aware)
      final liveEmbedding =
          await FaceRecognitionService.getFaceEmbedding(currentFrameBase64);
      if (liveEmbedding == null) {
        if (mounted) setState(() => _matchStatus = 'merah');
        return;
      }

      // Bandingkan embedding (platform aware)
      final distance = await FaceRecognitionService.compareFaceDescriptors(
        _adminFaceEmbedding!,
        liveEmbedding,
      );

      final maxAllowedDistance = 1.1 - _sensitivity;

      if (mounted) {
        setState(() {
          _matchStatus = distance <= maxAllowedDistance ? 'hijau' : 'merah';
        });
      }
    } catch (e) {
      // Abaikan error frame
    }
  }

  // ===========================================================================
  // 2. UI BUILDING (tidak berubah dari kode asli)
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading)
      return const Scaffold(
          backgroundColor: bgGrey,
          body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      backgroundColor: bgGrey,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(),
          _buildTabBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFaceIdTab(),
                _buildGeoTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageHeader() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding:
          EdgeInsets.fromLTRB(_isMobile ? 16 : 28, 16, _isMobile ? 16 : 28, 14),
      child: Row(
        children: [
          Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: lightBlue, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.face_retouching_natural,
                  color: primaryBlue, size: 24)),
          const SizedBox(width: 14),
          const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Face ID & Geofencing',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: textDark)),
                SizedBox(height: 2),
                Text('Pengaturan > Face ID & Geo',
                    style: TextStyle(fontSize: 12, color: textGrey)),
              ])),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            labelColor: primaryBlue,
            unselectedLabelColor: textGrey,
            indicatorColor: primaryBlue,
            indicatorWeight: 3,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            tabs: const [
              Tab(text: 'Face ID Sensitivity'),
              Tab(text: 'Geofencing & Map')
            ],
          ),
          const Divider(height: 1, thickness: 1, color: borderColor),
        ],
      ),
    );
  }

  // --- TAB 1: FACE ID ---
  Widget _buildFaceIdTab() {
    final padding = _isMobile ? 16.0 : 24.0;
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: _isMobile
          ? Column(
              children: [
                _buildCard(
                    title: 'Pengaturan Sensitivitas Face ID',
                    icon: Icons.tune,
                    child: _buildSensitivityForm()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Preview & Upload Wajah',
                    icon: Icons.camera_front,
                    child: _buildSensitivityPreview()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Opsi Tambahan',
                    icon: Icons.settings,
                    child: _buildFaceOptions()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Panduan Sensitivitas',
                    icon: Icons.info_outline,
                    child: _buildFaceGuidance()),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      _buildCard(
                          title: 'Pengaturan Sensitivitas Face ID',
                          icon: Icons.tune,
                          child: _buildSensitivityForm()),
                      const SizedBox(height: 20),
                      _buildCard(
                          title: 'Opsi Tambahan',
                          icon: Icons.settings,
                          child: _buildFaceOptions()),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      _buildCard(
                          title: 'Preview & Upload Wajah Asli',
                          icon: Icons.camera_front,
                          child: _buildSensitivityPreview()),
                      const SizedBox(height: 20),
                      _buildCard(
                          title: 'Panduan Sensitivitas',
                          icon: Icons.info_outline,
                          child: _buildFaceGuidance()),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSensitivityForm() {
    Color levelColor;
    if (_sensitivity <= 0.3) {
      levelColor = green;
    } else if (_sensitivity <= 0.6) {
      levelColor = primaryBlue;
    } else if (_sensitivity <= 0.8) {
      levelColor = orange;
    } else {
      levelColor = const Color(0xFFDC2626);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Aktifkan Face ID Sistem',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textDark)),
            Switch(
                value: _faceIdEnabled,
                activeColor: primaryBlue,
                onChanged: (val) => setState(() => _faceIdEnabled = val)),
          ],
        ),
        const Divider(color: borderColor),
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: levelColor.withOpacity(0.1),
                border: Border.all(color: levelColor, width: 3)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_sensitivity.toStringAsFixed(1),
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: levelColor)),
                Text('threshold',
                    style: TextStyle(fontSize: 10, color: levelColor)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
              activeTrackColor: levelColor,
              inactiveTrackColor: levelColor.withOpacity(0.2),
              thumbColor: levelColor),
          child: Slider(
            value: _sensitivity,
            min: 0.1,
            max: 1.0,
            divisions: 9,
            label: _sensitivity.toStringAsFixed(1),
            onChanged: _faceIdEnabled
                ? (val) => setState(() => _sensitivity = val)
                : null,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0.1\n(Longgar)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: textGrey)),
              Text('0.5\n(Standar)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: textGrey)),
              Text('1.0\n(Sangat Ketat)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: textGrey)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text('Preset Cepat',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
                child: _presetContent(
                    'Longgar', 0.3, green, (_sensitivity - 0.3).abs() < 0.05)),
            const SizedBox(width: 8),
            Expanded(
                child: _presetContent('Standar', 0.5, primaryBlue,
                    (_sensitivity - 0.5).abs() < 0.05)),
            const SizedBox(width: 8),
            Expanded(
                child: _presetContent(
                    'Ketat', 0.8, orange, (_sensitivity - 0.8).abs() < 0.05)),
            const SizedBox(width: 8),
            Expanded(
                child: _presetContent('Max', 1.0, const Color(0xFFDC2626),
                    (_sensitivity - 1.0).abs() < 0.05)),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _saveFaceIdConfig,
            style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save, size: 18),
            label: Text(
                _isSaving ? 'Menyimpan...' : 'Simpan Pengaturan Face ID',
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _presetContent(
      String label, double value, Color color, bool isActive) {
    return GestureDetector(
      onTap: _faceIdEnabled ? () => setState(() => _sensitivity = value) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            color: isActive ? color : color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border:
                Border.all(color: isActive ? color : color.withOpacity(0.3))),
        child: Column(
          children: [
            Text(value.toStringAsFixed(1),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isActive ? Colors.white : color)),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 9, color: isActive ? Colors.white70 : color)),
          ],
        ),
      ),
    );
  }

  Widget _buildFaceOptions() {
    return Column(
      children: [
        _buildToggleRow(
            icon: Icons.visibility,
            title: 'Liveness Detection',
            subtitle: 'Mendeteksi foto statis / layar HP (Cegah Fake Face)',
            value: _livenessCheck,
            onChanged: (val) => setState(() => _livenessCheck = val)),
        const Divider(color: borderColor),
        _buildToggleRow(
            icon: Icons.rotate_90_degrees_ccw,
            title: 'Multi-Angle Detection',
            subtitle: 'Pencocokan 3D wajah miring (Butuh prosesor kuat)',
            value: _multiAngle,
            onChanged: (val) => setState(() => _multiAngle = val)),
      ],
    );
  }

  Widget _buildToggleRow(
      {required IconData icon,
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool> onChanged}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: lightBlue, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: primaryBlue, size: 18)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textDark)),
                Text(subtitle,
                    style: const TextStyle(fontSize: 11, color: textGrey)),
              ])),
          Switch(value: value, activeColor: primaryBlue, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildSensitivityPreview() {
    Color borderColorStatus = const Color(0xFF9CA3AF);
    if (_matchStatus == 'hijau') borderColorStatus = green;
    if (_matchStatus == 'merah') borderColorStatus = Colors.red;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _uploadFotoWajah,
            style: OutlinedButton.styleFrom(
                foregroundColor: primaryBlue,
                side: const BorderSide(color: primaryBlue)),
            icon: const Icon(Icons.upload_file, size: 18),
            label: Text(
                _adminFaceEmbedding == null
                    ? 'Upload Foto Pembanding Dulu'
                    : 'Ganti Foto Wajah Utama',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: const Color(0xFF1E2B3C),
              borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              if (_adminFotoBase64 != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Foto Utama (Database):",
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(width: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        base64Decode(_adminFotoBase64!),
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    height: 280,
                    decoration: BoxDecoration(
                        color: kIsWeb ? Colors.transparent : Colors.black),
                    child: _isCameraInitialized && _isPreviewActive
                        ? (kIsWeb
                            ? SizedBox(
                                width: double.infinity,
                                height: 280,
                                child: CameraPreview(_cameraController!))
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CameraPreview(_cameraController!)))
                        : Center(
                            child: Icon(Icons.videocam_off,
                                size: 60, color: Colors.grey.withOpacity(0.2))),
                  ),
                  if (_isCameraInitialized &&
                      _adminFaceEmbedding != null &&
                      _isPreviewActive)
                    Container(
                        width: 140,
                        height: 180,
                        decoration: BoxDecoration(
                            border:
                                Border.all(color: borderColorStatus, width: 3),
                            borderRadius: BorderRadius.circular(8))),
                  if (_adminFaceEmbedding == null)
                    Container(
                        color: Colors.black54,
                        padding: const EdgeInsets.all(8),
                        child: const Text("Silakan Upload Foto Utama Dulu",
                            style: TextStyle(color: Colors.white))),
                  if (_isPreviewActive)
                    Positioned(
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(
                            'Live Threshold: ${_sensitivity.toStringAsFixed(1)} | Status: ${_matchStatus.toUpperCase()}',
                            style: TextStyle(
                                color: borderColorStatus,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      _adminFaceEmbedding == null ? null : _togglePreview,
                  style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _isPreviewActive ? const Color(0xFFDC2626) : green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8))),
                  icon: Icon(
                      _isPreviewActive ? Icons.videocam_off : Icons.videocam,
                      size: 18),
                  label: Text(
                      _isPreviewActive
                          ? 'Matikan Kamera Preview'
                          : 'Aktifkan Kamera Preview',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFaceGuidance() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text("0.1 - 0.3 : Sangat rentan. Orang yang mirip bisa lolos.",
            style: TextStyle(fontSize: 12, color: textGrey)),
        SizedBox(height: 4),
        Text(
            "0.4 - 0.6 : Standar industri. Seimbang antara keamanan dan kenyamanan.",
            style: TextStyle(fontSize: 12, color: textGrey)),
        SizedBox(height: 4),
        Text(
            "0.7 - 1.0 : Sangat ketat. Kacamata atau rambut berbeda sedikit bisa gagal.",
            style: TextStyle(fontSize: 12, color: textGrey)),
      ],
    );
  }

  // --- TAB 2: GEOFENCING ---
  Widget _buildGeoTab() {
    final padding = _isMobile ? 16.0 : 24.0;
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        children: [
          _isMobile
              ? Column(
                  children: [
                    _buildCard(
                        title: 'Input Koordinat Manual',
                        icon: Icons.edit_location_alt,
                        child: _buildGeoForm()),
                    const SizedBox(height: 16),
                    _buildCard(
                        title: 'Pilih via Peta',
                        icon: Icons.map,
                        child: _buildMapPicker()),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        flex: 2,
                        child: _buildCard(
                            title: 'Input Koordinat Manual',
                            icon: Icons.edit_location_alt,
                            child: _buildGeoForm())),
                    const SizedBox(width: 20),
                    Expanded(
                        flex: 3,
                        child: _buildCard(
                            title: 'Pilih via Peta',
                            icon: Icons.map,
                            child: _buildMapPicker())),
                  ],
                ),
          SizedBox(height: _isMobile ? 16 : 24),
          _buildCard(
              title: 'Daftar Titik Lokasi Absen (Cabang & Pusat)',
              icon: Icons.place,
              child: _buildDaftarLokasi()),
        ],
      ),
    );
  }

  Widget _buildGeoForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Nama Lokasi Baru',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
        const SizedBox(height: 6),
        TextFormField(
            controller: _namaLokasiController,
            style: const TextStyle(fontSize: 13, color: textDark),
            decoration: _inputDeco('Misal: Kantor Cabang').copyWith(
                prefixIcon:
                    const Icon(Icons.business, size: 18, color: textGrey))),
        const SizedBox(height: 14),
        const Text('Latitude',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
        const SizedBox(height: 6),
        TextFormField(
            controller: _latController,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true, signed: true),
            style: const TextStyle(
                fontSize: 13, color: textDark, fontFamily: 'monospace'),
            decoration: _inputDeco('-7.198165').copyWith(
                prefixIcon: const Icon(Icons.south, size: 18, color: textGrey)),
            onChanged: (val) {
              final p = double.tryParse(val);
              if (p != null)
                setState(() {
                  _pickedLat = p;
                  _moveMapCamera();
                });
            }),
        const SizedBox(height: 14),
        const Text('Longitude',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
        const SizedBox(height: 6),
        TextFormField(
            controller: _lngController,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true, signed: true),
            style: const TextStyle(
                fontSize: 13, color: textDark, fontFamily: 'monospace'),
            decoration: _inputDeco('112.733109').copyWith(
                prefixIcon: const Icon(Icons.east, size: 18, color: textGrey)),
            onChanged: (val) {
              final p = double.tryParse(val);
              if (p != null)
                setState(() {
                  _pickedLng = p;
                  _moveMapCamera();
                });
            }),
        const SizedBox(height: 14),
        const Text('Radius Toleransi (meter)',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
        const SizedBox(height: 6),
        TextFormField(
            controller: _radiusController,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 13, color: textDark),
            decoration: _inputDeco('100').copyWith(
                prefixIcon: const Icon(Icons.radar, size: 18, color: textGrey)),
            onChanged: (val) => setState(() {})),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton.icon(
            onPressed: () {
              if (_namaLokasiController.text.isEmpty) {
                _showSnack("Nama lokasi harus diisi!");
                return;
              }
              setState(() {
                _daftarLokasi.add(LokasiAbsen(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    nama: _namaLokasiController.text,
                    lat: double.parse(_latController.text),
                    lng: double.parse(_lngController.text),
                    radius: int.parse(_radiusController.text),
                    aktif: true));
              });
              _saveLokasiToFirebase();
              _namaLokasiController.clear();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambahkan ke Daftar',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  void _moveMapCamera() {
    _mapController.move(
        LatLng(_pickedLat, _pickedLng), _mapController.camera.zoom);
  }

  Widget _buildMapPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBFDBFE))),
          child: const Row(children: [
            Icon(Icons.touch_app, color: primaryBlue, size: 16),
            SizedBox(width: 8),
            Expanded(
                child: Text(
                    'Tap area di peta untuk otomatis mengisi koordinat, Pin dan Radius akan mengikuti posisi jari Anda.',
                    style: TextStyle(fontSize: 11, color: primaryBlue)))
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          height: 400,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 1.5)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(_pickedLat, _pickedLng),
                initialZoom: 15.0,
                onTap: (tapPosition, point) {
                  setState(() {
                    _pickedLat = point.latitude;
                    _pickedLng = point.longitude;
                    _latController.text = _pickedLat.toStringAsFixed(6);
                    _lngController.text = _pickedLng.toStringAsFixed(6);
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.simapel',
                ),
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: LatLng(_pickedLat, _pickedLng),
                      radius: (double.tryParse(_radiusController.text) ?? 100)
                          .toDouble(),
                      useRadiusInMeter: true,
                      color: primaryBlue.withOpacity(0.2),
                      borderColor: primaryBlue,
                      borderStrokeWidth: 2,
                    )
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(_pickedLat, _pickedLng),
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: const Icon(Icons.location_on,
                          color: Colors.red, size: 40),
                    )
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDaftarLokasi() {
    if (_daftarLokasi.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Belum ada titik lokasi absen',
              style: TextStyle(color: textGrey)),
        ),
      );
    }

    // Tampilan untuk Mobile (Card List)
    if (_isMobile) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _daftarLokasi.length,
          itemBuilder: (context, index) {
            final lokasi = _daftarLokasi[index];
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: index == _daftarLokasi.length - 1
                    ? null
                    : const Border(bottom: BorderSide(color: borderColor)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${index + 1}. ${lokasi.nama}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: textDark,
                          ),
                        ),
                      ),
                      Switch(
                        value: lokasi.aktif,
                        activeColor: green,
                        onChanged: (val) {
                          setState(() => lokasi.aktif = val);
                          _saveLokasiToFirebase();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: textGrey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${lokasi.lat}, ${lokasi.lng}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.radar, size: 14, color: primaryBlue),
                      const SizedBox(width: 4),
                      Text(
                        'Radius: ${lokasi.radius} meter',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => _showEditLokasiDialog(lokasi),
                        icon: const Icon(Icons.edit,
                            size: 18, color: Colors.blue),
                        label: const Text('Edit',
                            style: TextStyle(color: Colors.blue)),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _daftarLokasi.remove(lokasi));
                          _saveLokasiToFirebase();
                        },
                        icon: const Icon(Icons.delete,
                            size: 18, color: Colors.red),
                        label: const Text('Hapus',
                            style: TextStyle(color: Colors.red)),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    // Tampilan untuk Desktop (DataTable dengan horizontal scroll)
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(primaryBlue),
                columnSpacing: 24,
                columns: const [
                  DataColumn(
                      label: Text('No',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold))),
                  DataColumn(
                      label: Text('Nama Lokasi',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold))),
                  DataColumn(
                      label: Text('Koordinat (Lat, Lng)',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold))),
                  DataColumn(
                      label: Text('Radius',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold))),
                  DataColumn(
                      label: Text('Status Geofence',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold))),
                  DataColumn(
                      label: Text('Aksi',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold))),
                ],
                rows: _daftarLokasi.asMap().entries.map((e) {
                  int index = e.key;
                  LokasiAbsen lokasi = e.value;
                  return DataRow(cells: [
                    DataCell(Text('${index + 1}')),
                    DataCell(Text(lokasi.nama,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, color: textDark))),
                    DataCell(Text('${lokasi.lat}, ${lokasi.lng}',
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 13))),
                    DataCell(Text('${lokasi.radius} meter',
                        style: const TextStyle(
                            color: primaryBlue, fontWeight: FontWeight.bold))),
                    DataCell(Switch(
                        value: lokasi.aktif,
                        activeColor: green,
                        onChanged: (val) {
                          setState(() => lokasi.aktif = val);
                          _saveLokasiToFirebase();
                        })),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                              icon: const Icon(Icons.edit,
                                  color: Colors.blue, size: 20),
                              tooltip: 'Edit Lokasi',
                              onPressed: () => _showEditLokasiDialog(lokasi),
                              visualDensity: VisualDensity.compact),
                          IconButton(
                              icon: const Icon(Icons.delete,
                                  color: Colors.red, size: 20),
                              tooltip: 'Hapus Lokasi',
                              onPressed: () {
                                setState(() => _daftarLokasi.remove(lokasi));
                                _saveLokasiToFirebase();
                              },
                              visualDensity: VisualDensity.compact),
                        ],
                      ),
                    ),
                  ]);
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showEditLokasiDialog(LokasiAbsen lokasi) {
    final namaCtrl = TextEditingController(text: lokasi.nama);
    final latCtrl = TextEditingController(text: lokasi.lat.toString());
    final lngCtrl = TextEditingController(text: lokasi.lng.toString());
    final radiusCtrl = TextEditingController(text: lokasi.radius.toString());
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Edit Lokasi Geofencing',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                        controller: namaCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Nama Lokasi',
                            border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(
                        controller: latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                        decoration: const InputDecoration(
                            labelText: 'Latitude',
                            border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(
                        controller: lngCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                        decoration: const InputDecoration(
                            labelText: 'Longitude',
                            border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(
                        controller: radiusCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Radius (meter)',
                            border: OutlineInputBorder())),
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child:
                        const Text('Batal', style: TextStyle(color: textGrey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: primaryBlue),
                  onPressed: () {
                    setState(() {
                      lokasi.nama = namaCtrl.text;
                      lokasi.lat = double.tryParse(latCtrl.text) ?? lokasi.lat;
                      lokasi.lng = double.tryParse(lngCtrl.text) ?? lokasi.lng;
                      lokasi.radius =
                          int.tryParse(radiusCtrl.text) ?? lokasi.radius;
                    });
                    _saveLokasiToFirebase();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Simpan Perubahan',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ));
  }

  Widget _buildCard(
      {required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: primaryBlue, size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)))
        ]),
        const SizedBox(height: 4),
        const Divider(color: borderColor),
        const SizedBox(height: 12),
        child,
      ]),
    );
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textGrey, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFFAFBFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
    );
  }

  void _showSnack(String msg, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: isSuccess ? green : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3)));
  }
}
