import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart'; // Import Image Picker
import 'dart:convert';

class ProfileAdminScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String? userId; // Tambahkan userId untuk query ke Firestore

  const ProfileAdminScreen({Key? key, this.userData, this.userId}) : super(key: key);

  @override
  State<ProfileAdminScreen> createState() => _ProfileAdminScreenState();
}

class _ProfileAdminScreenState extends State<ProfileAdminScreen> {
  final ImagePicker _picker = ImagePicker();
  late Map<String, dynamic> _localUserData; // Gunakan state lokal agar UI ter-update

  @override
  void initState() {
    super.initState();
    // Copy data dari parent ke lokal variabel
    _localUserData = Map<String, dynamic>.from(widget.userData ?? {});
  }

  Future<void> _pickAndUploadImage() async {
    if (widget.userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal: Document ID (userId) admin tidak ditemukan')),
      );
      return;
    }

    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 30,
        maxWidth: 500,
        maxHeight: 500,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        final String base64Image = base64Encode(bytes);

        // Update dokumen spesifik admin (admin_xxxx)
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .update({'photoBase64': base64Image});

        // Trigger rebuild UI
        setState(() {
          _localUserData['photoBase64'] = base64Image;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto profil admin berhasil diperbarui')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memperbarui foto profil admin')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // --- TAMBAHKAN BLOK INI DI SINI ---
    MemoryImage? profileImage;
    bool hasValidImage = false;

    if (_localUserData['photoBase64'] != null && 
        _localUserData['photoBase64'].toString().length > 10) {
      try {
        profileImage = MemoryImage(base64Decode(_localUserData['photoBase64']));
        hasValidImage = true;
      } catch (_) {
        hasValidImage = false;
      }
    }
    // ----------------------------------

    return Scaffold(
      backgroundColor: Colors.transparent,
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
                    GestureDetector(
                      onTap: _pickAndUploadImage,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: const Color(0xFF0066B3),
                            // UBAH BAGIAN INI
                            backgroundImage: profileImage,
                            child: !hasValidImage
                                ? Text(
                                    _localUserData['nama']?[0].toUpperCase() ?? "?",
                                    style: const TextStyle(
                                        fontSize: 32, color: Colors.white),
                                  )
                                : null,
                          ),
                          Container(
                            decoration: const BoxDecoration(
                              color: Color(0xFF0066B3),
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(6),
                            child: const Icon(Icons.edit, color: Colors.white, size: 16),
                          ),
                        ],
                      ),
                    ),
                    // ----------------------------------
                    const SizedBox(height: 16),
                    Text(
                      _localUserData['nama'] ?? "Admin",
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const Text("Administrator System",
                        style: TextStyle(color: Colors.grey)),
                    const Divider(height: 40),
                    _buildDetailRow(Icons.email_outlined, "Email Address",
                        _localUserData['email'] ?? "-"),
                    _buildDetailRow(Icons.phone_android_outlined,
                        "Nomor Telepon / WA", _localUserData['noTelpWA'] ?? "-"),
                    _buildDetailRow(Icons.verified_user_outlined, "Role Akun",
                        _localUserData['role'] ?? "Admin"),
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
