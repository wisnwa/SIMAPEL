import 'dart:convert'; // Tambahan untuk memproses Base64
import 'package:flutter/material.dart';

class ProfileAdminScreen extends StatelessWidget {
  final Map<String, dynamic>? userData;

  const ProfileAdminScreen({Key? key, this.userData}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (userData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: Colors.transparent, // Agar menyatu dengan layout utama
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    // --- BAGIAN FOTO PROFIL (FIXED) ---
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: const Color(0xFF0066B3),
                      backgroundImage: (userData!['photoBase64'] != null &&
                              userData!['photoBase64'] != "")
                          ? MemoryImage(base64Decode(userData!['photoBase64']))
                          : null,
                      child: (userData!['photoBase64'] == null ||
                              userData!['photoBase64'] == "")
                          ? Text(
                              userData!['nama']?[0].toUpperCase() ?? "?",
                              style: const TextStyle(
                                  fontSize: 32, color: Colors.white),
                            )
                          : null,
                    ),
                    // ----------------------------------
                    const SizedBox(height: 16),
                    Text(
                      userData!['nama'] ?? "Admin",
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const Text("Administrator System",
                        style: TextStyle(color: Colors.grey)),
                    const Divider(height: 40),
                    _buildDetailRow(Icons.email_outlined, "Email Address",
                        userData!['email'] ?? "-"),
                    _buildDetailRow(Icons.phone_android_outlined,
                        "Nomor Telepon / WA", userData!['noTelpWA'] ?? "-"),
                    _buildDetailRow(Icons.verified_user_outlined, "Role Akun",
                        userData!['role'] ?? "Admin"),
                    _buildDetailRow(Icons.lock_clock_outlined, "Keamanan",
                        "Password Terenkripsi"),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            Navigator.pushReplacementNamed(context, '/login'),
                        icon: const Icon(Icons.logout),
                        label: const Text("Keluar dari Sistem"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: const Color(0xFF0066B3), size: 20),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}
