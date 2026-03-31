import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

// ============================================================
// MODEL
// ============================================================
class LokasiAbsen {
  final String id;
  final String nama;
  final double lat;
  final double lng;
  final int radius;
  final bool aktif;

  LokasiAbsen({
    required this.id,
    required this.nama,
    required this.lat,
    required this.lng,
    required this.radius,
    this.aktif = true,
  });

  factory LokasiAbsen.fromMap(Map<String, dynamic> map) => LokasiAbsen(
        id: map['id'] ?? '',
        nama: map['nama'] ?? '',
        lat: (map['lat'] as num).toDouble(),
        lng: (map['lng'] as num).toDouble(),
        radius: (map['radius'] as num).toInt(),
        aktif: map['aktif'] ?? true,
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
  static const Color primaryBlue   = Color(0xFF0066B3);
  static const Color lightBlue     = Color(0xFFE8F4FD);
  static const Color bgGrey        = Color(0xFFF5F6FA);
  static const Color borderColor   = Color(0xFFDDE3EE);
  static const Color textDark      = Color(0xFF1E2B3C);
  static const Color textGrey      = Color(0xFF6B7A8D);
  static const Color successGreen  = Color(0xFF16A34A);
  static const Color warningOrange = Color(0xFFD97706);
  static const Color dangerRed     = Color(0xFFDC2626);

  CameraController? _camCtrl;
  bool _camReady = false;
  bool _camOn = false;
  Uint8List? _capturedPhoto;

  Position? _currentPos;
  String _lokasiStatus = 'Belum dicek';
  LokasiAbsen? _lokasiTerdekat;
  bool _dalamRadius = false;
  bool _isLoadingLokasi = false;
  List<LokasiAbsen> _daftarLokasi = [];

  bool _sudahCheckIn = false;
  bool _sudahCheckOut = false;
  String? _waktuCheckIn;
  String? _waktuCheckOut;
  String? _docIdAbsen;

  bool _isLoading = true;
  bool _isProcessing = false;
  String _step = 'idle';

  late Timer _clockTimer;
  String _jamSekarang = '';
  String _tanggalSekarang = '';

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());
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
    _camCtrl?.dispose();
    super.dispose();
  }

  void _updateClock() {
    final now = DateTime.now();
    setState(() {
      _jamSekarang = DateFormat('HH:mm:ss').format(now);
      _tanggalSekarang =
          DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(now);
    });
  }

  Future<void> _loadInitialData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('face_geo_config')
          .get();

      if (doc.exists && doc.data()?['daftarLokasi'] != null) {
        _daftarLokasi = (doc.data()!['daftarLokasi'] as List)
            .map((e) => LokasiAbsen.fromMap(e))
            .where((l) => l.aktif)
            .toList();
      }

      final todayKey = DateFormat('yyyy_MM_dd').format(DateTime.now());
      final absenSnap = await FirebaseFirestore.instance
          .collection('absensi')
          .where('idUser', isEqualTo: widget.userId)
          .where('tanggal', isEqualTo: todayKey)
          .limit(1)
          .get();

      if (absenSnap.docs.isNotEmpty) {
        final data = absenSnap.docs.first.data();
        _docIdAbsen = absenSnap.docs.first.id;
        _sudahCheckIn = data['checkIn'] != null;
        _sudahCheckOut = data['checkOut'] != null;
        _waktuCheckIn = data['checkIn'];
        _waktuCheckOut = data['checkOut'];
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Error loading data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _cekLokasi() async {
    setState(() {
      _isLoadingLokasi = true;
      _lokasiStatus = 'Mengecek lokasi...';
    });
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _lokasiStatus = 'GPS tidak aktif. Nyalakan GPS!';
          _isLoadingLokasi = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _lokasiStatus = 'Izin lokasi ditolak';
            _isLoadingLokasi = false;
          });
          return;
        }
      }

      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      LokasiAbsen? nearest;
      double nearestDist = double.infinity;
      bool insideAny = false;

      for (var lokasi in _daftarLokasi) {
        double dist = Geolocator.distanceBetween(
            pos.latitude, pos.longitude, lokasi.lat, lokasi.lng);
        if (dist < nearestDist) {
          nearestDist = dist;
          nearest = lokasi;
        }
        if (dist <= lokasi.radius) {
          insideAny = true;
          nearest = lokasi;
          nearestDist = dist;
          break;
        }
      }

      setState(() {
        _currentPos = pos;
        _lokasiTerdekat = nearest;
        _dalamRadius = insideAny;
        _isLoadingLokasi = false;
        if (insideAny) {
          _lokasiStatus = 'Dalam zona: ${nearest?.nama ?? '-'}';
        } else {
          final distStr = nearestDist < 1000
              ? '${nearestDist.toStringAsFixed(0)} m'
              : '${(nearestDist / 1000).toStringAsFixed(1)} km';
          _lokasiStatus =
              'Di luar zona ($distStr dari ${nearest?.nama ?? '-'})';
        }
      });
    } catch (e) {
      setState(() {
        _lokasiStatus = 'Gagal mendapatkan lokasi';
        _isLoadingLokasi = false;
      });
    }
  }

  Future<void> _toggleCamera() async {
    if (_camOn) {
      await _camCtrl?.dispose();
      setState(() {
        _camOn = false;
        _camReady = false;
        _capturedPhoto = null;
      });
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final front = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first);
      _camCtrl = CameraController(front, ResolutionPreset.medium,
          enableAudio: false);
      await _camCtrl!.initialize();
      if (!mounted) return;
      setState(() {
        _camOn = true;
        _camReady = true;
        _capturedPhoto = null;
      });
    } catch (e) {
      _showSnack('Kamera tidak dapat diakses: $e', isError: true);
    }
  }

  Future<void> _ambilFoto() async {
    if (_camCtrl == null || !_camCtrl!.value.isInitialized) return;
    try {
      final xfile = await _camCtrl!.takePicture();
      final bytes = await xfile.readAsBytes();
      setState(() => _capturedPhoto = bytes);
      await _camCtrl?.dispose();
      setState(() {
        _camOn = false;
        _camReady = false;
      });
    } catch (e) {
      _showSnack('Gagal mengambil foto', isError: true);
    }
  }

  Future<void> _prosesAbsen(String tipe) async {
    if (_capturedPhoto == null) {
      _showSnack('Ambil foto selfie terlebih dahulu!', isError: true);
      return;
    }
    if (!_dalamRadius) {
      _showSnack('Anda harus berada dalam zona absen!', isError: true);
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final now = DateTime.now();
      final todayKey = DateFormat('yyyy_MM_dd').format(now);
      final jamStr = DateFormat('HH:mm').format(now);
      final photoBase64 = base64Encode(_capturedPhoto!);

      if (tipe == 'check_in') {
        final ref =
            await FirebaseFirestore.instance.collection('absensi').add({
          'idUser': widget.userId,
          'tanggal': todayKey,
          'checkIn': jamStr,
          'checkOut': null,
          'status': 'hadir',
          'lokasiCheckIn': {
            'lat': _currentPos?.latitude,
            'lng': _currentPos?.longitude,
            'namaLokasi': _lokasiTerdekat?.nama ?? '-',
          },
          'fotoCheckIn': photoBase64,
          'createdAt': FieldValue.serverTimestamp(),
        });

        setState(() {
          _sudahCheckIn = true;
          _waktuCheckIn = jamStr;
          _docIdAbsen = ref.id;
          _capturedPhoto = null;
          _step = 'idle';
        });

        // ← Kembalikan result sukses ke dashboard
        if (mounted) {
          Navigator.pop(context,
              {'sukses': true, 'tipe': 'check_in', 'jam': jamStr});
        }
      } else {
        if (_docIdAbsen == null) {
          _showSnack('Data absen tidak ditemukan!', isError: true);
          return;
        }
        await FirebaseFirestore.instance
            .collection('absensi')
            .doc(_docIdAbsen)
            .update({
          'checkOut': jamStr,
          'lokasiCheckOut': {
            'lat': _currentPos?.latitude,
            'lng': _currentPos?.longitude,
            'namaLokasi': _lokasiTerdekat?.nama ?? '-',
          },
          'fotoCheckOut': photoBase64,
        });

        setState(() {
          _sudahCheckOut = true;
          _waktuCheckOut = jamStr;
          _capturedPhoto = null;
          _step = 'idle';
        });

        // ← Kembalikan result sukses ke dashboard
        if (mounted) {
          Navigator.pop(context,
              {'sukses': true, 'tipe': 'check_out', 'jam': jamStr});
        }
      }
    } catch (e) {
      _showSnack('Gagal menyimpan absen: $e', isError: true);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:
          Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      backgroundColor: isError ? dangerRed : successGreen,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 3),
    ));
  }

  // ============================================================
  // UI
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
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child:
                  _step == 'idle' ? _buildIdleView() : _buildAbsenView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: const BoxDecoration(
        color: primaryBlue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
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
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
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
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                Expanded(
                    child: _buildStatusChip(
                        label: 'Check In',
                        value: _waktuCheckIn ?? '--:--',
                        icon: Icons.login_rounded,
                        done: _sudahCheckIn)),
                Container(
                    width: 1,
                    height: 40,
                    color: Colors.white.withOpacity(0.3)),
                Expanded(
                    child: _buildStatusChip(
                        label: 'Check Out',
                        value: _waktuCheckOut ?? '--:--',
                        icon: Icons.logout_rounded,
                        done: _sudahCheckOut)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip({
    required String label,
    required String value,
    required IconData icon,
    required bool done,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color:
                    done ? const Color(0xFF86EFAC) : Colors.white60,
                size: 14),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                color:
                    done ? const Color(0xFF86EFAC) : Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 1)),
      ],
    );
  }

  Widget _buildIdleView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          _buildLokasiCard(),
          const SizedBox(height: 16),
          _buildActionButtons(),
          const SizedBox(height: 16),
          _buildRiwayatHariIni(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLokasiCard() {
    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    if (_isLoadingLokasi) {
      statusColor = warningOrange;
      statusIcon = Icons.my_location;
      statusLabel = 'Mengecek lokasi...';
    } else if (_currentPos == null) {
      statusColor = textGrey;
      statusIcon = Icons.location_off_outlined;
      statusLabel = 'Lokasi belum dicek';
    } else if (_dalamRadius) {
      statusColor = successGreen;
      statusIcon = Icons.location_on;
      statusLabel = _lokasiStatus;
    } else {
      statusColor = dangerRed;
      statusIcon = Icons.location_off;
      statusLabel = _lokasiStatus;
    }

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
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: lightBlue,
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.radar,
                      color: primaryBlue, size: 18)),
              const SizedBox(width: 10),
              const Text('Status Geofencing',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textDark)),
              const Spacer(),
              GestureDetector(
                onTap: _isLoadingLokasi ? null : _cekLokasi,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: primaryBlue,
                      borderRadius: BorderRadius.circular(8)),
                  child: _isLoadingLokasi
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Cek Lokasi',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border:
                  Border.all(color: statusColor.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(statusLabel,
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600))),
                if (_currentPos != null)
                  Icon(
                      _dalamRadius
                          ? Icons.check_circle
                          : Icons.cancel,
                      color: statusColor,
                      size: 18),
              ],
            ),
          ),
          if (_currentPos != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.gps_fixed,
                    size: 12, color: textGrey),
                const SizedBox(width: 4),
                Text(
                  'Lat: ${_currentPos!.latitude.toStringAsFixed(5)}, Lng: ${_currentPos!.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(
                      fontSize: 11,
                      color: textGrey,
                      fontFamily: 'monospace'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    bool canCheckIn = !_sudahCheckIn;
    bool canCheckOut = _sudahCheckIn && !_sudahCheckOut;

    if (_sudahCheckIn && _sudahCheckOut) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: successGreen.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: successGreen.withOpacity(0.3)),
        ),
        child: const Column(
          children: [
            Icon(Icons.check_circle_outline,
                color: successGreen, size: 48),
            SizedBox(height: 8),
            Text('Absensi Hari Ini Selesai',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: successGreen)),
            SizedBox(height: 4),
            Text('Terima kasih! Sampai jumpa besok 👋',
                style: TextStyle(fontSize: 13, color: textGrey)),
          ],
        ),
      );
    }

    return Row(
      children: [
        if (canCheckIn)
          Expanded(
            child: _buildAbsenButton(
              label: 'Check In',
              sublabel: 'Mulai kerja',
              icon: Icons.login_rounded,
              color: primaryBlue,
              onTap: () => setState(() {
                _step = 'check_in';
                _capturedPhoto = null;
              }),
            ),
          ),
        if (canCheckIn && canCheckOut) const SizedBox(width: 12),
        if (canCheckOut)
          Expanded(
            child: _buildAbsenButton(
              label: 'Check Out',
              sublabel: 'Selesai kerja',
              icon: Icons.logout_rounded,
              color: warningOrange,
              onTap: () => setState(() {
                _step = 'check_out';
                _capturedPhoto = null;
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildAbsenButton({
    required String label,
    required String sublabel,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: _pulseAnim,
        builder: (_, child) =>
            Transform.scale(scale: _pulseAnim.value, child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(
              vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withOpacity(0.75)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                  color: color.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6))
            ],
          ),
          child: Column(
            children: [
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
              Text(sublabel,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.75),
                      fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRiwayatHariIni() {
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
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          ]),
          const SizedBox(height: 14),
          _buildRiwayatItem(
              icon: Icons.login_rounded,
              label: 'Check In',
              value: _waktuCheckIn != null
                  ? 'Pukul $_waktuCheckIn WIB'
                  : 'Belum absen',
              done: _sudahCheckIn,
              color: primaryBlue),
          const SizedBox(height: 10),
          _buildRiwayatItem(
              icon: Icons.logout_rounded,
              label: 'Check Out',
              value: _waktuCheckOut != null
                  ? 'Pukul $_waktuCheckOut WIB'
                  : 'Belum absen',
              done: _sudahCheckOut,
              color: warningOrange),
          if (_sudahCheckIn && _sudahCheckOut) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: successGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10)),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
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
        ],
      ),
    );
  }

  Widget _buildRiwayatItem({
    required IconData icon,
    required String label,
    required String value,
    required bool done,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
              color: done ? color.withOpacity(0.1) : bgGrey,
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon,
              color: done ? color : textGrey, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: textGrey)),
              Text(value,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: done ? textDark : textGrey)),
            ])),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
      ],
    );
  }

  String _hitungJamKerja() {
    if (_waktuCheckIn == null || _waktuCheckOut == null) return '-';
    try {
      final parts1 = _waktuCheckIn!.split(':');
      final parts2 = _waktuCheckOut!.split(':');
      final durasi =
          Duration(
                  hours: int.parse(parts2[0]),
                  minutes: int.parse(parts2[1])) -
              Duration(
                  hours: int.parse(parts1[0]),
                  minutes: int.parse(parts1[1]));
      final jam = durasi.inHours;
      final menit = durasi.inMinutes.remainder(60);
      return '${jam}j ${menit}m';
    } catch (_) {
      return '-';
    }
  }

  Widget _buildAbsenView() {
    final isCheckIn = _step == 'check_in';
    final tipeLabel = isCheckIn ? 'Check In' : 'Check Out';
    final tipeColor = isCheckIn ? primaryBlue : warningOrange;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 4),
          Row(children: [
            GestureDetector(
              onTap: () {
                _camCtrl?.dispose();
                setState(() {
                  _step = 'idle';
                  _camOn = false;
                  _camReady = false;
                  _capturedPhoto = null;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor)),
                child: const Icon(Icons.arrow_back_ios_new,
                    size: 14, color: textDark),
              ),
            ),
            const SizedBox(width: 12),
            Text('Proses $tipeLabel',
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textDark)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: tipeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(tipeLabel,
                  style: TextStyle(
                      color: tipeColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 20),

          // STEP 1: Lokasi
          _buildStepCard(
            stepNo: '1',
            title: 'Verifikasi Lokasi',
            isDone: _dalamRadius,
            color: tipeColor,
            child: Column(children: [
              if (!_dalamRadius)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _currentPos == null
                        ? 'Tekan tombol di bawah untuk cek lokasi Anda.'
                        : _lokasiStatus,
                    style: TextStyle(
                        fontSize: 13,
                        color: _currentPos == null
                            ? textGrey
                            : dangerRed),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    const Icon(Icons.check_circle,
                        color: successGreen, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(_lokasiStatus,
                            style: const TextStyle(
                                fontSize: 13,
                                color: successGreen,
                                fontWeight: FontWeight.w600))),
                  ]),
                ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isLoadingLokasi ? null : _cekLokasi,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tipeColor,
                    side: BorderSide(color: tipeColor),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: _isLoadingLokasi
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              color: tipeColor, strokeWidth: 2))
                      : const Icon(Icons.my_location, size: 16),
                  label: Text(
                      _isLoadingLokasi
                          ? 'Mengecek...'
                          : 'Verifikasi Lokasi',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),

          // STEP 2: Foto Selfie
          _buildStepCard(
            stepNo: '2',
            title: 'Foto Selfie',
            isDone: _capturedPhoto != null,
            color: tipeColor,
            child: Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  height: 240,
                  color: const Color(0xFF1E2B3C),
                  child: _capturedPhoto != null
                      ? Image.memory(_capturedPhoto!,
                          fit: BoxFit.cover)
                      : _camReady && _camOn
                          ? CameraPreview(_camCtrl!)
                          : Column(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_front,
                                    size: 48,
                                    color:
                                        Colors.white.withOpacity(0.3)),
                                const SizedBox(height: 8),
                                Text('Kamera belum aktif',
                                    style: TextStyle(
                                        color: Colors.white
                                            .withOpacity(0.4),
                                        fontSize: 13)),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _toggleCamera,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tipeColor,
                      side: BorderSide(color: tipeColor),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: Icon(
                        _camOn
                            ? Icons.videocam_off
                            : Icons.videocam,
                        size: 16),
                    label: Text(
                        _camOn
                            ? 'Matikan'
                            : 'Aktifkan Kamera',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                if (_camOn) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _ambilFoto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tipeColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.camera_alt, size: 16),
                      label: const Text('Ambil Foto',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
                if (_capturedPhoto != null) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _capturedPhoto = null),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: dangerRed,
                      side: const BorderSide(color: dangerRed),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Ulangi',
                        style: TextStyle(fontSize: 13)),
                  ),
                ],
              ]),
            ]),
          ),
          const SizedBox(height: 20),

          // Tombol Submit
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed:
                  (_capturedPhoto != null &&
                          _dalamRadius &&
                          !_isProcessing)
                      ? () => _prosesAbsen(_step)
                      : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: tipeColor,
                disabledBackgroundColor: borderColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isProcessing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                            isCheckIn
                                ? Icons.login_rounded
                                : Icons.logout_rounded,
                            size: 20),
                        const SizedBox(width: 8),
                        Text('Konfirmasi $tipeLabel',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ]),
            ),
          ),

          if (_capturedPhoto == null || !_dalamRadius) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: warningOrange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: warningOrange.withOpacity(0.3))),
              child: Row(children: [
                const Icon(Icons.info_outline,
                    color: warningOrange, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      if (!_dalamRadius)
                        'Verifikasi lokasi terlebih dahulu',
                      if (_capturedPhoto == null)
                        'Ambil foto selfie',
                    ].join(' & '),
                    style: const TextStyle(
                        fontSize: 12, color: warningOrange),
                  ),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStepCard({
    required String stepNo,
    required String title,
    required bool isDone,
    required Color color,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDone
                ? successGreen.withOpacity(0.4)
                : borderColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                  color: isDone ? successGreen : color,
                  shape: BoxShape.circle),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check,
                        color: Colors.white, size: 14)
                    : Text(stepNo,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 10),
            Text(title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textDark)),
            const Spacer(),
            if (isDone)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: successGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20)),
                child: const Text('✓ Verified',
                    style: TextStyle(
                        fontSize: 11,
                        color: successGreen,
                        fontWeight: FontWeight.w700)),
              ),
          ]),
          const Divider(height: 20, color: borderColor),
          child,
        ],
      ),
    );
  }
}