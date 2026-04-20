import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
// Import halaman LoginScreen milikmu agar bisa logout. Sesuaikan import ini.
import '../login_screen.dart'; 

class UserProfileScreen extends StatefulWidget {
  final String userId;
  const UserProfileScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? _userData;
  String _divisiName = 'Memuat...';
  bool _isLoading = true;
  
  // Inisialisasi ImagePicker
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(widget.userId).get();
      if (doc.exists) {
        _userData = doc.data();
        
        // Coba fetch nama divisi jika ada idDivisi
        if (_userData!['idDivisi'] != null) {
          final divDoc = await FirebaseFirestore.instance.collection('divisi').doc(_userData!['idDivisi']).get();
          if (divDoc.exists) {
            _divisiName = divDoc.data()?['namaDivisi'] ?? 'Unknown';
          } else {
            _divisiName = '-';
          }
        }
      }
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      debugPrint("Error loading profile: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleLogout() {
    // Navigasi ke halaman login dan hapus seluruh tumpukan halaman sebelumnya
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()), // Pastikan memanggil halaman aslimu
      (route) => false,
    );
  }

  Future<void> _pickAndUploadImage() async {
    try {
      // Buka galeri untuk memilih gambar, kompresi kualitas agar Base64 tidak terlalu besar
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 30, // Kualitas 30% untuk menghemat ukuran Firestore
        maxWidth: 500,
        maxHeight: 500,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        final String base64Image = base64Encode(bytes);

        // Update dokumen spesifik user (user_xxxx) di Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .update({'photoBase64': base64Image});

        // Update state lokal agar foto langsung berubah tanpa reload halaman
        setState(() {
          _userData!['photoBase64'] = base64Image;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto profil berhasil diperbarui')),
          );
        }
      }
    } catch (e) {
      debugPrint("Error upload image: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memperbarui foto profil')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      // --- APP BAR FIXED (TIDAK IKUT SCROLL) ---
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Profile", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildAvatar(),
              const SizedBox(height: 30),
              _buildInfoCard(),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _handleLogout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626), // Merah
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.logout, color: Colors.white),
                  label: const Text("Log Out", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
    );
  }

  Widget _buildAvatar() {
    ImageProvider profileImage = const AssetImage('assets/gambar/gambar_1.png');
    if (_userData != null && _userData!['photoBase64'] != null && _userData!['photoBase64'].toString().isNotEmpty) {
      try { profileImage = MemoryImage(base64Decode(_userData!['photoBase64'])); } catch (_) {}
    }

    return Center(
      child: GestureDetector(
        onTap: _pickAndUploadImage, // Panggil fungsi saat gambar ditekan
        child: Stack(
          alignment: Alignment.bottomRight, // Posisi icon kamera
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF0066B3), width: 4),
              ),
              child: CircleAvatar(
                radius: 60,
                backgroundImage: profileImage,
                backgroundColor: Colors.grey.shade300,
              ),
            ),
            // Indikator visual bahwa foto bisa diubah
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0066B3),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(8),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDDE3EE)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildInfoRow(Icons.person, "Nama Lengkap", _userData?['nama'] ?? '-'),
          const Divider(height: 24, color: Color(0xFFDDE3EE)),
          _buildInfoRow(Icons.business, "Divisi", _divisiName),
          const Divider(height: 24, color: Color(0xFFDDE3EE)),
          _buildInfoRow(Icons.school, "Universitas", _userData?['asalKampus'] ?? '-'),
          const Divider(height: 24, color: Color(0xFFDDE3EE)),
          _buildInfoRow(Icons.phone, "Nomor HP", _userData?['noTelpWA'] ?? '-'),
          const Divider(height: 24, color: Color(0xFFDDE3EE)),
          _buildInfoRow(Icons.email, "Email", _userData?['email'] ?? '-'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF0066B3), size: 22),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E2B3C))),
            ],
          ),
        ),
      ],
    );
  }
}