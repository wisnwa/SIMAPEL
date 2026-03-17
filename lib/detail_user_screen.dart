import 'dart:convert'; // Untuk decode Base64
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart'; // Pastikan package ini ada di pubspec.yaml

class DetailUserScreen extends StatelessWidget {
  final Function(String) onNavigate;
  final String userId;

  const DetailUserScreen(
      {Key? key, required this.onNavigate, required this.userId})
      : super(key: key);

  // --- FUNGSI BUKA LINK GOOGLE DRIVE ---
  Future<void> _openDriveLink(BuildContext context, String? url) async {
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Link tidak tersedia"),
            backgroundColor: Colors.orange),
      );
      return;
    }
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("Tidak dapat membuka link: $url"),
            backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Center(child: Text("Terjadi kesalahan"));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text("Data user tidak ditemukan"));
        }

        var userData = snapshot.data!.data() as Map<String, dynamic>;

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
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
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
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- PROFIL FOTO (Base64 Decoder) ---
                  Center(
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: (userData['photoBase64'] != null &&
                              userData['photoBase64'] != "")
                          ? MemoryImage(base64Decode(userData['photoBase64']))
                          : null,
                      child: (userData['photoBase64'] == null ||
                              userData['photoBase64'] == "")
                          ? const Icon(Icons.person,
                              size: 60, color: Colors.grey)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 30),

                  _buildReadOnlyField("Nama Lengkap", userData['nama'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "Asal Kampus / Sekolah", userData['asalKampus'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "Periode Magang", userData['periodeMagang'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "No Telp / WA", userData['noTelpWA'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField("Email", userData['email'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildDivisiField(userData['idDivisi']),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "Nama Dosen / Guru", userData['namaDosen'] ?? "-"),
                  const SizedBox(height: 25),

                  const Text("Dokumen / Pengantar",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),

                  // --- LOGIKA TOMBOL DOKUMEN (Link Drive) ---
                  userData['docUrl'] != null && userData['docUrl'] != ""
                      ? OutlinedButton.icon(
                          onPressed: () =>
                              _openDriveLink(context, userData['docUrl']),
                          icon:
                              const Icon(Icons.link, color: Color(0xFF0066B3)),
                          label: const Text("Buka Link Google Drive",
                              style: TextStyle(color: Color(0xFF0066B3))),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                vertical: 20, horizontal: 30),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        )
                      : const Text("Tidak ada link dokumen yang tersedia",
                          style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          ],
        );
      },
    );
  }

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

  Widget _buildDivisiField(String? idDivisi) {
    if (idDivisi == null || idDivisi == "-") {
      return _buildReadOnlyField("Divisi", "-");
    }

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('divisi')
          .where('idDivisi', isEqualTo: idDivisi)
          .limit(1)
          .get(),
      builder: (context, snapshot) {
        String nama = (snapshot.hasData && snapshot.data!.docs.isNotEmpty)
            ? (snapshot.data!.docs.first.data()
                    as Map<String, dynamic>)['namaDivisi'] ??
                idDivisi
            : (snapshot.connectionState == ConnectionState.waiting
                ? "Memuat..."
                : idDivisi);

        return _buildReadOnlyField("Divisi", nama);
      },
    );
  }
}
