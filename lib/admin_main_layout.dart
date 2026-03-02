import 'package:flutter/material.dart';
import 'package:simapel/dahsboard_screen.dart';
import 'create_divisi_screen.dart';
import 'manage_divisi_screen.dart';
import 'presensi_screen.dart'; // File baru
import 'logbook_screen.dart'; // File baru

class AdminMainLayout extends StatefulWidget {
  const AdminMainLayout({Key? key}) : super(key: key);

  @override
  State<AdminMainLayout> createState() => _AdminMainLayoutState();
}

class _AdminMainLayoutState extends State<AdminMainLayout> {
  bool isSidebarExpanded = true;
  String currentRoute = 'Dashboard';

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
          // --- SIDEBAR ---
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: isSidebarExpanded ? 260 : 80,
            color: const Color(0xFF0066B3),
            child: Column(
              children: [
                const SizedBox(height: 20),
                // Toggle Button & Logo Placeholder
                IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                  onPressed: () =>
                      setState(() => isSidebarExpanded = !isSidebarExpanded),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView(
                    children: [
                      _buildSidebarItem(
                          Icons.dashboard, 'Dashboard', isSidebarExpanded),
                      _buildSidebarDropdown(
                        Icons.people,
                        'Manajemen',
                        ['User', 'Divisi', 'Pendaftaran Magang'],
                        isSidebarExpanded,
                      ),
                      _buildSidebarDropdown(
                        Icons.monitor,
                        'Monitoring',
                        ['Presensi', 'Logbook'],
                        isSidebarExpanded,
                      ),
                      _buildSidebarDropdown(
                        Icons.settings,
                        'Pengaturan',
                        ['WA Gateway API', 'Face ID & Geo'],
                        isSidebarExpanded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- MAIN CONTENT AREA ---
          Expanded(
            child: Column(
              children: [
                // TOP BAR
                _buildTopBar(context),
                const Divider(height: 1, thickness: 1),

                // DYNAMIC PAGE CONTENT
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

  // --- LOGIC PENAMPIL HALAMAN ---
  Widget _buildCurrentScreen() {
    switch (currentRoute) {
      case 'Dashboard':
        return const DashboardScreen();
      case 'Divisi':
        return ManageDivisiScreen(onNavigate: navigateTo);
      case 'Create Divisi':
        return CreateDivisiScreen(onNavigate: navigateTo);
      case 'Presensi':
        return const PresensiScreen();
      case 'Logbook':
        return const LogbookScreen();
      default:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.construction, size: 50, color: Colors.grey),
              const SizedBox(height: 10),
              Text("Halaman $currentRoute sedang dikembangkan",
                  style: const TextStyle(color: Colors.grey)),
            ],
          ),
        );
    }
  }

  // --- WIDGET TOP BAR ---
  Widget _buildTopBar(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 25),
      color: Colors.white,
      child: Row(
        children: [
          Image.asset('assets/gambar/gambar_1.png',
              height: 40,
              errorBuilder: (c, e, s) =>
                  const Icon(Icons.business_center, color: Colors.blue)),
          const Spacer(),
          // Notifikasi
          const Badge(
            label: Text("6"),
            child: Icon(Icons.notifications_none,
                color: Colors.blueAccent, size: 26),
          ),
          const SizedBox(width: 25),
          // Profile Info
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundImage:
                    NetworkImage('https://i.pravatar.cc/150?img=11'),
              ),
              const SizedBox(width: 12),
              if (MediaQuery.of(context).size.width > 800)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text("Narendra Vox Wiguna",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    Text("Super Admin",
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
            ],
          ),
          const SizedBox(width: 15),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () => Navigator.pushReplacementNamed(context, '/'),
          ),
        ],
      ),
    );
  }

  // --- SIDEBAR ITEM (SINGLE) ---
  Widget _buildSidebarItem(IconData icon, String title, bool expanded) {
    bool isActive = currentRoute == title;
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: expanded
          ? Text(title, style: const TextStyle(color: Colors.white))
          : null,
      selected: isActive,
      selectedTileColor: Colors.white.withOpacity(0.1),
      onTap: () => navigateTo(title),
    );
  }

  // --- SIDEBAR ITEM (DROPDOWN) ---
  Widget _buildSidebarDropdown(
      IconData icon, String title, List<String> children, bool expanded) {
    if (!expanded) {
      return IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: () => setState(() => isSidebarExpanded = true),
      );
    }

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        leading: Icon(icon, color: Colors.white),
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        iconColor: Colors.white,
        collapsedIconColor: Colors.white,
        children: children.map((child) {
          return ListTile(
            contentPadding: const EdgeInsets.only(left: 60),
            title: Text(child,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            onTap: () {
              // Pemetaan nama menu ke route yang sesuai
              if (child == 'Divisi')
                navigateTo('Divisi');
              else if (child == 'Presensi')
                navigateTo('Presensi');
              else if (child == 'Logbook')
                navigateTo('Logbook');
              else
                navigateTo(child);
            },
          );
        }).toList(),
      ),
    );
  }
}
