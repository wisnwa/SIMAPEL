import 'package:flutter/material.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header dengan logo Pelindo
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Align(
                alignment: Alignment.topLeft,
                child: Image.asset(
                  'assets/gambar/gambar_1.png',
                  height: 40,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            // Konten utama yang dapat di-scroll jika overflow
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo dan teks SIMAPEL
                    Image.asset(
                      'assets/gambar/logosimapel1.jpg',
                      height: 90,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'SIMAPEL',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF003F88),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sistem Informasi Magang PELINDO',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 40),
                    // Menu dalam bentuk card minimalis
                    Container(
                      width: MediaQuery.of(context).size.width * 0.85,
                      padding: const EdgeInsets.symmetric(
                        vertical: 32,
                        horizontal: 24,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildMenuButton(
                            text: 'PENGAJUAN MAGANG',
                            icon: Icons.description_outlined,
                            color: const Color(0xFF0077B6),
                            onTap: () {
                              Navigator.pushNamed(context, '/form_pengajuan');
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildMenuButton(
                            text: 'TRACKING STATUS',
                            icon: Icons.timeline_outlined,
                            color: Colors.white,
                            textColor: const Color(0xFF0077B6),
                            borderColor: const Color(0xFF0077B6),
                            onTap: () {
                              Navigator.pushNamed(context, '/tracking');
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildMenuButton(
                            text: 'LOGIN',
                            icon: Icons.login_outlined,
                            color: const Color(0xFF00BFA6),
                            onTap: () {
                              Navigator.pushNamed(context,
                                  '/login'); // Navigasi ke halaman login
                            },
                          ),
                        ],
                      ),
                    ),
                    // Beri padding bawah agar tidak terlalu rapat dengan bawah layar
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuButton({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
    Color color = const Color(0xFF0077B6),
    Color textColor = Colors.white,
    Color? borderColor,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: borderColor != null
                ? BorderSide(color: borderColor, width: 1.5)
                : BorderSide.none,
          ),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
