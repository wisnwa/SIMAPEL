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
  
  // VARIABEL AAN: Untuk indikator loading saat mencari data
  bool _isLoading = false;

  @override
  void dispose() {
    _namaController.dispose();
    _telpController.dispose();
    super.dispose();
  }

  // --- LOGIKA BACKEND AAN DIMULAI ---
  void _handleSearch() async {
    String inputNama = _namaController.text.trim();
    String inputTelp = _telpController.text.trim();

    if (inputNama.isEmpty || inputTelp.isEmpty) {
      _showErrorSnackBar('Harap isi nama dan nomor telepon!');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Cari data di koleksi submissions berdasarkan Nama dan No Telp
      final querySub = await FirebaseFirestore.instance
          .collection('submissions')
          .where('namaLengkap', isEqualTo: inputNama)
          .where('noTelpWA', isEqualTo: inputTelp)
          .get();

      if (!mounted) return;

      if (querySub.docs.isEmpty) {
        setState(() => _isLoading = false);
        _showErrorSnackBar('Data pengajuan tidak ditemukan.');
        return;
      }

      // Ambil data submission pertama yang ditemukan
      var subData = querySub.docs.first.data();
      String idDivisi = subData['idDivisi'] ?? '';
      String namaDivisiTampil = idDivisi; // Default jika doc divisi tidak ketemu

      // 2. Ambil Nama Divisi dari koleksi 'divisi' (Relasi ID)
      if (idDivisi.isNotEmpty) {
        final divDoc = await FirebaseFirestore.instance
            .collection('divisi')
            .doc(idDivisi)
            .get();

        if (divDoc.exists) {
          // Mengambil field 'namaDivisi' dari koleksi divisi
          namaDivisiTampil = divDoc.data()?['namaDivisi'] ?? idDivisi;
        }
      }

      // 3. Konversi Tanggal 'dibuatPada'
      String tanggalFormatted = "-";
      if (subData['dibuatPada'] != null) {
        try {
          Timestamp t = subData['dibuatPada'] as Timestamp;
          tanggalFormatted = DateFormat('dd-MM-yyyy').format(t.toDate());
        } catch (e) {
          tanggalFormatted = subData['dibuatPada'].toString();
        }
      }

      // 4. Map ke Model HasilTracking
      final hasil = HasilTracking(
        nama: subData['namaLengkap'] ?? '',
        noTelp: subData['noTelpWA'] ?? '',
        tanggalPengajuan: tanggalFormatted,
        divisi: namaDivisiTampil,
        status: _mapStatus(subData['status'] ?? 'pending'),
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

  // Fungsi untuk menyamakan status dari Database ke UI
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
        // Jika status di DB sudah 'Proses', langsung kembalikan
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
  // --- LOGIKA BACKEND AAN SELESAI ---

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
                // Logo SIMAPEL
                Padding(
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
                ),

                // Kartu form
                Container(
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

                      const Text('Nama',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF4A5568))),
                      const SizedBox(height: 6),
                      _buildTextField(
                        controller: _namaController,
                        hint: 'Masukkan nama lengkap',
                        prefixIcon: Icons.person_outline,
                      ),
                      const SizedBox(height: 20),

                      const Text('No. Telepon / WA',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF4A5568))),
                      const SizedBox(height: 6),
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
                            // GABUNGAN UI VOX & BACKEND AAN
                            onPressed: _isLoading ? null : _handleSearch,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0077B6),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Cari',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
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