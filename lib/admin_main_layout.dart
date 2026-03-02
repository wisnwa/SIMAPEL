import 'package:flutter/material.dart';
import 'create_divisi_screen.dart';
import 'dahsboard_screen.dart';
import 'manage_divisi_screen.dart';
import 'manage_user_screen.dart';
import 'create_user_screen.dart';
import 'detail_user_screen.dart';
import 'manage_pendaftaran_screen.dart';
import 'detail_pendaftaran_screen.dart';

class AdminMainLayout extends StatefulWidget {
  const AdminMainLayout({Key? key}) : super(key: key);

  @override
  State<AdminMainLayout> createState() => _AdminMainLayoutState();
}

class _AdminMainLayoutState extends State<AdminMainLayout> {
  bool isSidebarExpanded = true;
  String currentRoute = 'Dashboard'; // Default halaman

  void navigateTo(String route) {
    setState(() {
      currentRoute = route;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // SIDEBAR (Sesuai Gambar Mockup)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: isSidebarExpanded ? 250 : 70,
            color: const Color(0xFF0066B3),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Align(
                  alignment: isSidebarExpanded
                      ? Alignment.centerLeft
                      : Alignment.center,
                  child: Padding(
                    padding: isSidebarExpanded
                        ? const EdgeInsets.only(left: 16)
                        : EdgeInsets.zero,
                    child: IconButton(
                      icon:
                          const Icon(Icons.menu, color: Colors.white, size: 30),
                      onPressed: () {
                        setState(() {
                          isSidebarExpanded = !isSidebarExpanded;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView(
                    children: [
                      _buildSidebarItem(Icons.dashboard, 'Dashboard',
                          isSidebarExpanded, () => navigateTo('Dashboard')),
                      _buildSidebarDropdown(
                          Icons.people,
                          'Manajemen',
                          ['User', 'Divisi', 'Pendaftaran Magang'],
                          isSidebarExpanded),
                      _buildSidebarDropdown(
                          Icons.monitor,
                          'Monitoring',
                          ['Presensi', 'Logbook'],
                          isSidebarExpanded),
                      _buildSidebarDropdown(
                          Icons.settings,
                          'Pengaturan',
                          ['WA Gateway API', 'Face ID & Geo'],
                          isSidebarExpanded),
                    ],
                  ),
                )
              ],
            ),
          ),

          // KONTEN UTAMA (Kanan)
          Expanded(
            child: Column(
              children: [
                // TOP BAR
                Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  color: Colors.white,
                  child: Row(
                    children: [
                      // Logo Pelindo
                      Row(
                        children: [
                          // Panggil gambar dari folder assets
                          Image.asset(
                            'assets/gambar/gambar_1.png',
                            height:
                                35, // Atur tinggi gambar (sesuaikan agar pas dengan teks)
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                      const Spacer(),

                      const SizedBox(width: 30),
                      // Notifikasi dengan Badge Merah
                      Stack(
                        children: [
                          const Icon(Icons.notifications,
                              color: Colors.blueAccent, size: 28),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(10)),
                              constraints: const BoxConstraints(
                                  minWidth: 16, minHeight: 16),
                              child: const Text('6',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 10),
                                  textAlign: TextAlign.center),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(width: 20),
                      // Pengaturan Bahasa (Dummy)
                      Row(
                        children: const [
                          Icon(Icons.language, color: Colors.blueAccent),
                          SizedBox(width: 5),
                          Text("English ⌄",
                              style: TextStyle(fontWeight: FontWeight.w500)),
                        ],
                      ),
                      const SizedBox(width: 20),
                      // Tombol Logout
                      IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red),
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, '/');
                        },
                        tooltip: 'Logout',
                      ),
                      const SizedBox(width: 20),
                      // Profil User
                      Row(
                        children: [
                          const CircleAvatar(
                              backgroundImage: NetworkImage(
                                  'https://i.pravatar.cc/150?img=1')),
                          const SizedBox(width: 10),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text("Narendra Vox Wiguna",
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              Text("Admin",
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          const Icon(Icons.keyboard_arrow_down,
                              color: Colors.grey),
                        ],
                      )
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1),

                // AREA HALAMAN DINAMIS
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F6FA),
                    child: _buildCurrentScreen(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentScreen() {
    switch (currentRoute) {
      case 'Dashboard':
        return const DashboardScreen();
      case 'Manajemen Divisi':
        return ManageDivisiScreen(onNavigate: navigateTo);
      case 'Create Divisi':
        return CreateDivisiScreen(onNavigate: navigateTo);

      case 'User': 
      case 'Manajemen User':
        return ManageUserScreen(onNavigate: navigateTo);
      case 'Create User':
        return CreateUserScreen(onNavigate: navigateTo);
      case 'Detail User':
        return DetailUserScreen(onNavigate: navigateTo);

      case 'Pendaftaran Magang': // Sesuai dengan nama sub-menu di sidebar Monitoring
        return ManagePendaftaranScreen(onNavigate: navigateTo);
      case 'Detail Pendaftaran':
        return DetailPendaftaranScreen(onNavigate: navigateTo);

      default:
        return const Center(child: Text("Halaman dalam pengembangan"));
    }
  }

  Widget _buildSidebarItem(
      IconData icon, String title, bool expanded, VoidCallback onTap) {
    bool isActive = currentRoute == title;
    return Container(
      color: isActive ? Colors.white.withOpacity(0.2) : Colors.transparent,
      child: ListTile(
        leading: Icon(icon, color: Colors.white),
        title: expanded
            ? Text(title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold))
            : null,
        onTap: onTap,
      ),
    );
  }

  Widget _buildSidebarDropdown(
      IconData icon, String title, List<String> children, bool expanded) {
    if (!expanded) {
      return IconButton(
          icon: Icon(icon, color: Colors.white),
          onPressed: () => setState(() => isSidebarExpanded = true));
    }
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded:
            currentRoute.contains('Divisi') && title == 'Manajemen',
        leading: Icon(icon, color: Colors.white),
        iconColor: Colors.white,
        collapsedIconColor: Colors.white,
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        children: children.map((child) {
          bool isChildActive = currentRoute.contains(child);
          return Container(
            color: isChildActive
                ? Colors.white.withOpacity(0.3)
                : Colors.transparent,
            child: ListTile(
              contentPadding: const EdgeInsets.only(left: 50),
              title: Text("• $child",
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                if (child == 'Divisi') navigateTo('Manajemen Divisi');
                if (child == 'User') navigateTo('Manajemen User');
                if (child == 'Pendaftaran Magang') navigateTo('Pendaftaran Magang');
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

