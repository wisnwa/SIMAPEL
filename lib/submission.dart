import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:simapel/landing_page.dart';
// Ganti baris di bawah ini dengan lokasi file Landing Page Anda yang sebenarnya
// import 'package:your_project_name/landing_page.dart';

class FormPengajuanMagang extends StatefulWidget {
  const FormPengajuanMagang({super.key});

  @override
  State<FormPengajuanMagang> createState() => _FormPengajuanMagangState();
}

class _FormPengajuanMagangState extends State<FormPengajuanMagang> {
  // 1. Controller untuk menangkap input
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _kampusController = TextEditingController();
  final TextEditingController _mulaiController = TextEditingController();
  final TextEditingController _selesaiController = TextEditingController();
  final TextEditingController _telpController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _divisiController = TextEditingController();
  final TextEditingController _dosenController = TextEditingController();

  // 2. Fungsi untuk memunculkan Kalender (Date Picker)
  Future<void> _selectDate(
      BuildContext context, TextEditingController controller) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0067AC),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        controller.text =
            "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}";
      });
    }
  }

  // 3. Fungsi Notifikasi Sukses
  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
          child: Container(
            padding: const EdgeInsets.all(30),
            width: 600,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Colors.greenAccent,
                  size: 120,
                ),
                const SizedBox(width: 30),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Pengajuan Magang Berhasil silahkan menunggu konfirmasi dari kami yaa, untuk pengecekan status pengajuan dapat di akses pada menu Tracking Pengajuan Magang. Terima kasih.",
                        style: TextStyle(fontSize: 16, height: 1.5),
                      ),
                      const SizedBox(height: 25),
                      Center(
                        child: SizedBox(
                          width: 120,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0067AC),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5)),
                            ),
                            child: const Text("Kembali",
                                style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 4. Fungsi Simpan ke Firestore
  Future<void> simpanKeFirestore() async {
    if (_namaController.text.isEmpty ||
        _kampusController.text.isEmpty ||
        _mulaiController.text.isEmpty ||
        _selesaiController.text.isEmpty ||
        _telpController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _divisiController.text.isEmpty ||
        _dosenController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Harap isi semua informasi formulir!"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      await FirebaseFirestore.instance.collection('submissions').add({
        'asalKampusSekolah': _kampusController.text,
        'dibuatPada': FieldValue.serverTimestamp(),
        'direviewPada': null,
        'docUrl': "Surat Pengantar",
        'email': _emailController.text,
        'idDivisi': _divisiController.text,
        'namaDosenGuru': _dosenController.text,
        'namaLengkap': _namaController.text,
        'noTelpWA': _telpController.text,
        'periodeMagangBerakhir': _selesaiController.text,
        'periodeMagangMulai': _mulaiController.text,
        'photoUrl': "${_namaController.text}.jpg",
        'status': "pending",
      });

      if (!mounted) return;
      Navigator.pop(context); // Tutup Loading

      _showSuccessDialog();
      _clearForm();
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal mengirim: $e")),
      );
    }
  }

  void _clearForm() {
    _namaController.clear();
    _kampusController.clear();
    _mulaiController.clear();
    _selesaiController.clear();
    _telpController.clear();
    _emailController.clear();
    _divisiController.clear();
    _dosenController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.black12))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Image.asset('assets/gambar/gambar_1.png', height: 40),
                const Text('FORM PENGAJUAN MAGANG',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),

                // TOMBOL MENU UTAMA YANG DIPERBARUI
                ElevatedButton(
                  onPressed: () {
                    // Mengarahkan ke LandingPage dan menghapus tumpukan sebelumnya
                    // Pastikan Anda sudah membuat class LandingPage()
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const LandingPage()),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightBlue[300],
                      foregroundColor: Colors.black),
                  child: const Text('Menu Utama'),
                ),
              ],
            ),
          ),

          // Main Content
          Expanded(
            child: Stack(
              children: [
                Center(
                  child: Opacity(
                    opacity: 0.1,
                    child:
                        Image.asset('assets/gambar/gambar_2.png', width: 400),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Image.asset('assets/gambar/gambar_3.png', width: 250),
                ),
                SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 100, vertical: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField("Nama Lengkap", _namaController),
                      _buildTextField(
                          "Asal Kampus/ Sekolah", _kampusController),
                      Row(
                        children: [
                          Expanded(
                              child: _buildTextField(
                                  "Periode Magang Mulai", _mulaiController,
                                  isDate: true)),
                          const SizedBox(width: 15),
                          Expanded(
                              child: _buildTextField(
                                  "Periode Magang Berakhir", _selesaiController,
                                  isDate: true)),
                        ],
                      ),
                      _buildTextField("No Telp/WA", _telpController),
                      _buildTextField("Email", _emailController),
                      _buildTextField("Pilih Divisi", _divisiController),
                      _buildTextField("Nama Dosen/ Guru", _dosenController),
                      const SizedBox(height: 15),
                      _buildFileUploadField("Upload Dokumen/ Pengantar :"),
                      const SizedBox(height: 10),
                      _buildFileUploadField("Upload Foto :"),
                      const SizedBox(height: 40),
                      Center(
                        child: SizedBox(
                          width: 250,
                          child: ElevatedButton(
                            onPressed: simpanKeFirestore,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0067AC),
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('AJUKAN SEKARANG',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(height: 30, color: const Color(0xFF0067AC)),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller,
      {bool isDate = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 5),
          TextField(
            controller: controller,
            readOnly: isDate,
            onTap: isDate ? () => _selectDate(context, controller) : null,
            decoration: InputDecoration(
              isDense: true,
              suffixIcon: isDate
                  ? const Icon(Icons.calendar_month, color: Colors.grey)
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: Colors.black12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileUploadField(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 5),
        OutlinedButton.icon(
          onPressed: () {
            // Logika pilih file bisa ditambahkan di sini
          },
          icon: const Icon(Icons.upload_file, size: 18),
          label: const Text('Select File'),
          style: OutlinedButton.styleFrom(
              backgroundColor: Colors.grey[100],
              foregroundColor: Colors.black87),
        ),
      ],
    );
  }
}
