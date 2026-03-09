import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:simapel/landing_page.dart';

class FormPengajuanMagang extends StatefulWidget {
  const FormPengajuanMagang({super.key});

  @override
  State<FormPengajuanMagang> createState() => _FormPengajuanMagangState();
}

class _FormPengajuanMagangState extends State<FormPengajuanMagang> {
  final _namaController    = TextEditingController();
  final _kampusController  = TextEditingController();
  final _mulaiController   = TextEditingController();
  final _selesaiController = TextEditingController();
  final _telpController    = TextEditingController();
  final _emailController   = TextEditingController();
  final _dosenController   = TextEditingController();

  // VARIABEL AAN: Untuk menampung ID Divisi dari Dropdown Firestore
  String? _selectedDivisiId;

  bool _isSaving = false;

  // ── Warna ──────────────────────────────────────────────────────────────
  static const Color primaryBlue = Color(0xFF0067AC);

  bool get _isMobile => MediaQuery.of(context).size.width < 700;

  // ── Date Picker ────────────────────────────────────────────────────────
  Future<void> _selectDate(BuildContext ctx, TextEditingController ctrl) async {
    final picked = await showDatePicker(
      context: ctx,
      initialDate: DateTime.now(),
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
        ctrl.text =
            '${picked.day.toString().padLeft(2, '0')}-'
            '${picked.month.toString().padLeft(2, '0')}-'
            '${picked.year}';
      });
    }
  }

  // ── Dialog Sukses ──────────────────────────────────────────────────────
  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          padding: const EdgeInsets.all(28),
          constraints: const BoxConstraints(maxWidth: 500),
          child: _isMobile
              // Mobile: ikon di atas, teks di bawah
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 72),
                  const SizedBox(height: 20),
                  const Text(
                    'Pengajuan Magang Berhasil! Silakan menunggu konfirmasi dari kami. '
                    'Status pengajuan dapat dicek pada menu Tracking Pengajuan Magang. Terima kasih.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.6),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Kembali', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ])
              // Desktop: ikon kiri, teks kanan
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 100),
                  const SizedBox(width: 24),
                  Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text(
                      'Pengajuan Magang Berhasil! Silakan menunggu konfirmasi dari kami. '
                      'Status pengajuan dapat dicek pada menu Tracking Pengajuan Magang. Terima kasih.',
                      style: TextStyle(fontSize: 15, height: 1.6),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: SizedBox(
                        width: 130,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryBlue,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Kembali', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ),
                  ])),
                ]),
        ),
      ),
    );
  }

  // ── Simpan ke Firestore (MENGGUNAKAN LOGIKA AAN) ────────────────────────
  Future<void> _simpanKeFirestore() async {
    final fields = [
      _namaController, _kampusController, _mulaiController,
      _selesaiController, _telpController, _emailController,
      _dosenController,
    ];
    
    // Validasi input termasuk dropdown divisi (Logika Aan)
    if (fields.any((c) => c.text.trim().isEmpty) || _selectedDivisiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Harap isi semua informasi formulir (termasuk pilihan Divisi)!'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('submissions').add({
        'asalKampusSekolah':    _kampusController.text.trim(),
        'dibuatPada':           FieldValue.serverTimestamp(),
        'direviewPada':         null,
        'docUrl':               'Surat Pengantar',
        'email':                _emailController.text.trim(),
        'idDivisi':             _selectedDivisiId, // Diambil dari Dropdown Aan
        'namaDosenGuru':        _dosenController.text.trim(),
        'namaLengkap':          _namaController.text.trim(),
        'noTelpWA':             _telpController.text.trim(),
        'periodeMagangBerakhir': _selesaiController.text,
        'periodeMagangMulai':   _mulaiController.text,
        'photoUrl':             '${_namaController.text.trim()}.jpg',
        'status':               'pending',
      });

      if (!mounted) return;
      _clearForm();
      _showSuccessDialog();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _clearForm() {
    _namaController.clear();    _kampusController.clear();
    _mulaiController.clear();   _selesaiController.clear();
    _telpController.clear();    _emailController.clear();
    _dosenController.clear();
    setState(() {
      _selectedDivisiId = null; // Reset Dropdown Aan
    });
  }

  // ── BUILD ──────────────────────────────────────────────────────────────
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
                bottom: 0, right: 0,
                child: Image.asset('assets/gambar/gambar_3.png', width: 220),
              ),
            SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _buildSectionTitle('Data Pribadi'),
                    const SizedBox(height: 12),
                    _buildField('Nama Lengkap *', _namaController,
                        hint: 'Masukkan nama lengkap Anda',
                        icon: Icons.person_outline),
                    _buildField('Asal Kampus / Sekolah *', _kampusController,
                        hint: 'Universitas / SMA / SMK',
                        icon: Icons.school_outlined),

                    const SizedBox(height: 8),
                    _buildSectionTitle('Periode Magang'),
                    const SizedBox(height: 12),
                    _isMobile
                        ? Column(children: [
                            _buildField('Tanggal Mulai *', _mulaiController,
                                isDate: true, icon: Icons.calendar_today_outlined),
                            _buildField('Tanggal Berakhir *', _selesaiController,
                                isDate: true, icon: Icons.event_outlined),
                          ])
                        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: _buildField('Tanggal Mulai *', _mulaiController,
                                isDate: true, icon: Icons.calendar_today_outlined)),
                            const SizedBox(width: 16),
                            Expanded(child: _buildField('Tanggal Berakhir *', _selesaiController,
                                isDate: true, icon: Icons.event_outlined)),
                          ]),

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
                        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: _buildField('No. Telp / WA *', _telpController,
                                hint: '08xx-xxxx-xxxx',
                                icon: Icons.phone_outlined,
                                keyboardType: TextInputType.phone)),
                            const SizedBox(width: 16),
                            Expanded(child: _buildField('Email *', _emailController,
                                hint: 'nama@email.com',
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress)),
                          ]),

                    // GANTI: Widget Dropdown Dinamis dari Firestore ala Aan yang dibungkus UI Vox
                    _buildDivisiDropdownField(),
                    
                    _buildField('Nama Dosen / Guru Pembimbing *', _dosenController,
                        hint: 'Nama lengkap pembimbing',
                        icon: Icons.supervisor_account_outlined),

                    const SizedBox(height: 8),
                    _buildSectionTitle('Dokumen'),
                    const SizedBox(height: 12),
                    _buildFileUploadField('Surat Pengantar / Dokumen *', Icons.description_outlined),
                    const SizedBox(height: 12),
                    _buildFileUploadField('Foto Diri *', Icons.photo_camera_outlined),

                    const SizedBox(height: 36),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _simpanKeFirestore,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          disabledBackgroundColor: primaryBlue.withOpacity(0.6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 2,
                        ),
                        child: _isSaving
                            ? const SizedBox(width: 22, height: 22,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Text('AJUKAN SEKARANG',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15,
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

  // ── Header ─────────────────────────────────────────────────────────────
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
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              const SizedBox(width: 6),
              _menuUtamaBtn(compact: true),
            ])
          : Row(children: [
              Image.asset('assets/gambar/gambar_1.png', height: 40),
              const Expanded(
                child: Text('FORM PENGAJUAN MAGANG',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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

  // ── Section title ───────────────────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: primaryBlue)),
      const SizedBox(height: 4),
      Container(height: 2, width: 40, decoration: BoxDecoration(color: primaryBlue, borderRadius: BorderRadius.circular(2))),
    ]);
  }

  // ── DROPDOWN DIVISI (GABUNGAN UI VOX & BACKEND AAN) ────────────────────
  Widget _buildDivisiDropdownField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pilih Divisi *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E2B3C))),
          const SizedBox(height: 6),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('divisi').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: LinearProgressIndicator(color: primaryBlue));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Text('Tidak ada data divisi', style: TextStyle(color: Colors.red));
              }
              return DropdownButtonFormField<String>(
                value: _selectedDivisiId,
                hint: const Text('contoh: IT, HRD, Keuangan', style: TextStyle(fontSize: 13, color: Color(0xFF9BA5B2))),
                icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF6B7A8D)),
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.business_outlined, size: 18, color: Color(0xFF6B7A8D)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  filled: true,
                  fillColor: const Color(0xFFFAFBFC),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
                ),
                items: snapshot.data!.docs.map((doc) {
                  return DropdownMenuItem<String>(
                    value: doc.id,
                    child: Text(doc['namaDivisi'] ?? '', style: const TextStyle(fontSize: 13)),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedDivisiId = val;
                  });
                },
              );
            }
          ),
        ],
      ),
    );
  }

  // ── Field input biasa ───────────────────────────────────────────────────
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
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E2B3C))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          readOnly: isDate,
          keyboardType: keyboardType,
          onTap: isDate ? () => _selectDate(context, ctrl) : null,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9BA5B2)),
            isDense: true,
            prefixIcon: icon != null ? Icon(icon, size: 18, color: const Color(0xFF6B7A8D)) : null,
            suffixIcon: isDate
                ? const Icon(Icons.calendar_month, size: 18, color: Color(0xFF6B7A8D))
                : null,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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

  // ── File upload field ────────────────────────────────────────────────────
  Widget _buildFileUploadField(String label, IconData icon) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E2B3C))),
      const SizedBox(height: 8),
      InkWell(
        onTap: () {
          // TODO: tambahkan logika file picker
        },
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
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: primaryBlue)),
            ),
          ]),
        ),
      ),
    ]);
  }

  @override
  void dispose() {
    _namaController.dispose();    _kampusController.dispose();
    _mulaiController.dispose();   _selesaiController.dispose();
    _telpController.dispose();    _emailController.dispose();
    _dosenController.dispose();
    super.dispose();
  }
}