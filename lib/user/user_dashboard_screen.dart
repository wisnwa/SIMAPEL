import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'user_profile.dart'; // Import halaman profile

class UserDashboardScreen extends StatefulWidget {
  final String userId;
  const UserDashboardScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  Map<String, dynamic>? _userData;
  Map<String, String> _divisiMap = {};
  
  // Stats Absen
  int _hadir = 0, _sakit = 0, _izin = 0, _alfa = 0;
  bool _sudahAbsenHariIni = false;
  String _todayDateStr = '';

  // Fitur Pemagang Lain
  bool _showInterns = false;
  List<Map<String, dynamic>> _allInterns = [];
  List<Map<String, dynamic>> _filteredInterns = [];
  String _searchQuery = '';
  String _selectedDivisiFilter = 'Semua';
  int _currentPage = 0;
  final int _itemsPerPage = 10;

  // Agenda
  List<Map<String, dynamic>> _agendas = [];

  bool _isLoading = true;

  static const Color primaryBlue = Color(0xFF0066B3);

  @override
  void initState() {
    super.initState();
    _todayDateStr = DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.now());
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    try {
      final db = FirebaseFirestore.instance;

      // 1. Ambil data Divisi untuk mapping
      final divSnap = await db.collection('divisi').get();
      Map<String, String> tempDivMap = {'Semua': 'Semua Divisi'};
      for (var doc in divSnap.docs) {
        tempDivMap[doc.id] = doc.data()['namaDivisi'] ?? 'Unknown';
      }

      // 2. Ambil data User saat ini
      final userDoc = await db.collection('users').doc(widget.userId).get();
      
      // 3. Ambil data histori absensi
      final absenSnap = await db.collection('absensi').where('idUser', isEqualTo: widget.userId).get();
      int h = 0, s = 0, i = 0, a = 0;
      bool absenHariIni = false;
      String todayFbFormat = DateFormat('yyyy_MM_dd').format(DateTime.now());

      for (var doc in absenSnap.docs) {
        String status = (doc.data()['status'] ?? '').toString().toLowerCase();
        if (status == 'hadir') h++;
        if (status == 'sakit') s++;
        if (status == 'izin') i++;
        if (status == 'alfa') a++;
        
        if (doc.data()['tanggal'] == todayFbFormat) {
          absenHariIni = true;
        }
      }

      // 4. Ambil semua data pemagang (User)
      final allUsersSnap = await db.collection('users').where('role', isEqualTo: 'User').get();
      List<Map<String, dynamic>> interns = [];
      for (var doc in allUsersSnap.docs) {
        if (doc.id != widget.userId) { // Jangan tampilkan diri sendiri di list
          var d = doc.data();
          d['id'] = doc.id;
          interns.add(d);
        }
      }

      // 5. Ambil Agenda Sebulan Kedepan
      DateTime now = DateTime.now();
      DateTime todayStart = DateTime(now.year, now.month, now.day); 
      DateTime nextMonth = todayStart.add(const Duration(days: 30));
      
      final agendaSnap = await db.collection('agendas')
          // Hapus .where('aktif') dari query Firebase
          .where('tanggal', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .where('tanggal', isLessThanOrEqualTo: Timestamp.fromDate(nextMonth))
          .orderBy('tanggal')
          .get();
          
      List<Map<String, dynamic>> tempAgendas = [];
      for(var doc in agendaSnap.docs) {
        var agendaData = doc.data();
        // Lakukan filter 'aktif == true' secara manual di Dart
        if (agendaData['aktif'] == true) { 
          tempAgendas.add(agendaData);
        }
      }

      if (mounted) {
        setState(() {
          _divisiMap = tempDivMap;
          _userData = userDoc.data();
          _hadir = h; _sakit = s; _izin = i; _alfa = a;
          _sudahAbsenHariIni = absenHariIni;
          _allInterns = interns;
          _filteredInterns = interns;
          _agendas = tempAgendas;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching user dashboard data: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- LOGIKA PERHITUNGAN HARI ---
  String _calculatePeriode() {
    if (_userData == null || _userData!['periodeMagang'] == null) return "-/- hari";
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

  // --- LOGIKA FILTER INTERNS ---
  void _applyInternFilter() {
    setState(() {
      _filteredInterns = _allInterns.where((intern) {
        bool matchName = (intern['nama'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase());
        bool matchDivisi = _selectedDivisiFilter == 'Semua' || intern['idDivisi'] == _selectedDivisiFilter;
        return matchName && matchDivisi;
      }).toList();
      _currentPage = 0; // Reset ke halaman pertama setiap filter
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          children: [
            _buildTopBar(),
            const SizedBox(height: 20),
            _buildProfileSection(),
            const SizedBox(height: 20),
            _buildInfoBoxes(),
            const SizedBox(height: 24),
            _buildAbsenceHistory(),
            const SizedBox(height: 24),
            _buildTodayStatus(),
            const SizedBox(height: 24),
            _buildOtherInternsSection(),
            const SizedBox(height: 24),
            _buildAgendaSection(),
            const SizedBox(height: 40), // Padding bawah agar tidak menabrak bottom bar
          ],
        ),
      ),
      // --- BOTTOM NAVIGATION BAR FIXED ---
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryBlue,
        elevation: 4,
        onPressed: () { /* TODO: Buka Kamera Scan */ },
        child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 28),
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
                icon: const Icon(Icons.event_repeat, color: Colors.grey, size: 28),
                onPressed: () { /* TODO: Riwayat Absen */ },
              ),
              const SizedBox(width: 48), // Ruang untuk FAB di tengah
              IconButton(
                icon: const Icon(Icons.mail_outline, color: Colors.grey, size: 28),
                onPressed: () { /* TODO: Perizinan */ },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    ImageProvider profileImage = const AssetImage('assets/gambar/gambar_1.png'); // Gambar default
    if (_userData != null && _userData!['photoBase64'] != null && _userData!['photoBase64'].toString().isNotEmpty) {
      try {
        profileImage = MemoryImage(base64Decode(_userData!['photoBase64']));
      } catch (_) {}
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Image.asset('assets/gambar/gambar_1.png', height: 40), // Pastikan path logo sesuai
        GestureDetector(
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(userId: widget.userId)));
          },
          child: CircleAvatar(
            radius: 20,
            backgroundImage: profileImage,
            backgroundColor: Colors.white,
          ),
        )
      ],
    );
  }

  Widget _buildProfileSection() {
    ImageProvider profileImage = const AssetImage('assets/gambar/gambar_1.png');
    if (_userData != null && _userData!['photoBase64'] != null && _userData!['photoBase64'].toString().isNotEmpty) {
      try { profileImage = MemoryImage(base64Decode(_userData!['photoBase64'])); } catch (_) {}
    }

    return Column(
      children: [
        CircleAvatar(radius: 50, backgroundImage: profileImage, backgroundColor: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text(_userData?['nama'] ?? 'Unknown User', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E2B3C)), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(_userData?['asalKampus'] ?? '-', style: const TextStyle(fontSize: 14, color: Colors.grey)),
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
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFDDE3EE))),
            child: Column(
              children: [
                const Text("Periode Magang", style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 8),
                Text(_calculatePeriode(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryBlue)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFDDE3EE))),
            child: Column(
              children: [
                const Text("Divisi", style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 8),
                Text(divisiName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryBlue), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAbsenceHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Histori Absensi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
          width: 50, height: 50,
          decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle, border: Border.all(color: color, width: 2)),
          child: Center(child: Text(count.toString(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color))),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildTodayStatus() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _sudahAbsenHariIni ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(_sudahAbsenHariIni ? Icons.check_circle : Icons.warning_amber_rounded, color: _sudahAbsenHariIni ? const Color(0xFF16A34A) : const Color(0xFFDC2626), size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_todayDateStr, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 2),
                Text(_sudahAbsenHariIni ? "Anda sudah absen hari ini." : "Anda belum absen hari ini!", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _sudahAbsenHariIni ? const Color(0xFF16A34A) : const Color(0xFFDC2626))),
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
          style: OutlinedButton.styleFrom(foregroundColor: primaryBlue, side: const BorderSide(color: primaryBlue), padding: const EdgeInsets.symmetric(vertical: 14)),
          child: const Text("Lihat Pemagang Lain", style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      );
    }

    // Hitung Paginasi
    int totalPages = (_filteredInterns.length / _itemsPerPage).ceil();
    if (totalPages == 0) totalPages = 1;
    int startIndex = _currentPage * _itemsPerPage;
    int endIndex = startIndex + _itemsPerPage;
    if (endIndex > _filteredInterns.length) endIndex = _filteredInterns.length;
    List<Map<String, dynamic>> displayedInterns = _filteredInterns.sublist(startIndex, endIndex);

    // Persiapkan list divisi untuk dropdown (hapus yang null)
    List<DropdownMenuItem<String>> divItems = _divisiMap.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() { _showInterns = false; _searchQuery = ''; _selectedDivisiFilter = 'Semua'; }),
          child: const Text("List Pemagang", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryBlue)),
        ),
        const SizedBox(height: 12),
        // Search & Filter Row
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                onChanged: (val) { _searchQuery = val; _applyInternFilter(); },
                decoration: InputDecoration(
                  hintText: "Cari nama...", prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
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
                  filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDDE3EE))),
                ),
                items: divItems,
                onChanged: (val) { if(val != null) { _selectedDivisiFilter = val; _applyInternFilter(); }},
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // List Item
        if (displayedInterns.isEmpty)
           const Padding(padding: EdgeInsets.all(20), child: Center(child: Text("Tidak ada pemagang ditemukan.")))
        else
          ...displayedInterns.map((intern) {
            ImageProvider pImg = const AssetImage('assets/gambar/gambar_1.png');
            if (intern['photoBase64'] != null && intern['photoBase64'].toString().isNotEmpty) {
              try { pImg = MemoryImage(base64Decode(intern['photoBase64'])); } catch (_) {}
            }
            return Card(
              margin: const EdgeInsets.only(bottom: 10), elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFDDE3EE))),
              child: ListTile(
                leading: CircleAvatar(backgroundImage: pImg, backgroundColor: Colors.grey.shade300),
                title: Text(intern['nama'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text("${_divisiMap[intern['idDivisi']] ?? '-'} • ${intern['asalKampus'] ?? '-'}", style: const TextStyle(fontSize: 12)),
              ),
            );
          }).toList(),
        
        // Pagination Controls
        if (_filteredInterns.length > _itemsPerPage)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
              ),
              Text("Page ${_currentPage + 1} of $totalPages", style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _currentPage < totalPages - 1 ? () => setState(() => _currentPage++) : null,
              ),
            ],
          )
      ],
    );
  }

  Widget _buildAgendaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Agenda Mendatang", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryBlue)),
        const SizedBox(height: 12),
        if (_agendas.isEmpty)
          const Text("Tidak ada agenda dalam 30 hari ke depan.", style: TextStyle(color: Colors.grey))
        else
          ..._agendas.map((agenda) {
            DateTime tgl = (agenda['tanggal'] as Timestamp).toDate();
            String tglStr = DateFormat('dd MMM yyyy').format(tgl);
            // Gabungkan jam mulai dan selesai jika ada
            String waktu = agenda['jam'] ?? '-';
            if (agenda['jamSelesai'] != null) {
              waktu += " - ${agenda['jamSelesai']}";
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border(
                left: BorderSide(color: primaryBlue, width: 4),
                top: BorderSide(color: Color(0xFFDDE3EE)),
                right: BorderSide(color: Color(0xFFDDE3EE)),
                bottom: BorderSide(color: Color(0xFFDDE3EE)),
              ),
            ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(agenda['judul'] ?? 'Agenda', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 6),
                  Row(children: [const Icon(Icons.calendar_today, size: 14, color: Colors.grey), const SizedBox(width: 6), Text(tglStr, style: const TextStyle(fontSize: 12, color: Colors.grey))]),
                  const SizedBox(height: 4),
                  Row(children: [const Icon(Icons.access_time, size: 14, color: Colors.grey), const SizedBox(width: 6), Text(waktu, style: const TextStyle(fontSize: 12, color: Colors.grey))]),
                  if (agenda['deskripsi'] != null && agenda['deskripsi'].toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.description, size: 14, color: Colors.grey), 
                        const SizedBox(width: 6), 
                        Expanded(child: Text(agenda['deskripsi'], style: const TextStyle(fontSize: 12, color: Colors.grey)))
                      ]
                    ),
                  ]
                ],
              ),
            );
          }).toList()
      ],
    );
  }
}