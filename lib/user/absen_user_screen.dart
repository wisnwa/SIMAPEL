import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

// ── JS Interop untuk face-api.js ─────────────────────────────────────────────
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('getFaceDescriptor')
external JSPromise getFaceDescriptorJS(JSString base64Image);

@JS('compareFaces')
external JSNumber compareFacesJS(JSArray desc1, JSArray desc2);

@JS('fixIOSCameraPreview')
external void fixIOSCameraPreviewJS();

// ============================================================
// MODEL
// ============================================================
class LokasiAbsen {
  final String id;
  final String nama;
  final double lat;
  final double lng;
  final int    radius;
  final bool   aktif;

  LokasiAbsen({
    required this.id,
    required this.nama,
    required this.lat,
    required this.lng,
    required this.radius,
    this.aktif = true,
  });

  factory LokasiAbsen.fromMap(Map<String, dynamic> m) => LokasiAbsen(
        id    : m['id']      ?? '',
        nama  : m['nama']    ?? '',
        lat   : (m['lat']    as num).toDouble(),
        lng   : (m['lng']    as num).toDouble(),
        radius: (m['radius'] as num).toInt(),
        aktif : m['aktif']   ?? true,
      );
}

// ============================================================
// SCREEN
// ============================================================
class AbsenUserScreen extends StatefulWidget {
  final String userId;
  const AbsenUserScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<AbsenUserScreen> createState() => _AbsenUserScreenState();
}

class _AbsenUserScreenState extends State<AbsenUserScreen>
    with SingleTickerProviderStateMixin {

  // ── Warna (konsisten dengan presensi_screen, face_geo_screen, permission_screen)
  static const Color primaryBlue   = Color(0xFF0066B3);
  static const Color lightBlue     = Color(0xFFE8F4FD);
  static const Color bgGrey        = Color(0xFFF5F6FA);
  static const Color borderColor   = Color(0xFFDDE3EE);
  static const Color textDark      = Color(0xFF1E2B3C);
  static const Color textGrey      = Color(0xFF6B7A8D);
  static const Color successGreen  = Color(0xFF16A34A);
  static const Color warningOrange = Color(0xFFD97706);
  static const Color dangerRed     = Color(0xFFDC2626);

  // ── Alur: idle → cek_lokasi → face_id → catatan → selesai ─────────────────
  String _step      = 'idle';
  String _tipeAbsen = ''; // 'check_in' | 'check_out'

  // ── Lokasi ─────────────────────────────────────────────────────────────────
  Position?         _currentPos;
  String            _lokasiStatus    = 'Belum dicek';
  LokasiAbsen?      _lokasiTerdekat;
  bool              _dalamRadius     = false;
  bool              _isLoadingLokasi = false;
  List<LokasiAbsen> _daftarLokasi    = [];

  // ── Face ID ────────────────────────────────────────────────────────────────
  CameraController? _camCtrl;
  bool              _camReady        = false;
  String            _faceStatus      = 'menunggu';
  Timer?            _faceScanTimer;
  String?           _fotoCheckBase64;
  bool              _faceVerified    = false;

  // Konfigurasi dari admin (face_geo_screen.dart)
  List<dynamic>? _userFaceEmbedding;
  double         _sensitivity    = 0.6;
  bool           _faceIdEnabled  = true;

  // ── Catatan kegiatan checkout ──────────────────────────────────────────────
  final TextEditingController _kegiatanController = TextEditingController();

  // ── Data absen hari ini ────────────────────────────────────────────────────
  bool    _sudahCheckIn  = false;
  bool    _sudahCheckOut = false;
  String? _waktuCheckIn;
  String? _waktuCheckOut;

  // ── Dokumen ID — FORMAT: {userId}_{yyyy_MM_dd} ─────────────────────────────
  // Sama persis dengan convention permission_screen.dart:
  //   '{widget.userId}_${DateFormat('yyyyMMdd').format(date)}'
  // Di sini kita pakai format yang sama agar dokumen tidak overlap
  String  _docId    = '';
  String  _todayKey = ''; // yyyy_MM_dd

  // Status dokumen hari ini (bisa: null / 'hadir' / 'Izin' / 'Sakit' / 'alfa')
  String? _statusHariIni;

  // ── Data user ──────────────────────────────────────────────────────────────
  String? _namaUser;
  String? _idDivisiUser;

  // ── State umum ─────────────────────────────────────────────────────────────
  bool _isLoading    = true;
  bool _isProcessing = false;

  // ── Jam & tanggal ──────────────────────────────────────────────────────────
  late Timer _clockTimer;
  String _jamSekarang     = '';
  String _tanggalSekarang = '';

  // ── Animasi pulse ──────────────────────────────────────────────────────────
  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseAnim;

  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer = Timer.periodic(
        const Duration(seconds: 1), (_) => _updateClock());
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _loadInitialData();
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _pulseCtrl.dispose();
    _faceScanTimer?.cancel();
    _camCtrl?.dispose();
    _kegiatanController.dispose();
    super.dispose();
  }

  void _updateClock() {
    final now = DateTime.now();
    if (mounted) {
      setState(() {
        _jamSekarang     = DateFormat('HH:mm:ss').format(now);
        _tanggalSekarang =
            DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(now);
      });
    }
  }

  // ============================================================
  // LOAD DATA AWAL
  // ============================================================

  /// Buat docId yang konsisten dengan permission_screen.dart
  /// Format: {userId}_{yyyyMMdd}  (tanpa underscore di bagian tanggal)
  String _buildDocId(String userId, DateTime date) {
    return '${userId}_${DateFormat('yyyyMMdd').format(date)}';
  }

  Future<void> _loadInitialData() async {
    try {
      final now      = DateTime.now();
      _todayKey      = DateFormat('yyyy_MM_dd').format(now);
      _docId         = _buildDocId(widget.userId, now);

      // 1. Konfigurasi admin: Face ID + Geofencing
      final configDoc = await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('face_geo_config')
          .get();

      if (configDoc.exists && configDoc.data() != null) {
        final cfg = configDoc.data()!;
        if (cfg['faceId'] != null) {
          _faceIdEnabled = cfg['faceId']['isEnabled'] ?? true;
          _sensitivity   =
              (cfg['faceId']['sensitivity'] as num?)?.toDouble() ?? 0.6;
        }
        if (cfg['daftarLokasi'] != null) {
          _daftarLokasi = (cfg['daftarLokasi'] as List)
              .map((e) => LokasiAbsen.fromMap(e))
              .where((l) => l.aktif)
              .toList();
        }
      }

      // 2. Data user: nama, divisi, face_embedding MILIK USER INI
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();

      if (userDoc.exists && userDoc.data() != null) {
        final ud          = userDoc.data()!;
        _namaUser         = ud['nama']        ?? 'User';
        _idDivisiUser     = ud['idDivisi']    ?? 'unknown';
        _userFaceEmbedding = ud['face_embedding']; // per-user, bukan admin global
      }

      // 3. Cek dokumen absen hari ini via docId (bukan query where)
      //    Dokumen ini bisa dibuat oleh absen_user_screen (hadir)
      //    atau permission_screen (Izin/Sakit)
      await _cekDokumenHariIni();

      // 4. Tulis dokumen alfa untuk hari-hari yang terlewat (tanpa absen)
      //    Ini berjalan di background, tidak memblokir UI
      _writeMissingAlfaDays();

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Error loading data: $e');
      setState(() => _isLoading = false);
    }
  }

  /// Baca dokumen absen hari ini langsung via docId
  Future<void> _cekDokumenHariIni() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('absensi')
          .doc(_docId)
          .get();

      if (!doc.exists || doc.data() == null) {
        // Belum ada dokumen hari ini
        _statusHariIni = null;
        _sudahCheckIn  = false;
        _sudahCheckOut = false;
        _waktuCheckIn  = null;
        _waktuCheckOut = null;
        return;
      }

      final d          = doc.data()!;
      _statusHariIni   = d['status']?.toString();
      _sudahCheckIn    = d['checkIn'] != null;
      _sudahCheckOut   = d['checkOut'] != null;

      if (d['checkIn']?['jam'] != null) {
        _waktuCheckIn = DateFormat('HH:mm')
            .format((d['checkIn']['jam'] as Timestamp).toDate());
      }
      if (d['checkOut']?['jam'] != null) {
        _waktuCheckOut = DateFormat('HH:mm')
            .format((d['checkOut']['jam'] as Timestamp).toDate());
      }
    } catch (e) {
      debugPrint('Error cek dokumen hari ini: $e');
    }
  }

  // ============================================================
  // ALFA AUTO-WRITE untuk hari-hari yang terlewat
  // ============================================================

  /// Cek 30 hari ke belakang. Jika hari kerja (Senin–Jumat) dan
  /// tidak ada dokumen absensi → tulis dokumen alfa.
  /// Fungsi ini berjalan di background tanpa menunggu hasil.
  Future<void> _writeMissingAlfaDays() async {
    if (_namaUser == null) return;

    final db  = FirebaseFirestore.instance;
    final now = DateTime.now();

    // Ambil tanggal mulai magang dari data user (opsional, fallback 30 hari)
    DateTime startCheck = now.subtract(const Duration(days: 30));
    try {
      final userDoc =
          await db.collection('users').doc(widget.userId).get();
      final periodeRaw = userDoc.data()?['periodeMagang'] as String?;
      if (periodeRaw != null && periodeRaw.contains(' - ')) {
        final parts = periodeRaw.split(' - ');
        final parsed =
            DateFormat('d/M/yyyy').tryParse(parts[0].trim());
        if (parsed != null && parsed.isAfter(startCheck)) {
          startCheck = parsed;
        }
      }
    } catch (_) {}

    // Iterasi tiap hari dari startCheck s/d kemarin
    DateTime cursor = DateTime(
        startCheck.year, startCheck.month, startCheck.day);
    final yesterday = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 1));

    final List<Future<void>> writes = [];

    while (!cursor.isAfter(yesterday)) {
      // Hanya hari kerja (1=Senin … 5=Jumat)
      if (cursor.weekday <= 5) {
        final alfaDocId  =
            _buildDocId(widget.userId, cursor);
        final alfaTglKey =
            DateFormat('yyyy_MM_dd').format(cursor);

        // Gunakan set dengan merge:false hanya jika belum ada
        final docRef = db.collection('absensi').doc(alfaDocId);
        writes.add(docRef.get().then((snap) {
          if (!snap.exists) {
            return docRef.set({
              'idUser'   : widget.userId,
              'idDivisi' : _idDivisiUser ?? 'unknown',
              'nama'     : _namaUser ?? '-',
              'tanggal'  : alfaTglKey,
              'status'   : 'alfa',
              'checkIn'  : null,
              'checkOut' : null,
              'lampiran' : null,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
          return Future.value();
        }));
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    // Jalankan semua write secara paralel (max 10 bersamaan)
    for (int i = 0; i < writes.length; i += 10) {
      final batch = writes.skip(i).take(10).toList();
      await Future.wait(batch);
    }
  }

  // ============================================================
  // STEP 1 — CEK LOKASI (AUTO)
  // ============================================================

  Future<void> _mulaiAbsen(String tipe) async {
    setState(() {
      _tipeAbsen       = tipe;
      _step            = 'cek_lokasi';
      _dalamRadius     = false;
      _faceVerified    = false;
      _fotoCheckBase64 = null;
      _lokasiStatus    = 'Mengecek lokasi...';
      _isLoadingLokasi = true;
    });
    await _cekLokasi(autoLanjut: true);
  }

  Future<void> _cekLokasi({bool autoLanjut = false}) async {
    setState(() {
      _isLoadingLokasi = true;
      _lokasiStatus    = 'Mengecek lokasi...';
    });

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() {
          _lokasiStatus    = 'GPS tidak aktif. Nyalakan GPS!';
          _isLoadingLokasi = false;
        });
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          setState(() {
            _lokasiStatus    = 'Izin lokasi ditolak';
            _isLoadingLokasi = false;
          });
          return;
        }
      }

      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      LokasiAbsen? nearest;
      double nearestDist = double.infinity;
      bool   insideAny   = false;

      for (var lok in _daftarLokasi) {
        final dist = Geolocator.distanceBetween(
            pos.latitude, pos.longitude, lok.lat, lok.lng);
        if (dist < nearestDist) {
          nearestDist = dist;
          nearest     = lok;
        }
        if (dist <= lok.radius) {
          insideAny   = true;
          nearest     = lok;
          nearestDist = dist;
          break;
        }
      }

      final distStr = nearestDist < 1000
          ? '${nearestDist.toStringAsFixed(0)} m'
          : '${(nearestDist / 1000).toStringAsFixed(1)} km';

      setState(() {
        _currentPos      = pos;
        _lokasiTerdekat  = nearest;
        _dalamRadius     = insideAny;
        _isLoadingLokasi = false;
        _lokasiStatus    = insideAny
            ? '✓ Dalam zona: ${nearest?.nama ?? '-'}'
            : 'Di luar zona ($distStr dari ${nearest?.nama ?? '-'})';
      });

      if (insideAny && autoLanjut) {
        await Future.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        if (_faceIdEnabled) {
          await _mulaiScanWajah();
        } else {
          if (_tipeAbsen == 'check_out') {
            setState(() => _step = 'catatan');
          } else {
            await _prosesAbsen();
          }
        }
      }
    } catch (e) {
      setState(() {
        _lokasiStatus    = 'Gagal mendapatkan lokasi';
        _isLoadingLokasi = false;
      });
    }
  }

  // ============================================================
  // STEP 2 — FACE ID (validasi per-user)
  // ============================================================

  Future<void> _mulaiScanWajah() async {
    // Validasi: user harus punya face_embedding sendiri
    if (_userFaceEmbedding == null ||
        (_userFaceEmbedding as List).isEmpty) {
      _showSnack(
        'Data wajah Anda belum terdaftar. '
        'Hubungi admin untuk mendaftarkan wajah.',
        isError: true,
      );
      setState(() => _step = 'idle');
      return;
    }

    setState(() {
      _step         = 'face_id';
      _faceStatus   = 'menunggu';
      _faceVerified = false;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showSnack('Kamera tidak tersedia', isError: true);
        setState(() => _step = 'idle');
        return;
      }
      final front = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first);

      _camCtrl = CameraController(
          front, ResolutionPreset.low, enableAudio: false);
      await _camCtrl!.initialize();
      if (!mounted) return;
      setState(() => _camReady = true);
      if (kIsWeb) fixIOSCameraPreviewJS();
      setState(() => _camReady = true);

      _faceScanTimer = Timer.periodic(
        const Duration(milliseconds: 1500),
        (_) {
          if (mounted && _step == 'face_id' &&
              !_isProcessing && !_faceVerified) {
            _scanFrameWajah();
          }
        },
      );
    } catch (e) {
      _showSnack('Gagal membuka kamera: $e', isError: true);
      setState(() => _step = 'idle');
    }
  }

  Future<void> _scanFrameWajah() async {
    if (_camCtrl == null || !_camCtrl!.value.isInitialized) return;
    setState(() => _faceStatus = 'scanning');

    try {
      final xfile     = await _camCtrl!.takePicture();
      final bytes     = await xfile.readAsBytes();
      final base64Str = base64Encode(bytes);

      final liveDescJS =
          await getFaceDescriptorJS(base64Str.toJS).toDart;

      if (liveDescJS == null || liveDescJS.isUndefinedOrNull) {
        if (mounted) setState(() => _faceStatus = 'merah');
        return;
      }

      final jsLive  = liveDescJS as JSArray;
      final dbArray =
          JSArray.withLength(_userFaceEmbedding!.length);
      for (int i = 0; i < _userFaceEmbedding!.length; i++) {
        dbArray.setProperty(
            i.toJS,
            (_userFaceEmbedding![i] as num).toDouble().toJS);
      }

      final double distance   =
          compareFacesJS(dbArray, jsLive).toDartDouble;
      final double maxAllowed = 1.1 - _sensitivity;
      final bool   cocok      = distance <= maxAllowed;

      debugPrint(
          '[FaceID] userId=${widget.userId} dist=$distance max=$maxAllowed cocok=$cocok');

      if (mounted) setState(() => _faceStatus = cocok ? 'hijau' : 'merah');

      if (cocok && mounted && !_faceVerified) {
        _faceVerified    = true;
        _fotoCheckBase64 = base64Str;
        _faceScanTimer?.cancel();

        await Future.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;

        if (_tipeAbsen == 'check_out') {
          _hentikanKamera();
          setState(() => _step = 'catatan');
        } else {
          await _prosesAbsen();
        }
      }
    } catch (e) {
      debugPrint('[FaceID] scan error: $e');
    }
  }

  void _hentikanKamera() {
    _faceScanTimer?.cancel();
    _camCtrl?.dispose();
    _camCtrl  = null;
    _camReady = false;
  }

  // ============================================================
  // SIMPAN KE FIRESTORE
  // DocId: {userId}_{yyyyMMdd} — konsisten dengan permission_screen.dart
  //
  // Struktur field sinkron dengan presensi_screen.dart:
  //   idUser      → String
  //   idDivisi    → String        (filter dropdown divisi)
  //   nama        → String        (kolom Nama di tabel)
  //   tanggal     → 'yyyy_MM_dd'  (filter & display)
  //   status      → 'hadir'
  //   lampiran    → null
  //   checkIn.jam         → Timestamp  (_formatJam)
  //   checkIn.lokasi      → GeoPoint   (_formatLokasi)
  //   checkIn.namaLokasi  → String
  //   checkIn.foto        → String?
  //   checkOut.jam        → Timestamp
  //   checkOut.lokasi     → GeoPoint
  //   checkOut.namaLokasi → String
  //   checkOut.kegiatan   → String     (kolom Ringkasan Aktivitas)
  //   checkOut.foto       → String?
  // ============================================================

  Future<void> _prosesAbsen() async {
    setState(() => _isProcessing = true);
    _hentikanKamera();

    try {
      final now      = DateTime.now();
      final jamTs    = Timestamp.fromDate(now);
      final geoPoint = _currentPos != null
          ? GeoPoint(_currentPos!.latitude, _currentPos!.longitude)
          : null;
      final docRef   = FirebaseFirestore.instance
          .collection('absensi')
          .doc(_docId);

      if (_tipeAbsen == 'check_in') {
        // Gunakan set dengan merge:true agar tidak menimpa field lain
        // jika dokumen sudah ada (seharusnya belum, tapi aman)
        await docRef.set({
          'idUser'   : widget.userId,
          'idDivisi' : _idDivisiUser ?? 'unknown',
          'nama'     : _namaUser     ?? '-',
          'tanggal'  : _todayKey,
          'status'   : 'hadir',
          'lampiran' : null,
          'checkIn'  : {
            'jam'        : jamTs,
            'lokasi'     : geoPoint,
            'namaLokasi' : _lokasiTerdekat?.nama ?? '-',
            'foto'       : _fotoCheckBase64,
          },
          'checkOut' : null,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        setState(() {
          _sudahCheckIn  = true;
          _statusHariIni = 'hadir';
          _waktuCheckIn  = DateFormat('HH:mm').format(now);
          _step          = 'selesai';
        });

        await Future.delayed(const Duration(seconds: 2));
        if (mounted) setState(() => _step = 'idle');

      } else {
        // CHECK OUT — update dokumen yang sudah ada
        final kegiatan = _kegiatanController.text.trim();
        await docRef.update({
          'checkOut': {
            'jam'        : jamTs,
            'lokasi'     : geoPoint,
            'namaLokasi' : _lokasiTerdekat?.nama ?? '-',
            'kegiatan'   : kegiatan,   // ← kolom Ringkasan Aktivitas
            'foto'       : _fotoCheckBase64,
          },
        });

        setState(() {
          _sudahCheckOut = true;
          _waktuCheckOut = DateFormat('HH:mm').format(now);
          _step          = 'selesai';
        });
        _kegiatanController.clear();

        await Future.delayed(const Duration(seconds: 2));
        if (mounted) setState(() => _step = 'idle');
      }
    } catch (e) {
      _showSnack('Gagal menyimpan absen: $e', isError: true);
      setState(() => _step = 'idle');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:
          Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      backgroundColor: isError ? dangerRed : successGreen,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: Duration(seconds: isError ? 5 : 3),
    ));
  }

  // ============================================================
  // HELPER: apakah hari ini sudah ada dokumen (izin/sakit/hadir)?
  // ============================================================
  bool get _sudahAdaDokumenHariIni => _statusHariIni != null;
  bool get _isIzinAtauSakit =>
      _statusHariIni == 'Izin' || _statusHariIni == 'Sakit';

  // ============================================================
  // BUILD UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
          backgroundColor: bgGrey,
          body: Center(
              child: CircularProgressIndicator(color: primaryBlue)));
    }
    return Scaffold(
      backgroundColor: bgGrey,
      body: SafeArea(
        child: Column(children: [
          _buildHeader(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildBody() {
    switch (_step) {
      case 'cek_lokasi': return _buildLokasiView();
      case 'face_id':    return _buildFaceIdView();
      case 'catatan':    return _buildCatatanView();
      case 'selesai':    return _buildSelesaiView();
      default:           return _buildIdleView();
    }
  }

  // ── HEADER ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: const BoxDecoration(
        color: primaryBlue,
        borderRadius: BorderRadius.only(
          bottomLeft:  Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Row: back + title + step badge
        Row(children: [
          GestureDetector(
            onTap: () {
              if (_step != 'idle') {
                _hentikanKamera();
                _kegiatanController.clear();
                setState(() {
                  _step         = 'idle';
                  _faceStatus   = 'menunggu';
                  _faceVerified = false;
                });
              } else {
                Navigator.pop(context);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 12),
          const Text('Absensi',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          const Spacer(),
          if (_step != 'idle')
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(
                _step == 'cek_lokasi'
                    ? '① Cek Lokasi'
                    : _step == 'face_id'
                        ? '② Face ID'
                        : _step == 'catatan'
                            ? '③ Catatan'
                            : 'Selesai',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ),
        ]),
        const SizedBox(height: 20),

        // Jam digital
        Center(child: Column(children: [
          Text(_jamSekarang,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                  fontFeatures: [FontFeature.tabularFigures()])),
          const SizedBox(height: 4),
          Text(_tanggalSekarang,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
        ])),
        const SizedBox(height: 20),

        // Status bar check in / check out
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: _statusChip('Check In',
                _waktuCheckIn ?? '--:--',
                Icons.login_rounded, _sudahCheckIn)),
            Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.3)),
            Expanded(child: _statusChip('Check Out',
                _waktuCheckOut ?? '--:--',
                Icons.logout_rounded, _sudahCheckOut)),
          ]),
        ),
      ]),
    );
  }

  Widget _statusChip(
      String label, String value, IconData icon, bool done) {
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon,
            color: done ? const Color(0xFF86EFAC) : Colors.white60,
            size: 14),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 11,
                fontWeight: FontWeight.w500)),
      ]),
      const SizedBox(height: 4),
      Text(value,
          style: TextStyle(
              color: done ? const Color(0xFF86EFAC) : Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: 1)),
    ]);
  }

  // ── IDLE VIEW ────────────────────────────────────────────────────────────────
  Widget _buildIdleView() {
    final bool canCheckIn  = !_sudahCheckIn && !_isIzinAtauSakit;
    final bool canCheckOut = _sudahCheckIn && !_sudahCheckOut;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const SizedBox(height: 8),

        // ── Banner: wajah belum terdaftar ────────────────────────────
        if (_faceIdEnabled && _userFaceEmbedding == null)
          _bannerWarning(
            Icons.face_retouching_off,
            'Data wajah belum terdaftar!\n'
            'Hubungi admin untuk mendaftarkan wajah agar dapat absen.',
          ),

        // ── Banner: sudah izin/sakit, tidak bisa absen ───────────────
        if (_isIzinAtauSakit)
          _bannerInfo(
            Icons.event_busy,
            'Anda sudah mengajukan ${_statusHariIni} untuk hari ini. '
            'Absensi tidak dapat dilakukan.',
            color: warningOrange,
          ),

        // ── Banner: sudah absen, tidak bisa izin ─────────────────────
        if (_sudahCheckIn && !_isIzinAtauSakit)
          _bannerInfo(
            Icons.check_circle,
            'Anda sudah melakukan absen hari ini. '
            'Pengajuan izin/sakit tidak tersedia.',
            color: successGreen,
          ),

        // ── Info cara absen ──────────────────────────────────────────
        if (!_isIzinAtauSakit)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ]),
            child: Row(children: [
              Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: lightBlue,
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.info_outline,
                      color: primaryBlue, size: 20)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('Cara Absen Otomatis',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: textDark)),
                    const SizedBox(height: 4),
                    Text(
                      _faceIdEnabled
                          ? '① Tekan tombol  →  ② Auto cek lokasi  →  ③ Face ID otomatis  →  ④ Absen tercatat'
                          : '① Tekan tombol  →  ② Auto cek lokasi  →  ③ Absen langsung tercatat',
                      style: const TextStyle(
                          fontSize: 11, color: textGrey, height: 1.5),
                    ),
                  ])),
            ]),
          ),

        // ── Tombol Check In / Check Out ──────────────────────────────
        if (_sudahCheckIn && _sudahCheckOut)
          _buildSelesaiCard()
        else if (_isIzinAtauSakit)
          _buildIzinSakitCard()
        else
          Row(children: [
            if (canCheckIn)
              Expanded(child: _absenBtn(
                  'Check In', 'Mulai kerja',
                  Icons.login_rounded, primaryBlue,
                  () => _mulaiAbsen('check_in'))),
            if (canCheckIn && canCheckOut) const SizedBox(width: 12),
            if (canCheckOut)
              Expanded(child: _absenBtn(
                  'Check Out', 'Selesai kerja',
                  Icons.logout_rounded, warningOrange,
                  () => _mulaiAbsen('check_out'))),
          ]),

        const SizedBox(height: 16),
        _buildRiwayatCard(),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _bannerWarning(IconData icon, String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
          color: dangerRed.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: dangerRed.withOpacity(0.3))),
      child: Row(children: [
        Icon(icon, color: dangerRed, size: 22),
        const SizedBox(width: 10),
        Expanded(
            child: Text(msg,
                style: const TextStyle(
                    fontSize: 12, color: dangerRed, height: 1.5))),
      ]),
    );
  }

  Widget _bannerInfo(IconData icon, String msg, {Color? color}) {
    final c = color ?? primaryBlue;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
          color: c.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.withOpacity(0.3))),
      child: Row(children: [
        Icon(icon, color: c, size: 22),
        const SizedBox(width: 10),
        Expanded(
            child: Text(msg,
                style: TextStyle(
                    fontSize: 12, color: c, height: 1.5))),
      ]),
    );
  }

  Widget _absenBtn(String label, String sub, IconData icon,
      Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: _pulseAnim,
        builder: (_, child) =>
            Transform.scale(scale: _pulseAnim.value, child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [color, color.withOpacity(0.75)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                  color: color.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6))
            ],
          ),
          child: Column(children: [
            Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 28)),
            const SizedBox(height: 10),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.75), fontSize: 11)),
          ]),
        ),
      ),
    );
  }

  Widget _buildRiwayatCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: lightBlue,
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.receipt_long,
                  color: primaryBlue, size: 18)),
          const SizedBox(width: 10),
          const Text('Riwayat Hari Ini',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textDark)),
          const Spacer(),
          // Badge status hari ini
          if (_statusHariIni != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: _statusColor(_statusHariIni!).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: _statusColor(_statusHariIni!)
                          .withOpacity(0.4))),
              child: Text(_statusHariIni!,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusColor(_statusHariIni!))),
            ),
        ]),
        const SizedBox(height: 14),

        if (_isIzinAtauSakit)
          _riwayatItemCustom(
            icon: Icons.event_busy,
            label: _statusHariIni ?? 'Izin',
            value: 'Pengajuan ${_statusHariIni} telah tercatat',
            color: warningOrange,
          )
        else ...[
          _riwayatItem(Icons.login_rounded, 'Check In',
              _waktuCheckIn != null
                  ? 'Pukul $_waktuCheckIn WIB'
                  : 'Belum absen',
              _sudahCheckIn, primaryBlue),
          const SizedBox(height: 10),
          _riwayatItem(Icons.logout_rounded, 'Check Out',
              _waktuCheckOut != null
                  ? 'Pukul $_waktuCheckOut WIB'
                  : 'Belum absen',
              _sudahCheckOut, warningOrange),
        ],

        if (_sudahCheckIn && _sudahCheckOut) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: successGreen.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center,
                children: [
              const Icon(Icons.timer_outlined,
                  color: successGreen, size: 16),
              const SizedBox(width: 6),
              Text('Total jam kerja: ${_hitungJamKerja()}',
                  style: const TextStyle(
                      color: successGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ],
      ]),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'hadir':  return successGreen;
      case 'izin':   return primaryBlue;
      case 'sakit':  return warningOrange;
      case 'alfa':   return dangerRed;
      default:       return textGrey;
    }
  }

  Widget _riwayatItem(IconData icon, String label, String value,
      bool done, Color color) {
    return Row(children: [
      Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
              color: done ? color.withOpacity(0.1) : bgGrey,
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: done ? color : textGrey, size: 18)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: textGrey)),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: done ? textDark : textGrey)),
      ])),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: done
                ? successGreen.withOpacity(0.1)
                : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(20)),
        child: Text(done ? 'Selesai' : 'Pending',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: done ? successGreen : textGrey)),
      ),
    ]);
  }

  Widget _riwayatItemCustom(
      {required IconData icon,
      required String label,
      required String value,
      required Color color}) {
    return Row(children: [
      Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: textGrey)),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: textDark)),
      ])),
    ]);
  }

  Widget _buildSelesaiCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: successGreen.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: successGreen.withOpacity(0.3))),
      child: const Column(children: [
        Icon(Icons.check_circle_outline, color: successGreen, size: 52),
        SizedBox(height: 10),
        Text('Absensi Hari Ini Selesai',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: successGreen)),
        SizedBox(height: 4),
        Text('Terima kasih! Sampai jumpa besok 👋',
            style: TextStyle(fontSize: 13, color: textGrey)),
      ]),
    );
  }

  Widget _buildIzinSakitCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: warningOrange.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: warningOrange.withOpacity(0.3))),
      child: Column(children: [
        const Icon(Icons.event_busy, color: warningOrange, size: 52),
        const SizedBox(height: 10),
        Text('Status: $_statusHariIni',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: warningOrange)),
        const SizedBox(height: 4),
        const Text('Pengajuan izin sudah tercatat untuk hari ini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textGrey)),
      ]),
    );
  }

  String _hitungJamKerja() {
    if (_waktuCheckIn == null || _waktuCheckOut == null) return '-';
    try {
      final p1 = _waktuCheckIn!.split(':');
      final p2 = _waktuCheckOut!.split(':');
      final d  = Duration(
              hours: int.parse(p2[0]), minutes: int.parse(p2[1])) -
          Duration(
              hours: int.parse(p1[0]), minutes: int.parse(p1[1]));
      return '${d.inHours}j ${d.inMinutes.remainder(60)}m';
    } catch (_) {
      return '-';
    }
  }

  // ── STEP 1: CEK LOKASI VIEW ──────────────────────────────────────────────────
  Widget _buildLokasiView() {
    final tipeColor = _tipeAbsen == 'check_in' ? primaryBlue : warningOrange;
    final statusColor = _isLoadingLokasi
        ? warningOrange
        : _dalamRadius
            ? successGreen
            : _currentPos != null
                ? dangerRed
                : textGrey;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, c) => Transform.scale(
                scale: _isLoadingLokasi ? _pulseAnim.value : 1.0,
                child: c),
            child: Container(
              width: 130, height: 130,
              decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: statusColor, width: 3)),
              child: _isLoadingLokasi
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: CircularProgressIndicator(
                          color: statusColor, strokeWidth: 3))
                  : Icon(
                      _dalamRadius
                          ? Icons.location_on
                          : Icons.location_off,
                      color: statusColor, size: 56),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _isLoadingLokasi
                ? 'Mendeteksi lokasi...'
                : _dalamRadius
                    ? 'Lokasi Terverifikasi!'
                    : _currentPos != null
                        ? 'Di Luar Zona Absen'
                        : 'Memerlukan Akses Lokasi',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: statusColor),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
                color: statusColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: statusColor.withOpacity(0.3))),
            child: Text(_lokasiStatus,
                style: TextStyle(
                    fontSize: 13,
                    color: statusColor,
                    fontWeight: FontWeight.w600),
                textAlign: TextAlign.center),
          ),
          if (_currentPos != null) ...[
            const SizedBox(height: 8),
            Text(
              'Lat: ${_currentPos!.latitude.toStringAsFixed(5)}, '
              'Lng: ${_currentPos!.longitude.toStringAsFixed(5)}',
              style: const TextStyle(
                  fontSize: 11,
                  color: textGrey,
                  fontFamily: 'monospace'),
            ),
          ],
          const SizedBox(height: 24),

          // Di luar zona → blokir
          if (!_isLoadingLokasi && !_dalamRadius)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: dangerRed.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: dangerRed.withOpacity(0.3))),
              child: Column(children: [
                const Icon(Icons.block, color: dangerRed, size: 36),
                const SizedBox(height: 8),
                const Text(
                  'Absen tidak dapat dilakukan.\n'
                  'Anda berada di luar zona yang diizinkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13, color: dangerRed, height: 1.5),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(
                    onPressed: () => _cekLokasi(autoLanjut: true),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: tipeColor,
                        side: BorderSide(color: tipeColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Coba Lagi',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: OutlinedButton.icon(
                    onPressed: () => setState(() => _step = 'idle'),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: textGrey,
                        side: const BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Batal',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  )),
                ]),
              ]),
            ),

          // Dalam zona → info transisi
          if (!_isLoadingLokasi && _dalamRadius)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: lightBlue,
                  borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(
                    _faceIdEnabled
                        ? Icons.face_retouching_natural
                        : Icons.check_circle,
                    color: primaryBlue, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  _faceIdEnabled
                      ? 'Lokasi valid! Menuju verifikasi Face ID...'
                      : 'Lokasi valid! Menyimpan absen...',
                  style: const TextStyle(
                      fontSize: 13,
                      color: primaryBlue,
                      fontWeight: FontWeight.w600),
                )),
                const SizedBox(width: 8),
                const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(
                        color: primaryBlue, strokeWidth: 2)),
              ]),
            ),
        ]),
      ),
    );
  }

  // ── STEP 2: FACE ID VIEW ─────────────────────────────────────────────────────
  Widget _buildFaceIdView() {
    Color  borderFace = const Color(0xFF9CA3AF);
    String faceLabel  = 'Arahkan wajah ke kamera';
    if (_faceStatus == 'scanning') {
      borderFace = warningOrange;
      faceLabel  = 'Memindai wajah...';
    }
    if (_faceStatus == 'hijau') {
      borderFace = successGreen;
      faceLabel  = 'Wajah cocok! Melanjutkan...';
    }
    if (_faceStatus == 'merah') {
      borderFace = dangerRed;
      faceLabel  = 'Wajah tidak cocok. Coba lagi...';
    }

    final tipeColor =
        _tipeAbsen == 'check_in' ? primaryBlue : warningOrange;
    final tipeLabel =
        _tipeAbsen == 'check_in' ? 'Check In' : 'Check Out';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const SizedBox(height: 8),

        // Info header
        Row(children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: tipeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.face_retouching_natural,
                  color: tipeColor, size: 20)),
          const SizedBox(width: 10),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Verifikasi Face ID — $tipeLabel',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textDark)),
            const Text(
                'Kamera berjalan otomatis. Hadapkan wajah ke kamera.',
                style: TextStyle(fontSize: 11, color: textGrey)),
          ])),
        ]),
        const SizedBox(height: 16),

        // Kamera
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: const Color(0xFF1E2B3C),
              borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Stack(alignment: Alignment.center, children: [
              (kIsWeb
                  ? Container(
                      width: double.infinity,
                      height: 300,
                      decoration: BoxDecoration(
                        // UBAH BARIS INI: Jangan gunakan warna hitam di web iOS
                        color: Colors.transparent, 
                        // borderRadius: BorderRadius.circular(12), // (Opsional) matikan border radius di web jika masih error
                      ),
                      child: _camReady && _camCtrl != null
                          // UBAH BARIS INI: Jangan dibungkus Center & AspectRatio
                          ? CameraPreview(_camCtrl!) 
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_front,
                                    size: 52,
                                    color: Colors.grey.withOpacity(0.3)),
                                const SizedBox(height: 10),
                                const CircularProgressIndicator(
                                    color: Colors.grey, strokeWidth: 2),
                                const SizedBox(height: 8),
                                Text('Memuat kamera...',
                                    style: TextStyle(
                                        color: Colors.grey.withOpacity(0.4),
                                        fontSize: 12)),
                              ]),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: 300,
                        color: Colors.black,
                        child: _camReady && _camCtrl != null
                            ? CameraPreview(_camCtrl!)
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.camera_front,
                                      size: 52,
                                      color: Colors.white.withOpacity(0.3)),
                                  const SizedBox(height: 10),
                                  const CircularProgressIndicator(
                                      color: Colors.white54, strokeWidth: 2),
                                  const SizedBox(height: 8),
                                  Text('Memuat kamera...',
                                      style: TextStyle(
                                          color:
                                              Colors.white.withOpacity(0.4),
                                          fontSize: 12)),
                                ]),
                      ),
                    )),
              if (_camReady)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 160, height: 200,
                  decoration: BoxDecoration(
                      border:
                          Border.all(color: borderFace, width: 3),
                      borderRadius: BorderRadius.circular(12)),
                ),
              if (_camReady)
                Positioned(
                  bottom: 12,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (_faceStatus == 'scanning')
                        const SizedBox(
                            width: 10, height: 10,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 1.5))
                      else
                        Container(
                            width: 8, height: 8,
                            decoration: BoxDecoration(
                                color: borderFace,
                                shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(faceLabel,
                          style: TextStyle(
                              color: borderFace,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
            ]),
            if (_isProcessing) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: successGreen.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                  SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(
                          color: successGreen, strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('Menyimpan absen...',
                      style: TextStyle(
                          color: successGreen,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ]),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 14),

        // Tips
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor)),
          child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Tips Face ID berhasil:',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textDark)),
            SizedBox(height: 6),
            Text('• Pastikan pencahayaan cukup terang',
                style: TextStyle(fontSize: 12, color: textGrey)),
            Text('• Posisikan wajah tepat di tengah kotak',
                style: TextStyle(fontSize: 12, color: textGrey)),
            Text('• Lepas masker atau penutup wajah',
                style: TextStyle(fontSize: 12, color: textGrey)),
            Text('• Tatap langsung ke kamera',
                style: TextStyle(fontSize: 12, color: textGrey)),
          ]),
        ),
        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isProcessing
                ? null
                : () {
                    _hentikanKamera();
                    setState(() {
                      _step         = 'idle';
                      _faceStatus   = 'menunggu';
                      _faceVerified = false;
                    });
                  },
            style: OutlinedButton.styleFrom(
                foregroundColor: dangerRed,
                side: const BorderSide(color: dangerRed),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Batalkan Absen',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  // ── STEP 3 (CHECKOUT): FORM CATATAN KEGIATAN ─────────────────────────────────
  // Field 'kegiatan' → dibaca presensi_screen: d['checkOut']?['kegiatan']
  Widget _buildCatatanView() {
    final bool cukup = _kegiatanController.text.trim().length >= 10;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2))
              ]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(children: [
              Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: warningOrange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.edit_note,
                      color: warningOrange, size: 22)),
              const SizedBox(width: 12),
              const Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Catatan Kegiatan Hari Ini',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textDark)),
                SizedBox(height: 3),
                Text(
                    'Ditampilkan di kolom Ringkasan Aktivitas pada monitoring admin',
                    style: TextStyle(fontSize: 11, color: textGrey)),
              ])),
            ]),
            const SizedBox(height: 14),

            // Konfirmasi verifikasi berhasil
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                  color: successGreen.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: successGreen.withOpacity(0.3))),
              child: Row(children: [
                const Icon(Icons.check_circle,
                    color: successGreen, size: 16),
                const SizedBox(width: 8),
                const Expanded(child: Text(
                  'Lokasi & wajah telah terverifikasi. '
                  'Lengkapi catatan lalu tekan Simpan.',
                  style: TextStyle(fontSize: 12, color: successGreen),
                )),
              ]),
            ),

            // Label — nama field sesuai presensi_screen.dart
            const Text('Ringkasan Aktivitas *',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textDark)),
            const SizedBox(height: 4),
            const Text(
                'Tuliskan kegiatan yang dilakukan hari ini (min. 10 karakter)',
                style: TextStyle(fontSize: 11, color: textGrey)),
            const SizedBox(height: 8),

            TextField(
              controller: _kegiatanController,
              maxLines: 5,
              maxLength: 500,
              textInputAction: TextInputAction.newline,
              style: const TextStyle(
                  fontSize: 14, color: textDark, height: 1.5),
              decoration: InputDecoration(
                hintText:
                    'Contoh: Mengerjakan desain UI halaman dashboard, '
                    'review code bersama tim, meeting progress sprint...',
                hintStyle:
                    const TextStyle(fontSize: 12, color: textGrey),
                filled: true,
                fillColor: bgGrey,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: borderColor)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: borderColor)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: warningOrange, width: 1.5)),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ]),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity, height: 52,
          child: ElevatedButton(
            onPressed:
                (_isProcessing || !cukup) ? null : _prosesAbsen,
            style: ElevatedButton.styleFrom(
                backgroundColor: warningOrange,
                disabledBackgroundColor: borderColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0),
            child: _isProcessing
                ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded,
                          size: 20, color: Colors.white),
                      SizedBox(width: 8),
                      Text('Simpan & Check Out',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    ]),
          ),
        ),

        if (!cukup && _kegiatanController.text.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
              'Minimal 10 karakter '
              '(${_kegiatanController.text.trim().length}/10)',
              style: const TextStyle(fontSize: 11, color: dangerRed)),
        ],

        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: _isProcessing
                ? null
                : () {
                    _kegiatanController.clear();
                    setState(() {
                      _step         = 'idle';
                      _faceVerified = false;
                      _fotoCheckBase64 = null;
                    });
                  },
            icon: const Icon(Icons.close, size: 14, color: textGrey),
            label: const Text('Batalkan',
                style: TextStyle(color: textGrey, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  // ── SELESAI VIEW ─────────────────────────────────────────────────────────────
  Widget _buildSelesaiView() {
    final tipeLabel =
        _tipeAbsen == 'check_in' ? 'Check In' : 'Check Out';
    final jam = _tipeAbsen == 'check_in' ? _waktuCheckIn : _waktuCheckOut;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 130, height: 130,
            decoration: BoxDecoration(
                color: successGreen.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: successGreen, width: 3)),
            child: const Icon(Icons.check,
                color: successGreen, size: 60),
          ),
          const SizedBox(height: 24),
          Text('$tipeLabel Berhasil!',
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textDark)),
          const SizedBox(height: 8),
          Text('Tercatat pukul $jam WIB',
              style:
                  const TextStyle(fontSize: 16, color: textGrey)),
          if (_lokasiTerdekat != null) ...[
            const SizedBox(height: 4),
            Text('Lokasi: ${_lokasiTerdekat!.nama}',
                style:
                    const TextStyle(fontSize: 13, color: textGrey)),
          ],
          const SizedBox(height: 32),
          const CircularProgressIndicator(
              color: successGreen, strokeWidth: 2),
          const SizedBox(height: 8),
          const Text('Kembali ke halaman utama...',
              style: TextStyle(fontSize: 12, color: textGrey)),
        ]),
      ),
    );
  }
}