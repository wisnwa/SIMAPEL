import 'package:flutter/material.dart';

class DetailUserScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const DetailUserScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
            const Text("Detail User", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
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
                  backgroundImage: const NetworkImage("https://ui-avatars.com/api/?name=User&size=150"),
                ),
              ),
              const SizedBox(height: 30),
              
              _buildReadOnlyField("Nama Lengkap", "Aan Setiawan"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Asal Kampus / Sekolah", "Universitas Airlangga"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Periode Magang", "10 Jan 2026 - 10 Jul 2026"),
              const SizedBox(height: 25),
              _buildReadOnlyField("No Telp / WA", "081234567890"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Email", "aan.setiawan@example.com"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Divisi", "Teknologi Informasi (IT)"),
              const SizedBox(height: 25),
              _buildReadOnlyField("Nama Dosen / Guru", "Dr. Budi Santoso, M.Kom"),
              const SizedBox(height: 25),
              
              const Text("Dokumen / Pengantar", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {}, // Logika download dokumen
                icon: const Icon(Icons.download, color: Color(0xFF0066B3)),
                label: const Text("Download Proposal.pdf", style: TextStyle(color: Color(0xFF0066B3))),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 30),
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        )
      ],
    );
  }

  // Widget khusus untuk detail (Read Only, warna background abu-abu agar terlihat tidak bisa diedit)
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