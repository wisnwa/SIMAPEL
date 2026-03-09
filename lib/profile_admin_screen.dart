import 'package:flutter/material.dart';

class ProfileAdminScreen extends StatelessWidget {
  const ProfileAdminScreen(
      {Key? key, required void Function(String route) onNavigate})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Profil Admin",
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0066B3)),
            ),
            const SizedBox(height: 20),
            Center(
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15)),
                child: Container(
                  width: 500,
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 60,
                        backgroundImage:
                            NetworkImage("https://ui-avatars.com/api/?name=User&size=150"),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        "Narendra Vox Wiguna",
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),

                      const Divider(height: 40),
                      _buildInfoRow(
                          Icons.email, "Email", "narendra.vox@pelindo.co.id"),
                      _buildInfoRow(
                          Icons.phone, "Telepon", "+62 812-3456-7890"),
                      _buildInfoRow(Icons.location_city, "Unit Kerja", "Admin"),
                      const SizedBox(height: 30),

                      // Tombol Logout di sini
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Navigasi balik ke Landing Page / Login
                            Navigator.pushReplacementNamed(context, '/');
                          },
                          icon: const Icon(Icons.logout, color: Colors.white),
                          label: const Text("Logout"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500)),
            ],
          )
        ],
      ),
    );
  }
}
