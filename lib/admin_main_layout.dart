import 'dart:convert'; // Tambahan untuk konversi Base64
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:simapel/dahsboard_screen.dart';
import 'create_divisi_screen.dart';
import 'manage_divisi_screen.dart';
import 'presensi_screen.dart';
import 'wa_gateway_screen.dart';
import 'face_geo_screen.dart';
import 'manage_user_screen.dart';
import 'create_user_screen.dart';
import 'detail_user_screen.dart';
import 'manage_permohonan_screen.dart';
import 'detail_permohonan_screen.dart';
import 'profile_admin_screen.dart';
import 'agenda_screen.dart';

/// Breakpoints
const double kMobileBreakpoint = 600;
const double kTabletBreakpoint = 900;

class AdminMainLayout extends StatefulWidget {
  final String adminEmail;
  const AdminMainLayout({Key? key, required this.adminEmail}) : super(key: key);

  @override
  State<AdminMainLayout> createState() => _AdminMainLayoutState();
}

class _AdminMainLayoutState extends State<AdminMainLayout>
    with SingleTickerProviderStateMixin {
  bool isSidebarExpanded = true;
  bool isMobileDrawerOpen = false;
  String currentRoute = 'Dashboard';

  // Variabel penampung data dari Firebase
  Map<String, dynamic>? adminData;

  // Variabel penampung ID untuk Detail Screen
  String? selectedUserId;

  late AnimationController _drawerAnimController;
  late Animation<double> _drawerSlideAnim;

  @override
  void initState() {
    super.initState();
    _drawerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _drawerSlideAnim = CurvedAnimation(
      parent: _drawerAnimController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _drawerAnimController.dispose();
    super.dispose();
  }

  void navigateTo(String route, {String? id}) {
    setState(() {
      currentRoute = route;
      selectedUserId = id;

      if (isMobileDrawerOpen) _closeMobileDrawer();
    });
  }

  void _openMobileDrawer() {
    setState(() => isMobileDrawerOpen = true);
    _drawerAnimController.forward();
  }

  void _closeMobileDrawer() {
    _drawerAnimController.reverse().then((_) {
      if (mounted) setState(() => isMobileDrawerOpen = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < kMobileBreakpoint;
    final isTablet =
        screenWidth >= kMobileBreakpoint && screenWidth < kTabletBreakpoint;

    if (isMobile || isTablet) {
      isSidebarExpanded = false;
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: widget.adminEmail)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          adminData = snapshot.data!.docs.first.data() as Map<String, dynamic>;
        }

        return Scaffold(
          body: Stack(
            children: [
              Row(
                children: [
                  if (!isMobile)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      width: isSidebarExpanded ? 250 : 70,
                      color: const Color(0xFF0066B3),
                      child: _buildSidebarContent(expanded: isSidebarExpanded),
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        _buildTopBar(isMobile: isMobile),
                        const Divider(height: 1, thickness: 1),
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
              if (isMobile && isMobileDrawerOpen) ...[
                GestureDetector(
                  onTap: _closeMobileDrawer,
                  child: FadeTransition(
                    opacity: _drawerSlideAnim,
                    child: Container(color: Colors.black54),
                  ),
                ),
                SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(-1, 0),
                    end: Offset.zero,
                  ).animate(_drawerSlideAnim),
                  child: SizedBox(
                    width: 260,
                    child: Material(
                      color: const Color(0xFF0066B3),
                      elevation: 16,
                      child: _buildSidebarContent(expanded: true),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ─────────────────────────── TOP BAR ────────────────────────────
  Widget _buildTopBar({required bool isMobile}) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: Colors.white,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.menu, color: Color(0xFF0066B3)),
            onPressed: () {
              if (isMobile) {
                isMobileDrawerOpen ? _closeMobileDrawer() : _openMobileDrawer();
              } else {
                setState(() => isSidebarExpanded = !isSidebarExpanded);
              }
            },
          ),
          const SizedBox(width: 8),
          Image.asset('assets/gambar/gambar_1.png',
              height: 35, fit: BoxFit.contain),
          const Spacer(),
          _buildNotificationBadge(),
          const SizedBox(width: 16),
          _buildProfileArea(isMobile: isMobile),
        ],
      ),
    );
  }

  // UPDATED: Sekarang mendukung Foto Base64
  Widget _buildProfileArea({required bool isMobile}) {
    return InkWell(
      onTap: () => navigateTo('Profile'),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFF0066B3),
              // LOGIKA BASE64: Jika ada data foto, render menggunakan MemoryImage
              backgroundImage: (adminData?['photoBase64'] != null &&
                      adminData?['photoBase64'] != "")
                  ? MemoryImage(base64Decode(adminData?['photoBase64']))
                  : null,
              child: (adminData?['photoBase64'] == null ||
                      adminData?['photoBase64'] == "")
                  ? Text(
                      adminData?['nama']?[0].toUpperCase() ?? "A",
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    )
                  : null,
            ),
            if (!isMobile) ...[
              const SizedBox(width: 12),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    adminData?['nama'] ?? "Loading...",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    adminData?['role'] ?? "Admin",
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  // ─────────────────────── SIDEBAR CONTENT ────────────────────────
  Widget _buildSidebarContent({required bool expanded}) {
    return Column(
      children: [
        const SizedBox(height: 16),
        if (expanded)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.admin_panel_settings, color: Colors.white, size: 28),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'SIMAPEL',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      letterSpacing: 1.2),
                  ),
                ),
              ],
            ),
          )
        else
          const SizedBox(height: 8),
        const Divider(color: Colors.white24, thickness: 1),
        Expanded(
          child: ListView(
            children: [
              _buildSidebarItem(Icons.dashboard, 'Dashboard', expanded,
                  () => navigateTo('Dashboard')),
              _buildSidebarDropdown(Icons.people, 'Manajemen',
                  ['User', 'Divisi', 'Permohonan Magang', 'Agenda'], expanded),
              _buildSidebarDropdown(
                  Icons.monitor, 'Monitoring', ['Presensi'], expanded),
              _buildSidebarDropdown(Icons.settings, 'Pengaturan',
                  ['WA Gateway API', 'Face ID & Geo'], expanded),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────── SCREEN NAVIGATION ────────────────────────
  Widget _buildCurrentScreen() {
    switch (currentRoute) {
      case 'Dashboard':
        return const DashboardScreen();
      case 'Profile':
        return ProfileAdminScreen(userData: adminData);
      case 'Manajemen Divisi':
      case 'Divisi':
        return ManageDivisiScreen(onNavigate: navigateTo);
      case 'Create Divisi':
        return CreateDivisiScreen(onNavigate: navigateTo);
      case 'Presensi':
        return const PresensiScreen();
      case 'WA Gateway API':
        return WaGatewayScreen();
      case 'Face ID & Geo':
        return FaceGeoScreen();
      case 'Agenda':
        return const AgendaScreen();
      case 'User':
      case 'Manajemen User':
        return ManageUserScreen(onNavigate: navigateTo);
      case 'Create User':
        return CreateUserScreen(onNavigate: navigateTo);
      case 'Detail User':
        return DetailUserScreen(
            onNavigate: navigateTo, userId: selectedUserId ?? "");
      case 'Permohonan Magang':
        return ManagePermohonanScreen(onNavigate: navigateTo);
      case 'Detail Permohonan':
        return DetailPermohonanScreen(
            onNavigate: navigateTo, submissionId: selectedUserId);
      default:
        return const DashboardScreen();
    }
  }

  Widget _buildNotificationBadge() {
    return Stack(
      children: [
        const Icon(Icons.notifications, color: Colors.blueAccent, size: 28),
        Positioned(
          right: 0,
          top: 0,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
                color: Colors.red, borderRadius: BorderRadius.circular(10)),
            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
            child: const Text('6',
                style: TextStyle(color: Colors.white, fontSize: 10),
                textAlign: TextAlign.center),
          ),
        )
      ],
    );
  }

  Widget _buildSidebarItem(
      IconData icon, String title, bool expanded, VoidCallback onTap) {
    final isActive = currentRoute == title;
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
        minLeadingWidth: 0,
      ),
    );
  }

  Widget _buildSidebarDropdown(
      IconData icon, String title, List<String> children, bool expanded) {
    if (!expanded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: IconButton(
          icon: Icon(icon, color: Colors.white),
          tooltip: title,
          onPressed: () {
            final screenWidth = MediaQuery.of(context).size.width;
            if (screenWidth < kMobileBreakpoint) {
              _openMobileDrawer();
            } else {
              setState(() => isSidebarExpanded = true);
            }
          },
        ),
      );
    }

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        leading: Icon(icon, color: Colors.white),
        iconColor: Colors.white,
        collapsedIconColor: Colors.white,
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        children: children.map((child) {
          bool isChildActive = false;
          if (child == 'Divisi')
            isChildActive = currentRoute == 'Manajemen Divisi';
          else if (child == 'User')
            isChildActive = (currentRoute == 'Manajemen User' ||
                currentRoute == 'Detail User');
          else
            isChildActive = currentRoute == child;

          return Container(
            color: isChildActive
                ? Colors.white.withOpacity(0.3)
                : Colors.transparent,
            child: ListTile(
              contentPadding: const EdgeInsets.only(left: 50),
              title: Text("• $child",
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                if (child == 'Divisi') {
                  navigateTo('Manajemen Divisi');
                } else if (child == 'User') {
                  navigateTo('Manajemen User');
                } else {
                  navigateTo(child);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}
