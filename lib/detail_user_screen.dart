import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Tambahkan package intl di pubspec.yaml untuk format tanggal

class DetailUserScreen extends StatelessWidget {
  final Function(String) onNavigate;
  final Map<String, dynamic>? userData; // Menerima data dari ManageUserScreen

  const DetailUserScreen({Key? key, required this.onNavigate, this.userData})
      : super(key: key);

  // Helper untuk memformat Timestamp Firestore ke String
  String _formatDate(dynamic date) {
    if (date == null) return "-";
    if (date is Timestamp) {
      DateTime dt = date.toDate();
      return DateFormat('dd MMM yyyy').format(dt);
    }
    return date.toString();
  }

  @override
  Widget build(BuildContext context) {
    // Jika data kosong (prevent error)
    if (userData == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Data user tidak ditemukan"),
            TextButton(
              onPressed: () => onNavigate('Manajemen User'),
              child: const Text("Kembali"),
            )
          ],
        ),
      );
    }

    // Menghitung range periode magang jika ada
    String periodeStr = "-";
    if (userData!['periodeMagangMulai'] != null &&
        userData!['periodeMagangBerakhir'] != null) {
      periodeStr =
          "${_formatDate(userData!['periodeMagangMulai'])} - ${_formatDate(userData!['periodeMagangBerakhir'])}";
    }

    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, size: 28),
              onPressed: () => onNavigate('Manajemen User'),
            ),
            const SizedBox(width: 10),
            const Text("Detail User",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 30),
        Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
              ]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profil Foto (Menggunakan Avatar URL dari DB atau Inisial)
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: NetworkImage(userData!['photoUrl'] ??
                      "https://ui-avatars.com/api/?name=${userData!['nama']}&size=150&background=0066B3&color=fff"),
                ),
              ),
              const SizedBox(height: 30),

              _buildReadOnlyField("Nama Lengkap", userData!['nama'] ?? "-"),
              const SizedBox(height: 25),

              _buildReadOnlyField("Asal Kampus / Sekolah",
                  userData!['asalKampusSekolah'] ?? "-"),
              const SizedBox(height: 25),

              _buildReadOnlyField("Periode Magang", periodeStr),
              const SizedBox(height: 25),

              _buildReadOnlyField("No Telp / WA", userData!['noTelpWA'] ?? "-"),
              const SizedBox(height: 25),

              _buildReadOnlyField("Email", userData!['email'] ?? "-"),
              const SizedBox(height: 25),

              _buildReadOnlyField("Divisi", userData!['idDivisi'] ?? "-"),
              const SizedBox(height: 25),

              _buildReadOnlyField(
                  "Nama Dosen / Guru", userData!['namaDosenGuru'] ?? "-"),
              const SizedBox(height: 25),

              const Text("Dokumen / Pengantar",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),

              // Logika Tombol Dokumen
              userData!['docUrl'] != null && userData!['docUrl'] != ""
                  ? OutlinedButton.icon(
                      onPressed: () {
                        // Implementasi buka URL dokumen (misal: menggunakan url_launcher)
                        debugPrint("Membuka dokumen: ${userData!['docUrl']}");
                      },
                      icon: const Icon(Icons.insert_drive_file,
                          color: Color(0xFF0066B3)),
                      label: Text("Lihat Dokumen Terlampir",
                          style: const TextStyle(color: Color(0xFF0066B3))),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            vertical: 20, horizontal: 30),
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    )
                  : const Text("Tidak ada dokumen yang diunggah",
                      style: TextStyle(color: Colors.grey)),
            ],
          ),
        )
      ],
    );
  }

  // Widget khusus untuk detail (Read Only)
  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w500, color: Colors.grey)),
        const SizedBox(height: 10),
        TextField(
          readOnly: true,
          controller: TextEditingController(text: value),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          ),
        ),
      ],
    );
  }
}
