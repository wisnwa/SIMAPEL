import 'package:flutter/material.dart';

class DetailPermohonanScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const DetailPermohonanScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, size: 28),
              onPressed: () => onNavigate('Permohonan Magang'), // Kembali ke tabel Permohonan
            ),
            const SizedBox(width: 10),
            const Text("Detail Pendaftar Magang", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 30),

        Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dummy data profil foto
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: const NetworkImage("https://ui-avatars.com/api/?name=User&size=150"), // Gambar dummy acak
                ),
              ),
              const SizedBox(height: 30),
              
              _buildReadOnlyField("Nama Lengkap", "Budi Santoso"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Asal Kampus / Sekolah", "Institut Teknologi Sepuluh Nopember"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Periode Magang", "01 Mar 2026 - 01 Sep 2026"),
              const SizedBox(height: 25),
              _buildReadOnlyField("No Telp / WA", "08111222333"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Email", "budi.santoso@example.com"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Divisi", "Teknologi Informasi (IT)"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Nama Dosen / Guru", "Prof. Rina Suryani"),
              const SizedBox(height: 25),
              
              const Text("Dokumen / Pengantar", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {}, // Logika download dokumen
                icon: const Icon(Icons.download, color: Color(0xFF0066B3)),
                label: const Text("Download Pengantar_Magang.pdf", style: TextStyle(color: Color(0xFF0066B3))),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 30),
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              
              const SizedBox(height: 50),
              // TOMBOL AKSI (TOLAK & SETUJU)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      // Logika jika ditolak, lalu kembali ke halaman list
                      onNavigate('Permohonan Magang'); 
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                    ),
                    child: const Text("Tolak", style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton(
                    onPressed: () {
                      // Logika jika disetujui, lalu kembali ke halaman list
                      onNavigate('Permohonan Magang'); 
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0066B3),
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                    ),
                    child: const Text("Setuju", style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ],
              )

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
        Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.grey)),
        const SizedBox(height: 10),
        TextField(
          readOnly: true,
          controller: TextEditingController(text: value),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          ),
        ),
      ],
    );
  }
}