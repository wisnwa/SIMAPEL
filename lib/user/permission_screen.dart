import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// ============================================================
/// PERMISSION SCREEN — Pengajuan Izin / Sakit
///
/// Sinkronisasi dengan absen_user_screen.dart:
/// - DocId format: {userId}_{yyyyMMdd}  (tanpa separator di tanggal)
///   → sama persis dengan yang dipakai absen_user_screen
/// - Field 'tanggal': 'yyyy_MM_dd' (dengan underscore)
/// - Status: 'Izin' | 'Sakit'  (kapital pertama, sesuai presensi_screen)
///
/// Anti-double logic:
/// - Jika dokumen hari ini sudah ada (hadir/izin/sakit) → TOLAK
/// - Jika user sudah check-in hari ini → TOLAK
/// ============================================================

class PermissionScreen extends StatefulWidget {
  final String userId;
  const PermissionScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  // ── Warna tema (selaras dengan file lain) ──────────────────────────────────
  static const Color primaryBlue   = Color(0xFF0066B3);
  static const Color lightBlue     = Color(0xFFE8F4FD);
  static const Color bgGrey        = Color(0xFFF5F6FA);
  static const Color borderColor   = Color(0xFFDDE3EE);
  static const Color textDark      = Color(0xFF1E2B3C);
  static const Color textGrey      = Color(0xFF6B7A8D);
  static const Color successGreen  = Color(0xFF16A34A);
  static const Color warningOrange = Color(0xFFD97706);
  static const Color dangerRed     = Color(0xFFDC2626);

  final _formKey = GlobalKey<FormState>();

  String   _jenisPerizinan = 'Izin';
  DateTime _selectedDate   = DateTime.now();
  final TextEditingController _driveLinkController =
      TextEditingController();

  bool    _isSubmitting = false;
  bool    _isChecking   = true; // loading cek status hari ini
  String  _userName     = '';
  String  _idDivisi     = 'unknown';

  // Status dokumen untuk tanggal yang dipilih
  String? _statusTanggalDipilih; // null = belum ada, 'hadir'/'Izin'/'Sakit'/'alfa'
  bool    _sudahCheckIn = false;

  final List<String> _jenisOptions = ['Izin', 'Sakit'];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _driveLinkController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD DATA USER & CEK STATUS TANGGAL DIPILIH
  // ============================================================

  Future<void> _fetchUserData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      if (doc.exists && doc.data() != null) {
        _userName = doc.data()?['nama']     ?? 'Unknown';
        _idDivisi = doc.data()?['idDivisi'] ?? 'unknown';
      }
    } catch (e) {
      debugPrint('Error fetching user: $e');
    }

    // Cek status untuk tanggal yang dipilih (default: hari ini)
    await _cekStatusTanggal(_selectedDate);
    if (mounted) setState(() => _isChecking = false);
  }

  /// Buat docId konsisten dengan absen_user_screen.dart
  String _buildDocId(DateTime date) {
    return '${widget.userId}_${DateFormat('yyyyMMdd').format(date)}';
  }

  /// Cek dokumen absensi untuk tanggal tertentu
  Future<void> _cekStatusTanggal(DateTime date) async {
    setState(() => _isChecking = true);
    try {
      final docId = _buildDocId(date);
      final doc   = await FirebaseFirestore.instance
          .collection('absensi')
          .doc(docId)
          .get();

      if (!doc.exists || doc.data() == null) {
        _statusTanggalDipilih = null;
        _sudahCheckIn         = false;
      } else {
        final d               = doc.data()!;
        _statusTanggalDipilih = d['status']?.toString();
        _sudahCheckIn         = d['checkIn'] != null;
      }
    } catch (e) {
      debugPrint('Error cek status: $e');
      _statusTanggalDipilih = null;
      _sudahCheckIn         = false;
    }
    if (mounted) setState(() => _isChecking = false);
  }

  // ── Apakah tanggal yang dipilih sudah terkunci (tidak bisa izin)? ──────────
  bool get _tanggalTerkunci {
    if (_statusTanggalDipilih == null) return false;
    final s = _statusTanggalDipilih!.toLowerCase();
    // Terkunci jika: sudah hadir (ada checkIn) atau sudah izin/sakit
    return _sudahCheckIn || s == 'izin' || s == 'sakit';
  }

  String get _alasanTerkunci {
    if (_sudahCheckIn) {
      return 'Anda sudah melakukan absen (Check In) pada tanggal ini. '
          'Pengajuan izin/sakit tidak dapat dilakukan.';
    }
    final s = _statusTanggalDipilih?.toLowerCase() ?? '';
    if (s == 'izin' || s == 'sakit') {
      return 'Anda sudah mengajukan ${_statusTanggalDipilih} pada tanggal ini. '
          'Tidak dapat mengajukan ulang.';
    }
    return '';
  }

  // ============================================================
  // SUBMIT PERIZINAN
  // ============================================================

  Future<void> _submitPermission() async {
    if (!_formKey.currentState!.validate()) return;

    // Double-check: cek lagi sebelum submit
    await _cekStatusTanggal(_selectedDate);
    if (_tanggalTerkunci) {
      _showSnack(_alasanTerkunci, isError: true);
      return;
    }

    final link = _driveLinkController.text.trim();
    if (link.isEmpty) {
      _showSnack('Harap masukkan link Google Drive', isError: true);
      return;
    }
    if (!link.contains('drive.google.com')) {
      _showSnack('Link harus merupakan Google Drive URL yang valid',
          isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // DocId: {userId}_{yyyyMMdd} — konsisten dengan absen_user_screen.dart
      final docId      = _buildDocId(_selectedDate);
      final tanggalKey = DateFormat('yyyy_MM_dd').format(_selectedDate);

      // Simpan ke Firestore — field sesuai presensi_screen.dart
      await FirebaseFirestore.instance
          .collection('absensi')
          .doc(docId)
          .set({
        'idUser'   : widget.userId,
        'idDivisi' : _idDivisi,
        'nama'     : _userName,
        'tanggal'  : tanggalKey,   // 'yyyy_MM_dd' ← dibaca presensi_screen filter tanggal
        'status'   : _jenisPerizinan, // 'Izin' atau 'Sakit'
        'lampiran' : link,         // ← kolom Lampiran di presensi_screen
        'checkIn'  : null,
        'checkOut' : null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        _showSnack('Perizinan berhasil dikirim ✓');
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) Navigator.pop(context, {'sukses': true});
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      _showSnack('Gagal mengirim: $e', isError: true);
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
      duration: Duration(seconds: isError ? 5 : 3),
    ));
  }

  // ============================================================
  // BUILD UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        title: const Text('Perizinan',
            style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isChecking && _userName.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: primaryBlue))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  // ── Header card ────────────────────────────────────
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
                    child: Row(children: [
                      Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: lightBlue,
                              borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.medical_services_outlined,
                              color: primaryBlue, size: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                        const Text('Pengajuan Perizinan',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: textDark)),
                        const SizedBox(height: 3),
                        Text(
                            'Atas nama: $_userName',
                            style: const TextStyle(
                                fontSize: 12, color: textGrey)),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // ── Banner status terkunci ─────────────────────────
                  if (_tanggalTerkunci)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                          color: dangerRed.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: dangerRed.withOpacity(0.3))),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Icon(Icons.block,
                            color: dangerRed, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(_alasanTerkunci,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: dangerRed,
                                    height: 1.5))),
                      ]),
                    ),

                  // ── Form ──────────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      // Jenis perizinan
                      const Text('Jenis Perizinan',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textDark)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _jenisPerizinan,
                        items: _jenisOptions.map((e) {
                          return DropdownMenuItem(
                              value: e, child: Text(e));
                        }).toList(),
                        onChanged: _tanggalTerkunci || _isSubmitting
                            ? null
                            : (val) =>
                                setState(() => _jenisPerizinan = val!),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: bgGrey,
                          prefixIcon: Icon(
                              _jenisPerizinan == 'Sakit'
                                  ? Icons.sick_outlined
                                  : Icons.event_busy_outlined,
                              color: primaryBlue, size: 20),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: borderColor)),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: borderColor)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: primaryBlue, width: 1.5)),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Tanggal perizinan
                      const Text('Tanggal Perizinan',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textDark)),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _isSubmitting
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _selectedDate,
                                  firstDate: DateTime.now().subtract(
                                      const Duration(days: 7)),
                                  lastDate: DateTime.now().add(
                                      const Duration(days: 7)),
                                  builder: (ctx, child) => Theme(
                                    data: ThemeData.light().copyWith(
                                      colorScheme:
                                          const ColorScheme.light(
                                              primary: primaryBlue),
                                    ),
                                    child: child!,
                                  ),
                                );
                                if (picked != null &&
                                    picked != _selectedDate) {
                                  setState(
                                      () => _selectedDate = picked);
                                  await _cekStatusTanggal(picked);
                                }
                              },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: bgGrey,
                            border: Border.all(color: borderColor),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(children: [
                            const Icon(Icons.calendar_today,
                                color: primaryBlue, size: 18),
                            const SizedBox(width: 10),
                            Expanded(child: Text(
                              DateFormat('EEEE, dd MMMM yyyy', 'id_ID')
                                  .format(_selectedDate),
                              style: const TextStyle(
                                  fontSize: 14, color: textDark),
                            )),
                            // Badge status hari ini
                            if (_isChecking)
                              const SizedBox(
                                  width: 14, height: 14,
                                  child: CircularProgressIndicator(
                                      color: primaryBlue, strokeWidth: 2))
                            else if (_statusTanggalDipilih != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                    color: _statusColor(
                                            _statusTanggalDipilih!)
                                        .withOpacity(0.12),
                                    borderRadius:
                                        BorderRadius.circular(20)),
                                child: Text(_statusTanggalDipilih!,
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: _statusColor(
                                            _statusTanggalDipilih!))),
                              )
                            else
                              const Icon(Icons.chevron_right,
                                  color: textGrey, size: 18),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Link Google Drive
                      const Text('Surat Pendukung (Link Google Drive)',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textDark)),
                      const SizedBox(height: 4),
                      const Text(
                          'Pastikan link dapat diakses (share: Anyone with link)',
                          style: TextStyle(
                              fontSize: 11, color: textGrey)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _driveLinkController,
                        enabled: !_tanggalTerkunci && !_isSubmitting,
                        keyboardType: TextInputType.url,
                        style: const TextStyle(
                            fontSize: 13, color: textDark),
                        decoration: InputDecoration(
                          hintText: 'https://drive.google.com/...',
                          hintStyle: const TextStyle(
                              fontSize: 13, color: textGrey),
                          prefixIcon: const Icon(Icons.link,
                              color: primaryBlue, size: 20),
                          filled: true,
                          fillColor: bgGrey,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: borderColor)),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: borderColor)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: primaryBlue, width: 1.5)),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Link tidak boleh kosong';
                          }
                          if (!v.contains('drive.google.com')) {
                            return 'Harus berupa link Google Drive yang valid';
                          }
                          return null;
                        },
                      ),
                    ]),
                  ),
                  const SizedBox(height: 24),

                  // ── Tombol submit ─────────────────────────────────
                  SizedBox(
                    width: double.infinity, height: 52,
                    child: ElevatedButton(
                      onPressed: _tanggalTerkunci ||
                              _isSubmitting ||
                              _isChecking
                          ? null
                          : _submitPermission,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          disabledBackgroundColor: borderColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2.5))
                          : Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                const Icon(
                                    Icons.send_rounded,
                                    size: 18, color: Colors.white),
                                const SizedBox(width: 8),
                                Text(
                                  'Kirim Pengajuan $_jenisPerizinan',
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white),
                                ),
                              ]),
                    ),
                  ),

                  // Catatan
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: lightBlue,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Row(children: [
                      Icon(Icons.info_outline,
                          color: primaryBlue, size: 16),
                      SizedBox(width: 8),
                      Expanded(child: Text(
                        'Pengajuan izin/sakit menggantikan kewajiban absen hari itu. '
                        'Jika sudah absen, izin tidak dapat diajukan untuk hari yang sama.',
                        style: TextStyle(
                            fontSize: 11,
                            color: primaryBlue,
                            height: 1.5),
                      )),
                    ]),
                  ),
                  const SizedBox(height: 32),
                ]),
              ),
            ),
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
}