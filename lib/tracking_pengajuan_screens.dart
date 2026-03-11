import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:simapel/hasil_tracking_screens.dart';

class TrackingPengajuanScreen extends StatefulWidget {
  const TrackingPengajuanScreen({super.key});

  @override
  State<TrackingPengajuanScreen> createState() =>
      _TrackingPengajuanScreenState();
}

class _TrackingPengajuanScreenState extends State<TrackingPengajuanScreen> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _telpController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _namaController.dispose();
    _telpController.dispose();
    super.dispose();
  }

  // --- LOGIKA BACKEND DIUPDATE ---
  void _handleSearch() async {
    String inputNama = _namaController.text.trim();
    String inputTelp = _telpController.text.trim();

    if (inputNama.isEmpty || inputTelp.isEmpty) {
      _showErrorSnackBar('Harap isi nama dan nomor telepon!');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Cari data berdasarkan Nama dan No Telp (Tetap Sama)
      final querySub = await FirebaseFirestore.instance
          .collection('submissions')
          .where('nama', isEqualTo: inputNama)
          .where('noTelpWA', isEqualTo: inputTelp)
          .get();

      if (!mounted) return;

      if (querySub.docs.isEmpty) {
        setState(() => _isLoading = false);
        _showErrorSnackBar('Data pengajuan tidak ditemukan.');
        return;
      }

      var subData = querySub.docs.first.data();
      String idDivisi = subData['idDivisi'] ?? '';
      String namaDivisiTampil = idDivisi;

      // 2. Ambil Nama Divisi (Relasi)
      if (idDivisi.isNotEmpty) {
        final divDoc = await FirebaseFirestore.instance
            .collection('divisi')
            .doc(idDivisi)
            .get();

        if (divDoc.exists) {
          namaDivisiTampil = divDoc.data()?['namaDivisi'] ?? idDivisi;
        }
      }

      // 3. Format Tanggal Pembuatan Pengajuan (CreatedAt)
      String tanggalFormatted = "-";
      if (subData['createdAt'] != null) {
        try {
          Timestamp t = subData['createdAt'] as Timestamp;
          tanggalFormatted = DateFormat('dd-MM-yyyy').format(t.toDate());
        } catch (e) {
          tanggalFormatted = subData['createdAt'].toString();
        }
      }

      // 4. Map ke Model HasilTracking
      // SINKRONISASI: Kita mengambil 'periodeMagang' yang baru saja kita simpan sebagai 1 field
      final hasil = HasilTracking(
        nama: subData['nama'] ?? '',
        noTelp: subData['noTelpWA'] ?? '',
        tanggalPengajuan: tanggalFormatted, // Ini tanggal saat dia klik submit
        divisi: namaDivisiTampil,
        status: _mapStatus(subData['status'] ?? 'pending'),
        // Jika model HasilTracking Anda memiliki field periode, Anda bisa menambahkannya di sini:
        // periode: subData['periodeMagang'] ?? '-',
      );

      setState(() => _isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => HasilTrackingScreen(data: hasil)),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Terjadi kesalahan database: $e');
    }
  }

  String _mapStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Proses';
      case 'diterima':
      case 'approved':
        return 'Diterima';
      case 'ditolak':
      case 'rejected':
        return 'Ditolak';
      default:
        return status;
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange[800],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLogo(),
                _buildFormCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Container(
        height: 100,
        width: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Image.asset(
            'assets/gambar/logosimapel.jpeg',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.directions_boat_rounded,
              color: Color(0xFF003F88),
              size: 44,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 500),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'Tracking Pengajuan Magang',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E2B3C),
              ),
            ),
          ),
          const SizedBox(height: 28),
          _labelField('Nama'),
          _buildTextField(
            controller: _namaController,
            hint: 'Masukkan nama lengkap',
            prefixIcon: Icons.person_outline,
          ),
          const SizedBox(height: 20),
          _labelField('No. Telepon / WA'),
          _buildTextField(
            controller: _telpController,
            hint: 'Masukkan nomor telepon',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 32),
          Center(
            child: SizedBox(
              width: 160,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleSearch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0077B6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Cari',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _labelField(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF4A5568))),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      title: const Text(
        'TRACKING PENGAJUAN MAGANG',
        style: TextStyle(
          color: Color(0xFF1E2B3C),
          fontWeight: FontWeight.w600,
          fontSize: 14,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData prefixIcon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        prefixIcon: Icon(prefixIcon, size: 20, color: const Color(0xFF94A3B8)),
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF0077B6), width: 1.5),
        ),
      ),
      style: const TextStyle(fontSize: 14, color: Color(0xFF1E2B3C)),
    );
  }
}
