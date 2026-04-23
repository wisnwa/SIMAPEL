import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'user_profile.dart';
import 'permission_screen.dart';
import 'attendance_history_screen.dart';
import 'absen_user_screen.dart';

class UserDashboardScreen extends StatefulWidget {
  final String userId;
  const UserDashboardScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _userData;
  Map<String, String> _divisiMap = {};

  int _hadir = 0, _sakit = 0, _izin = 0, _alfa = 0;
  bool _sudahAbsenHariIni = false;
  String _todayDateStr = '';

  bool _showInterns = false;
  List<Map<String, dynamic>> _allInterns = [];
  List<Map<String, dynamic>> _filteredInterns = [];
  String _searchQuery = '';
  String _selectedDivisiFilter = 'Semua';
  int _currentPage = 0;
  final int _itemsPerPage = 10;

  List<Map<String, dynamic>> _agendas = [];

  // ── TAMBAHAN FITUR NOTIFIKASI ────────────────────────────
  int _unreadNotifications = 0;

  bool _isLoading = true;
  bool _isRefreshing = false;

  static const Color primaryBlue = Color(0xFF0066B3);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _todayDateStr = DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.now());
    _fetchAllData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSilent();
    }
  }

  Future<void> _refreshSilent() async {
    if (_isRefreshing || !mounted) return;
    setState(() => _isRefreshing = true);
    await _fetchAllData();
    if (mounted) setState(() => _isRefreshing = false);
  }

  Future<void> _fetchAbsensiSaja() async {
    try {
      final db = FirebaseFirestore.instance;
      final absenSnap = await db
          .collection('absensi')
          .where('idUser', isEqualTo: widget.userId)
          .get();

      int h = 0, s = 0, i = 0, a = 0;
      bool absenHariIni = false;
      String todayFbFormat = DateFormat('yyyy_MM_dd').format(DateTime.now());

      for (var doc in absenSnap.docs) {
        String status = (doc.data()['status'] ?? '').toString().toLowerCase();
        if (status == 'hadir') h++;
        if (status == 'sakit') s++;
        if (status == 'izin') i++;
        if (status == 'alfa') a++;
        if (doc.data()['tanggal'] == todayFbFormat) absenHariIni = true;
      }

      if (mounted) {
        setState(() {
          _hadir = h;
          _sakit = s;
          _izin = i;
          _alfa = a;
          _sudahAbsenHariIni = absenHariIni;
        });
      }
    } catch (e) {
      debugPrint('Error refresh absensi: $e');
    }
  }

  Future<void> _fetchAllData() async {
    try {
      final db = FirebaseFirestore.instance;

      final divSnap = await db.collection('divisi').get();
      Map<String, String> tempDivMap = {'Semua': 'Semua Divisi'};
      for (var doc in divSnap.docs) {
        tempDivMap[doc.id] = doc.data()['namaDivisi'] ?? 'Unknown';
      }

      final userDoc = await db.collection('users').doc(widget.userId).get();

      final absenSnap = await db
          .collection('absensi')
          .where('idUser', isEqualTo: widget.userId)
          .get();
      int h = 0, s = 0, i = 0, a = 0;
      bool absenHariIni = false;
      String todayFbFormat = DateFormat('yyyy_MM_dd').format(DateTime.now());

      for (var doc in absenSnap.docs) {
        String status = (doc.data()['status'] ?? '').toString().toLowerCase();
        if (status == 'hadir') h++;
        if (status == 'sakit') s++;
        if (status == 'izin') i++;
        if (status == 'alfa') a++;
        if (doc.data()['tanggal'] == todayFbFormat) absenHariIni = true;
      }

      final allUsersSnap =
          await db.collection('users').where('role', isEqualTo: 'User').get();
      List<Map<String, dynamic>> interns = [];
      for (var doc in allUsersSnap.docs) {
        if (doc.id != widget.userId) {
          var d = doc.data();
          d['id'] = doc.id;
          interns.add(d);
        }
      }

      DateTime now = DateTime.now();
      DateTime todayStart = DateTime(now.year, now.month, now.day);
      DateTime nextMonth = todayStart.add(const Duration(days: 30));

      final agendaSnap = await db
          .collection('agendas')
          .where('tanggal',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .where('tanggal', isLessThanOrEqualTo: Timestamp.fromDate(nextMonth))
          .orderBy('tanggal')
          .get();

      List<Map<String, dynamic>> tempAgendas = [];
      for (var doc in agendaSnap.docs) {
        var agendaData = doc.data();
        if (agendaData['aktif'] == true) tempAgendas.add(agendaData);
      }

      if (mounted) {
        setState(() {
          _divisiMap = tempDivMap;
          _userData = userDoc.data();
          _hadir = h;
          _sakit = s;
          _izin = i;
          _alfa = a;
          _sudahAbsenHariIni = absenHariIni;
          _allInterns = interns;
          _filteredInterns = interns;
          _agendas = tempAgendas;
          // Set notifikasi sesuai jumlah agenda aktif mendatang
          _unreadNotifications = tempAgendas.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching user dashboard data: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── FUNGSI MODAL NOTIFIKASI ──────────────────────────────
  void _showNotificationDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Pemberitahuan Agenda",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryBlue),
              ),
              const SizedBox(height: 10),
              if (_agendas.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Text("Tidak ada notifikasi baru"),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _agendas.length,
                    itemBuilder: (context, index) {
                      final item = _agendas[index];
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE8F4FD),
                          child: Icon(Icons.campaign, color: primaryBlue),
                        ),
                        title: Text(item['judul'] ?? 'Agenda',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: const Text(
                            "Terdapat agenda baru ditambahkan oleh admin"),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _unreadNotifications = 0);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Tandai Sudah Dibaca",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  String _calculatePeriode() {
    if (_userData == null || _userData!['periodeMagang'] == null) {
      return "-/- hari";
    }
    try {
      String periode = _userData!['periodeMagang'];
      var parts = periode.split(' - ');
      if (parts.length != 2) return periode;
      DateFormat format = DateFormat('d/M/yyyy');
      DateTime start = format.parse(parts[0]);
      DateTime end = format.parse(parts[1]);
      DateTime now = DateTime.now();
      int totalDays = end.difference(start).inDays + 1;
      int passedDays = now.difference(start).inDays + 1;
      if (passedDays < 0) passedDays = 0;
      if (passedDays > totalDays) passedDays = totalDays;
      return "$passedDays/$totalDays hari";
    } catch (e) {
      return _userData!['periodeMagang'];
    }
  }

  void _applyInternFilter() {
    setState(() {
      _filteredInterns = _allInterns.where((intern) {
        bool matchName = (intern['nama'] ?? '')
            .toString()
            .toLowerCase()
            .contains(_searchQuery.toLowerCase());
        bool matchDivisi = _selectedDivisiFilter == 'Semua' ||
            intern['idDivisi'] == _selectedDivisiFilter;
        return matchName && matchDivisi;
      }).toList();
      _currentPage = 0;
    });
  }

  Future<void> _bukaAbsen() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => AbsenUserScreen(userId: widget.userId)),
    );

    if (!mounted) return;
    await _fetchAllData();

    if (result != null && result['sukses'] == true) {
      final tipe = result['tipe'] == 'check_in' ? 'Check In' : 'Check Out';
      final jam = result['jam'] ?? '--:--';

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7), shape: BoxShape.circle),
                  child: const Icon(Icons.check_circle,
                      color: Color(0xFF16A34A), size: 48),
                ),
                const SizedBox(height: 16),
                Text('$tipe Berhasil!',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E2B3C))),
                const SizedBox(height: 8),
                Text('Tercatat pukul $jam WIB',
                    style: const TextStyle(fontSize: 14, color: Colors.grey)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Oke',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      // Ubah background Scaffold jadi putih agar area status bar senada dengan top bar
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Container(
          color: const Color(0xFFF5F6FA),
          child: RefreshIndicator(
            color: primaryBlue,
            onRefresh: () async {
              await _fetchAbsensiSaja();
            },
            child: ListView(
              // Hapus padding ListView agar warna Container bisa full selebar layar
              padding: EdgeInsets.zero,
              children: [
                // --- AREA 1: TOP BAR (Background Putih) ---
                Container(
                  color: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: _buildTopBar(),
                ),

                // --- AREA 2: PROFILE SECTION & INFO BOXES (Background Biru) ---
                Container(
                  width: double.infinity,
                  color: primaryBlue,
                  // Berikan padding untuk jarak elemen dengan batas container biru
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                  child: Column(
                    children: [
                      _buildProfileSection(),
                      const SizedBox(height: 24),
                      _buildInfoBoxes(), // Kotak dalam ini akan tetap putih
                    ],
                  ),
                ),

                // --- AREA 3: KONTEN UTAMA LAINNYA (Background abu-abu default) ---
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAbsenceHistory(),
                      const SizedBox(height: 24),
                      _buildTodayStatus(),
                      const SizedBox(height: 24),
                      _buildOtherInternsSection(),
                      const SizedBox(height: 24),
                      _buildAgendaSection(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryBlue,
        elevation: 4,
        onPressed: _bukaAbsen,
        child: const Icon(Icons.fingerprint, color: Colors.white, size: 28),
      ),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        color: Colors.white,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                icon: const Icon(Icons.event_repeat,
                    color: Colors.grey, size: 28),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            AttendanceHistoryScreen(userId: widget.userId)),
                  );
                  if (mounted) await _fetchAbsensiSaja();
                },
              ),
              const SizedBox(width: 48),
              IconButton(
                icon: const Icon(Icons.mail_outline,
                    color: Colors.grey, size: 28),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            PermissionScreen(userId: widget.userId)),
                  );
                  if (mounted) await _fetchAbsensiSaja();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    ImageProvider profileImage = const AssetImage('assets/gambar/gambar_1.png');
    if (_userData != null &&
        _userData!['photoBase64'] != null &&
        _userData!['photoBase64'].toString().isNotEmpty) {
      try {
        profileImage = MemoryImage(base64Decode(_userData!['photoBase64']));
      } catch (_) {}
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Biarkan gambar logo tetap di sini (jika ingin logo putih, pastikan assetnya diubah jadi logo putih)
        Image.asset('assets/gambar/gambar_1.png', height: 40),
        Row(children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                // UBAH: Icon notifikasi jadi putih
                icon: const Icon(Icons.notifications_none_rounded,
                    color: primaryBlue, size: 28),
                onPressed: _showNotificationDialog,
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: Colors.red, shape: BoxShape.circle),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$_unreadNotifications',
                      style: const TextStyle(
                          color: primaryBlue,
                          fontSize: 9,
                          fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          if (_isRefreshing)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SizedBox(
                width: 16,
                height: 16,
                // UBAH: Loading jadi putih
                child: CircularProgressIndicator(
                    color: primaryBlue, strokeWidth: 2),
              ),
            ),
          GestureDetector(
            onTap: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          UserProfileScreen(userId: widget.userId)));
              // Panggil fetch all data supaya kalau foto diganti langsung ter-update
              if (mounted) {
                setState(() => _isLoading = true);
                await _fetchAllData();
              }
            },
            child: CircleAvatar(
                radius: 20,
                backgroundImage: profileImage,
                backgroundColor: Colors.white),
          ),
        ]),
      ],
    );
  }

  Widget _buildProfileSection() {
    ImageProvider profileImage = const AssetImage('assets/gambar/gambar_1.png');
    if (_userData != null &&
        _userData!['photoBase64'] != null &&
        _userData!['photoBase64'].toString().isNotEmpty) {
      try {
        profileImage = MemoryImage(base64Decode(_userData!['photoBase64']));
      } catch (_) {}
    }
    return Column(
      children: [
        // Tambahan bingkai border putih di sekitar foto agar lebih menyala
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: CircleAvatar(
              radius: 50,
              backgroundImage: profileImage,
              backgroundColor: Colors.grey.shade300),
        ),
        const SizedBox(height: 12),
        // Ubah warna teks Nama menjadi PUTIH
        Text(_userData?['nama'] ?? 'Unknown User',
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            textAlign: TextAlign.center),
        const SizedBox(height: 4),
        // Ubah warna teks Universitas menjadi PUTIH transparant (white70)
        Text(_userData?['asalKampus'] ?? '-',
            style: const TextStyle(fontSize: 14, color: Colors.white70)),
      ],
    );
  }

  Widget _buildInfoBoxes() {
    String divisiName = _divisiMap[_userData?['idDivisi']] ?? 'Unknown';
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDE3EE))),
            child: Column(children: [
              const Text("Periode Magang",
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Text(_calculatePeriode(),
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue)),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDE3EE))),
            child: Column(children: [
              const Text("Divisi",
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Text(divisiName,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildAbsenceHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Histori Absensi", 
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStatusItem("Hadir", _hadir, const Color(0xFF16A34A)),
            _buildStatusItem("Sakit", _sakit, const Color(0xFFD97706)),
            _buildStatusItem("Izin", _izin, const Color(0xFF2563EB)),
            _buildStatusItem("Alfa", _alfa, const Color(0xFFDC2626)),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusItem(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2)),
          child: Center(
              child: Text(count.toString(),
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color))),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildTodayStatus() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _sudahAbsenHariIni
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
              _sudahAbsenHariIni
                  ? Icons.check_circle
                  : Icons.warning_amber_rounded,
              color: _sudahAbsenHariIni
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFDC2626),
              size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_todayDateStr,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 2),
                Text(
                  _sudahAbsenHariIni
                      ? "Anda sudah absen hari ini."
                      : "Anda belum absen hari ini!",
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _sudahAbsenHariIni
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFDC2626)),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildOtherInternsSection() {
    if (!_showInterns) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: () => setState(() => _showInterns = true),
          style: OutlinedButton.styleFrom(
              foregroundColor: primaryBlue,
              side: const BorderSide(color: primaryBlue),
              padding: const EdgeInsets.symmetric(vertical: 14)),
          child: const Text("Lihat Pemagang Lain",
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      );
    }

    int totalPages = (_filteredInterns.length / _itemsPerPage).ceil();
    if (totalPages == 0) totalPages = 1;
    int startIndex = _currentPage * _itemsPerPage;
    int endIndex =
        (startIndex + _itemsPerPage).clamp(0, _filteredInterns.length);
    List<Map<String, dynamic>> displayedInterns =
        _filteredInterns.sublist(startIndex, endIndex);
    List<DropdownMenuItem<String>> divItems = _divisiMap.entries
        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() {
            _showInterns = false;
            _searchQuery = '';
            _selectedDivisiFilter = 'Semua';
          }),
          child: const Text("List Pemagang",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryBlue)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                onChanged: (val) {
                  _searchQuery = val;
                  _applyInternFilter();
                },
                decoration: InputDecoration(
                  hintText: "Cari nama...",
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: DropdownButtonFormField<String>(
                value: _selectedDivisiFilter,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
                ),
                items: divItems,
                onChanged: (val) {
                  if (val != null) {
                    _selectedDivisiFilter = val;
                    _applyInternFilter();
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (displayedInterns.isEmpty)
          const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text("Tidak ada pemagang ditemukan.")))
        else
          ...displayedInterns.map((intern) {
            ImageProvider pImg = const AssetImage('assets/gambar/gambar_1.png');
            if (intern['photoBase64'] != null &&
                intern['photoBase64'].toString().isNotEmpty) {
              try {
                pImg = MemoryImage(base64Decode(intern['photoBase64']));
              } catch (_) {}
            }
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: Color(0xFFDDE3EE))),
              child: ListTile(
                leading: CircleAvatar(
                    backgroundImage: pImg,
                    backgroundColor: Colors.grey.shade300),
                title: Text(intern['nama'] ?? '-',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(
                    "${_divisiMap[intern['idDivisi']] ?? '-'} • ${intern['asalKampus'] ?? '-'}",
                    style: const TextStyle(fontSize: 12)),
              ),
            );
          }).toList(),
        if (_filteredInterns.length > _itemsPerPage)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _currentPage > 0
                      ? () => setState(() => _currentPage--)
                      : null),
              Text("Page ${_currentPage + 1} of $totalPages",
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _currentPage < totalPages - 1
                      ? () => setState(() => _currentPage++)
                      : null),
            ],
          )
      ],
    );
  }

  Widget _buildAgendaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text("Agenda Mendatang",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryBlue)),
            const SizedBox(width: 8),
            if (_agendas.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: primaryBlue,
                    borderRadius: BorderRadius.circular(12)),
                child: Text('${_agendas.length}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_agendas.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDE3EE))),
            child: const Column(
              children: [
                Icon(Icons.event_available, size: 40, color: Colors.grey),
                SizedBox(height: 8),
                Text("Tidak ada agenda dalam 30 hari ke depan.",
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                    textAlign: TextAlign.center),
              ],
            ),
          )
        else
          ..._agendas.map((agenda) {
            DateTime tgl = (agenda['tanggal'] as Timestamp).toDate();
            String tglStr =
                DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(tgl);
            String waktu = agenda['jam'] ?? '-';
            if (agenda['jamSelesai'] != null &&
                agenda['jamSelesai'].toString().isNotEmpty) {
              waktu += " – ${agenda['jamSelesai']}";
            }

            int selisihHari = tgl.difference(DateTime.now()).inDays;
            String sisaHariLabel;
            Color sisaHariColor;
            if (selisihHari == 0) {
              sisaHariLabel = 'Hari ini';
              sisaHariColor = const Color(0xFFDC2626);
            } else if (selisihHari == 1) {
              sisaHariLabel = 'Besok';
              sisaHariColor = const Color(0xFFD97706);
            } else {
              sisaHariLabel = '$selisihHari hari lagi';
              sisaHariColor = primaryBlue;
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDE3EE)),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
                ],
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 5,
                      decoration: BoxDecoration(
                        color: sisaHariColor,
                        borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            bottomLeft: Radius.circular(12)),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    agenda['judul'] ?? 'Agenda',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: Color(0xFF1E2B3C)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: sisaHariColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: sisaHariColor.withOpacity(0.4)),
                                  ),
                                  child: Text(sisaHariLabel,
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: sisaHariColor)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(children: [
                              const Icon(Icons.calendar_today,
                                  size: 14, color: primaryBlue),
                              const SizedBox(width: 6),
                              Text(tglStr,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF374151),
                                      fontWeight: FontWeight.w500)),
                            ]),
                            const SizedBox(height: 4),
                            Row(children: [
                              const Icon(Icons.access_time,
                                  size: 14, color: primaryBlue),
                              const SizedBox(width: 6),
                              Text(waktu,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF374151),
                                      fontWeight: FontWeight.w500)),
                            ]),
                            if (agenda['deskripsi'] != null &&
                                agenda['deskripsi'].toString().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              const Divider(
                                  height: 1, color: Color(0xFFEEF0F4)),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.notes,
                                      size: 14, color: Color(0xFF6B7A8D)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(agenda['deskripsi'],
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF4B5563),
                                            height: 1.4)),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
      ],
    );
  }
}
