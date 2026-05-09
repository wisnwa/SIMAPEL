import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:simapel/landing_page.dart';
import 'package:simapel/services/wa_service.dart';

class FormPengajuanMagang extends StatefulWidget {
  const FormPengajuanMagang({super.key});

  @override
  State<FormPengajuanMagang> createState() => _FormPengajuanMagangState();
}

class _FormPengajuanMagangState extends State<FormPengajuanMagang> {
  final _namaController = TextEditingController();
  final _kampusController = TextEditingController();
  final _periodeController = TextEditingController();
  final _telpController = TextEditingController();
  final _emailController = TextEditingController();
  final _dosenController = TextEditingController();
  final _driveLinkController = TextEditingController();

  String? _selectedDivisiId;
  bool _isSaving = false;

  String? _base64Foto;
  String? _namaFileFoto;

  static const Color primaryBlue = Color(0xFF0067AC);
  bool get _isMobile => MediaQuery.of(context).size.width < 700;

  // ── Ambil Foto & Konversi ke Base64 ─────────────────────────────────
  Future<void> _ambilFoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _base64Foto = base64Encode(bytes);
          _namaFileFoto = image.name;
        });
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  // ── Date Range Picker ────────────────────────────────────────────────
  Future<void> _selectDateRange(BuildContext ctx) async {
    DateTimeRange? picked = await showDateRangePicker(
      context: ctx,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: primaryBlue),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _periodeController.text =
            '${picked.start.day}/${picked.start.month}/${picked.start.year} - '
            '${picked.end.day}/${picked.end.month}/${picked.end.year}';
      });
    }
  }

  // ── Simpan ke Firestore ───────────────────────────────────────────────
  Future<void> _simpanKeFirestore() async {
    final fields = [
      _namaController,
      _kampusController,
      _periodeController,
      _telpController,
      _emailController,
      _dosenController,
      _driveLinkController,
    ];

    if (fields.any((c) => c.text.trim().isEmpty) ||
        _selectedDivisiId == null ||
        _base64Foto == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Harap isi semua informasi dan lampirkan Foto Diri!'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final divisiDoc = await FirebaseFirestore.instance
          .collection('divisi')
          .doc(_selectedDivisiId)
          .get();

      final namaDivisi = divisiDoc.data()?['namaDivisi'] ?? _selectedDivisiId;

      await FirebaseFirestore.instance.collection('submissions').add({
        'asalKampus': _kampusController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'direviewPada': null,
        'docUrl': _driveLinkController.text.trim(),
        'email': _emailController.text.trim(),
        'idDivisi': _selectedDivisiId,
        'namaDosen': _dosenController.text.trim(),
        'nama': _namaController.text.trim(),
        'noTelpWA': _telpController.text.trim(),
        'periodeMagang': _periodeController.text,
        'photoBase64': _base64Foto,
        'status': 'pending',
      });

      final noTelp = _telpController.text.trim();
      final nama = _namaController.text.trim();
      final tanggal = _periodeController.text;

      final pesan = WaService.pesanPendaftaran(
        nama: nama,
        divisi: namaDivisi,
        tanggal: tanggal,
        noTelp: noTelp,
        institusi: _kampusController.text.trim(),
      );

      final hasilWa = await WaService.kirimPesan(
        nomorTujuan: noTelp,
        pesan: pesan,
        jenisPesan: 'pendaftaran',
        penerimaNama: nama,
      );

      if (!mounted) return;
      _clearForm();
      _showSuccessDialog(waSuccess: hasilWa['success'] ?? false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _clearForm() {
    _namaController.clear();
    _kampusController.clear();
    _periodeController.clear();
    _telpController.clear();
    _emailController.clear();
    _dosenController.clear();
    _driveLinkController.clear();
    setState(() {
      _selectedDivisiId = null;
      _base64Foto = null;
      _namaFileFoto = null;
    });
  }

  // ── Dialog Sukses ──────────────────────────────────────────────────────
  void _showSuccessDialog({bool waSuccess = false}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          padding: const EdgeInsets.all(28),
          constraints: const BoxConstraints(maxWidth: 500),
          child: _isMobile
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 72),
                  const SizedBox(height: 20),
                  const Text(
                    'Pengajuan Magang Berhasil!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Silakan menunggu konfirmasi dari kami. Status pengajuan dapat dicek pada menu Tracking Pengajuan Magang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13, height: 1.6, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: waSuccess
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: waSuccess
                            ? const Color(0xFF86EFAC)
                            : const Color(0xFFFCD34D),
                      ),
                    ),
                    child: Row(children: [
                      Icon(
                        waSuccess ? Icons.chat : Icons.warning_amber,
                        color: waSuccess
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFD97706),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          waSuccess
                              ? 'Notifikasi WhatsApp telah dikirim ke nomor Anda.'
                              : 'Notifikasi WhatsApp gagal dikirim. Pastikan nomor WA valid.',
                          style: TextStyle(
                            fontSize: 11,
                            color: waSuccess
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Kembali',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ])
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle,
                      color: Colors.green, size: 100),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pengajuan Magang Berhasil!',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Silakan menunggu konfirmasi dari kami. Status pengajuan dapat dicek pada menu Tracking Pengajuan Magang.',
                          style: TextStyle(
                              fontSize: 13, height: 1.6, color: Colors.black54),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: waSuccess
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: waSuccess
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFFFCD34D),
                            ),
                          ),
                          child: Row(children: [
                            Icon(
                              waSuccess ? Icons.chat : Icons.warning_amber,
                              color: waSuccess
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFFD97706),
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                waSuccess
                                    ? 'Notifikasi WhatsApp telah dikirim ke nomor Anda.'
                                    : 'Notifikasi WhatsApp gagal dikirim. Pastikan nomor WA valid.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: waSuccess
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFFD97706),
                                ),
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: SizedBox(
                            width: 130,
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryBlue,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Kembali',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
        ),
      ),
    );
  } // ← PENUTUP _showSuccessDialog

  // ── UI Helper Widgets ────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: _isMobile ? 16 : 24, vertical: _isMobile ? 10 : 12),
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Colors.black12))),
      child: Row(children: [
        const Icon(Icons.description, color: primaryBlue, size: 30),
        const Expanded(
            child: Text('FORM PENGAJUAN MAGANG',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
        ElevatedButton(
          onPressed: () => Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => const LandingPage())),
          style: ElevatedButton.styleFrom(
              backgroundColor: Colors.lightBlue[300],
              foregroundColor: Colors.black),
          child: const Text('Menu Utama'),
        )
      ]),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: primaryBlue)),
      const SizedBox(height: 4),
      Container(
          height: 2,
          width: 40,
          decoration: BoxDecoration(
              color: primaryBlue, borderRadius: BorderRadius.circular(2))),
    ]);
  }

  Widget _buildField(String label, TextEditingController ctrl,
      {bool isDate = false,
      String? hint,
      IconData? icon,
      TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E2B3C))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          readOnly: isDate,
          keyboardType: keyboardType,
          onTap: isDate ? () => _selectDateRange(context) : null,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9BA5B2)),
            isDense: true,
            prefixIcon: icon != null
                ? Icon(icon, size: 18, color: const Color(0xFF6B7A8D))
                : null,
            filled: true,
            fillColor: const Color(0xFFFAFBFC),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
          ),
        ),
      ]),
    );
  }

  Widget _buildDivisiDropdownField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pilih Divisi *',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E2B3C))),
          const SizedBox(height: 6),
          StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('divisi').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const LinearProgressIndicator();
                return DropdownButtonFormField<String>(
                  value: _selectedDivisiId,
                  items: snapshot.data!.docs
                      .map((doc) => DropdownMenuItem(
                          value: doc.id,
                          child: Text(doc['namaDivisi'] ?? '',
                              style: const TextStyle(fontSize: 13))))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedDivisiId = val),
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.business_outlined,
                        size: 18, color: Color(0xFF6B7A8D)),
                    filled: true,
                    fillColor: const Color(0xFFFAFBFC),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
                  ),
                );
              }),
        ],
      ),
    );
  }

  Widget _buildFileUploadField(String label, IconData icon,
      {VoidCallback? onTap, String? fileName}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E2B3C))),
      const SizedBox(height: 8),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F6FA),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color:
                    fileName != null ? primaryBlue : const Color(0xFFDDE3EE)),
          ),
          child: Row(children: [
            Icon(icon, size: 20, color: primaryBlue),
            const SizedBox(width: 12),
            Expanded(
                child: Text(fileName ?? 'Klik untuk pilih foto...',
                    style: TextStyle(
                        fontSize: 13,
                        color: fileName != null
                            ? Colors.black87
                            : const Color(0xFF6B7A8D)))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6)),
              child: Text(fileName != null ? 'Terpilih' : 'Pilih File',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue)),
            ),
          ]),
        ),
      ),
    ]);
  }

  // ── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final hPad = _isMobile ? 20.0 : 80.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: Stack(children: [
            Center(
              child: Opacity(
                opacity: 0.07,
                child: Image.asset('assets/gambar/gambar_2.png',
                    width: 340,
                    errorBuilder: (c, e, s) => const Icon(Icons.business,
                        size: 100, color: Colors.grey)),
              ),
            ),
            SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle('Data Pribadi'),
                        const SizedBox(height: 12),
                        _buildField('Nama Lengkap *', _namaController,
                            hint: 'Masukkan nama lengkap Anda',
                            icon: Icons.person_outline),
                        _buildField(
                            'Asal Kampus / Sekolah *', _kampusController,
                            hint: 'Universitas / SMA / SMK',
                            icon: Icons.school_outlined),
                        const SizedBox(height: 8),
                        _buildSectionTitle('Periode Magang'),
                        const SizedBox(height: 12),
                        _buildField(
                            'Pilih Periode Magang *', _periodeController,
                            isDate: true,
                            icon: Icons.date_range_outlined,
                            hint: 'Klik untuk pilih rentang tanggal'),
                        const SizedBox(height: 8),
                        _buildSectionTitle('Kontak & Divisi'),
                        const SizedBox(height: 12),
                        if (_isMobile) ...[
                          _buildField('No. Telp / WA *', _telpController,
                              hint: '08xx-xxxx-xxxx',
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone),
                          _buildField('Email *', _emailController,
                              hint: 'nama@email.com',
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress),
                        ] else ...[
                          Row(children: [
                            Expanded(
                                child: _buildField(
                                    'No. Telp / WA *', _telpController,
                                    hint: '08xx-xxxx-xxxx',
                                    icon: Icons.phone_outlined,
                                    keyboardType: TextInputType.phone)),
                            const SizedBox(width: 16),
                            Expanded(
                                child: _buildField('Email *', _emailController,
                                    hint: 'nama@email.com',
                                    icon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress)),
                          ]),
                        ],
                        _buildDivisiDropdownField(),
                        _buildField(
                            'Nama Dosen / Guru Pembimbing *', _dosenController,
                            hint: 'Nama lengkap pembimbing',
                            icon: Icons.supervisor_account_outlined),
                        const SizedBox(height: 8),
                        _buildSectionTitle('Dokumen'),
                        const SizedBox(height: 12),
                        _buildField('Link Google Drive (Surat Pengantar) *',
                            _driveLinkController,
                            hint: 'Paste link sharing Google Drive di sini',
                            icon: Icons.link_rounded),
                        const SizedBox(height: 12),
                        _buildFileUploadField(
                          'Foto Diri *',
                          Icons.photo_camera_outlined,
                          onTap: _ambilFoto,
                          fileName: _namaFileFoto,
                        ),
                        const SizedBox(height: 36),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _simpanKeFirestore,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryBlue,
                              disabledBackgroundColor:
                                  primaryBlue.withOpacity(0.6),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2.5))
                                : const Text('AJUKAN SEKARANG',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ]),
                ),
              ),
            ),
          ]),
        ),
        Container(height: 30, color: primaryBlue),
      ]),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _kampusController.dispose();
    _periodeController.dispose();
    _telpController.dispose();
    _emailController.dispose();
    _dosenController.dispose();
    _driveLinkController.dispose();
    super.dispose();
  }
}
