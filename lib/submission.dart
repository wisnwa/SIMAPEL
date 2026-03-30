import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  // SEKARANG: Hanya menggunakan satu controller untuk periode magang
  final _periodeController = TextEditingController();
  final _telpController = TextEditingController();
  final _emailController = TextEditingController();
  final _dosenController = TextEditingController();

  String? _selectedDivisiId;
  bool _isSaving = false;

  static const Color primaryBlue = Color(0xFF0067AC);
  bool get _isMobile => MediaQuery.of(context).size.width < 700;

  // ── Date Range Picker (Logika Create User) ─────────────────────────────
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
  ];

  if (fields.any((c) => c.text.trim().isEmpty) || _selectedDivisiId == null) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Harap isi semua informasi formulir (termasuk pilihan Divisi)!'),
      backgroundColor: Colors.red,
    ));
    return;
  }

  setState(() => _isSaving = true);
  try {
    // Ambil nama divisi untuk isi pesan WA
    final divisiDoc = await FirebaseFirestore.instance
        .collection('divisi')
        .doc(_selectedDivisiId)
        .get();
    final namaDivisi = divisiDoc.data()?['namaDivisi'] ?? _selectedDivisiId;

    // Simpan ke Firestore
    await FirebaseFirestore.instance.collection('submissions').add({
      'asalKampus': _kampusController.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'direviewPada': null,
      'docUrl': 'Surat Pengantar',
      'email': _emailController.text.trim(),
      'idDivisi': _selectedDivisiId,
      'namaDosen': _dosenController.text.trim(),
      'nama': _namaController.text.trim(),
      'noTelpWA': _telpController.text.trim(),
      'periodeMagang': _periodeController.text,
      'photoUrl': '${_namaController.text.trim()}.jpg',
      'status': 'pending',
    });

    // Kirim notifikasi WA otomatis setelah simpan berhasil
    final noTelp = _telpController.text.trim();
    final nama = _namaController.text.trim();
    final tanggal = _periodeController.text;

    // Ambil template dari WaService jika ada, atau pakai default
    final pesan = WaService.templatePendaftaran.isNotEmpty
        ? WaService.pesanPendaftaran(
            nama: nama,
            divisi: namaDivisi,
            tanggal: tanggal,
          )
        : 'Halo $nama,\n\n'
          'Pendaftaran magang Anda di PELINDO telah kami terima.\n\n'
          'Detail Pengajuan:\n'
          '- Nama: $nama\n'
          '- Divisi: $namaDivisi\n'
          '- Periode: $tanggal\n\n'
          'Kami akan menghubungi Anda dalam 3-5 hari kerja.\n\n'
          'Terima kasih,\nTim SIMAPEL PELINDO';

    final hasilWa = await WaService.kirimPesan(
      nomorTujuan: noTelp,
      pesan: pesan,
    );

    print('Hasil kirim WA: $hasilWa');

    if (!mounted) return;
    _clearForm();
    _showSuccessDialog(waSuccess: hasilWa['success']);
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
    setState(() {
      _selectedDivisiId = null;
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
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Silakan menunggu konfirmasi dari kami. Status pengajuan dapat dicek pada menu Tracking Pengajuan Magang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.6, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                // Info notifikasi WA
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
                const Icon(Icons.check_circle, color: Colors.green, size: 100),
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
}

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
                child: Image.asset('assets/gambar/gambar_2.png', width: 340),
              ),
            ),
            if (!_isMobile)
              Positioned(
                bottom: 0,
                right: 0,
                child: Image.asset('assets/gambar/gambar_3.png', width: 220),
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
                        // UI GANTI: Menjadi satu field saja
                        _buildField(
                            'Pilih Periode Magang *', _periodeController,
                            isDate: true,
                            icon: Icons.date_range_outlined,
                            hint: 'Klik untuk pilih rentang tanggal'),

                        const SizedBox(height: 8),
                        _buildSectionTitle('Kontak & Divisi'),
                        const SizedBox(height: 12),
                        _isMobile
                            ? Column(children: [
                                _buildField('No. Telp / WA *', _telpController,
                                    hint: '08xx-xxxx-xxxx',
                                    icon: Icons.phone_outlined,
                                    keyboardType: TextInputType.phone),
                                _buildField('Email *', _emailController,
                                    hint: 'nama@email.com',
                                    icon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress),
                              ])
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                    Expanded(
                                        child: _buildField(
                                            'No. Telp / WA *', _telpController,
                                            hint: '08xx-xxxx-xxxx',
                                            icon: Icons.phone_outlined,
                                            keyboardType: TextInputType.phone)),
                                    const SizedBox(width: 16),
                                    Expanded(
                                        child: _buildField(
                                            'Email *', _emailController,
                                            hint: 'nama@email.com',
                                            icon: Icons.email_outlined,
                                            keyboardType:
                                                TextInputType.emailAddress)),
                                  ]),

                        _buildDivisiDropdownField(),

                        _buildField(
                            'Nama Dosen / Guru Pembimbing *', _dosenController,
                            hint: 'Nama lengkap pembimbing',
                            icon: Icons.supervisor_account_outlined),

                        const SizedBox(height: 8),
                        _buildSectionTitle('Dokumen'),
                        const SizedBox(height: 12),
                        _buildFileUploadField('Surat Pengantar / Dokumen *',
                            Icons.description_outlined),
                        const SizedBox(height: 12),
                        _buildFileUploadField(
                            'Foto Diri *', Icons.photo_camera_outlined),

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
                              elevation: 2,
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
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        letterSpacing: 0.8)),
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

  // ── UI Components (Header, SectionTitle, etc) ──────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: _isMobile ? 16 : 24,
        vertical: _isMobile ? 10 : 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.black12)),
      ),
      child: _isMobile
          ? Row(children: [
              Image.asset('assets/gambar/gambar_1.png', height: 32),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('FORM PENGAJUAN MAGANG',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              const SizedBox(width: 6),
              _menuUtamaBtn(compact: true),
            ])
          : Row(children: [
              Image.asset('assets/gambar/gambar_1.png', height: 40),
              const Expanded(
                child: Text('FORM PENGAJUAN MAGANG',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
              _menuUtamaBtn(compact: false),
            ]),
    );
  }

  Widget _menuUtamaBtn({required bool compact}) {
    return ElevatedButton(
      onPressed: () => Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LandingPage()),
        (route) => false,
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.lightBlue[300],
        foregroundColor: Colors.black,
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text('Menu Utama', style: TextStyle(fontSize: compact ? 12 : 14)),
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
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: LinearProgressIndicator(color: primaryBlue));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Text('Tidak ada data divisi',
                      style: TextStyle(color: Colors.red));
                }
                return DropdownButtonFormField<String>(
                  value: _selectedDivisiId,
                  hint: const Text('contoh: IT, HRD, Keuangan',
                      style: TextStyle(fontSize: 13, color: Color(0xFF9BA5B2))),
                  icon: const Icon(Icons.arrow_drop_down,
                      color: Color(0xFF6B7A8D)),
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.business_outlined,
                        size: 18, color: Color(0xFF6B7A8D)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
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
                        borderSide:
                            const BorderSide(color: primaryBlue, width: 1.5)),
                  ),
                  items: snapshot.data!.docs.map((doc) {
                    return DropdownMenuItem<String>(
                      value: doc.id,
                      child: Text(doc['namaDivisi'] ?? '',
                          style: const TextStyle(fontSize: 13)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedDivisiId = val);
                  },
                );
              }),
        ],
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl, {
    bool isDate = false,
    String? hint,
    IconData? icon,
    TextInputType? keyboardType,
  }) {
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
          onTap: isDate
              ? () => _selectDateRange(context)
              : null, // GANTI: Panggil Range Picker
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9BA5B2)),
            isDense: true,
            prefixIcon: icon != null
                ? Icon(icon, size: 18, color: const Color(0xFF6B7A8D))
                : null,
            suffixIcon: isDate
                ? const Icon(Icons.calendar_month,
                    size: 18, color: Color(0xFF6B7A8D))
                : null,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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

  Widget _buildFileUploadField(String label, IconData icon) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E2B3C))),
      const SizedBox(height: 8),
      InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F6FA),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFDDE3EE)),
          ),
          child: Row(children: [
            Icon(icon, size: 20, color: primaryBlue),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Klik untuk pilih file...',
                  style: TextStyle(fontSize: 13, color: Color(0xFF6B7A8D))),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: primaryBlue.withOpacity(0.3)),
              ),
              child: const Text('Pilih File',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: primaryBlue)),
            ),
          ]),
        ),
      ),
    ]);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _kampusController.dispose();
    _periodeController.dispose();
    _telpController.dispose();
    _emailController.dispose();
    _dosenController.dispose();
    super.dispose();
  }
}
