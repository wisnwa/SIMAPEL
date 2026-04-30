import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DASHBOARD SCREEN — Terintegrasi Firestore
// Sections:
//   1. PRESENSI  — filter tanggal + divisi, hitung Alfa/Izin/Sakit/Hadir
//   2. AGENDA SEMINGGU — data real-time dari koleksi 'agendas'
//   3. PESERTA MAGANG  — kartu horizontal dengan foto, nama, divisi, kampus
// ─────────────────────────────────────────────────────────────────────────────

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // ── Warna tema ───────────────────────────────────────────────────────────
  static const Color primaryBlue = Color(0xFF0066B3);
  static const Color bgGrey = Color(0xFFF5F6FA);
  static const Color borderColor = Color(0xFFDDE3EE);
  static const Color textDark = Color(0xFF1E2B3C);
  static const Color textGrey = Color(0xFF6B7A8D);

  // ── State Presensi ───────────────────────────────────────────────────────
  DateTime _selectedDate = DateTime.now();
  String _selectedDivisiId = 'Semua';
  List<Map<String, dynamic>> _divisiList = [
    {'id': 'Semua', 'nama': 'Semua Divisi'}
  ];
  Map<String, String> _userDivisiMap = {}; // idUser -> idDivisi

  // Counter presensi
  int _alfa = 0, _izin = 0, _sakit = 0, _hadir = 0;
  bool _isLoadingPresensi = true;

  // 🔹 Data presensi hasil filter (untuk detail status)
  List<Map<String, dynamic>> _currentAbsensiData = [];

  // ── State Agenda ─────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _agendaList = [];
  bool _isLoadingAgenda = true;

  // ── State Peserta ────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _pesertaList = [];
  bool _isLoadingPeserta = true;

  // ── Stream subscriptions ─────────────────────────────────────────────────
  StreamSubscription? _absensiSub;
  StreamSubscription? _agendaSub;
  StreamSubscription? _pesertaSub;

  static const List<String> _namaHari = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min'
  ];
  static const List<String> _namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  void initState() {
    super.initState();
    _fetchMasterData();
    _listenAgenda();
    _listenPeserta();
  }

  @override
  void dispose() {
    _absensiSub?.cancel();
    _agendaSub?.cancel();
    _pesertaSub?.cancel();
    super.dispose();
  }

  // ===========================================================================
  // DATA FETCHING
  // ===========================================================================

  Future<void> _fetchMasterData() async {
    try {
      // A. Ambil daftar divisi
      final divSnap =
          await FirebaseFirestore.instance.collection('divisi').get();
      List<Map<String, dynamic>> tempDivisi = [
        {'id': 'Semua', 'nama': 'Semua Divisi'}
      ];
      for (var doc in divSnap.docs) {
        final d = doc.data();
        tempDivisi.add({
          'id': doc.id,
          'nama': d['namaDivisi'] ?? doc.id,
        });
      }

      // B. Ambil relasi user -> divisi
      final userSnap =
          await FirebaseFirestore.instance.collection('users').get();
      Map<String, String> tempMap = {};
      for (var doc in userSnap.docs) {
        final d = doc.data();
        tempMap[doc.id] = d.containsKey('idDivisi') ? d['idDivisi'] : 'unknown';
      }

      if (mounted) {
        setState(() {
          _divisiList = tempDivisi;
          _userDivisiMap = tempMap;
        });
      }

      _listenAbsensi();
    } catch (e) {
      debugPrint('fetchMasterData error: $e');
      if (mounted) setState(() => _isLoadingPresensi = false);
    }
  }

  void _listenAbsensi() {
    _absensiSub?.cancel();

    // Format tanggal sesuai format di Firestore: "yyyy_MM_dd"
    final tglStr = DateFormat('yyyy_MM_dd').format(_selectedDate);

    _absensiSub = FirebaseFirestore.instance
        .collection('absensi')
        .where('tanggal', isEqualTo: tglStr)
        .snapshots()
        .listen((snap) {
      int alfa = 0, izin = 0, sakit = 0, hadir = 0;
      List<Map<String, dynamic>> tempData = [];

      for (var doc in snap.docs) {
        final data = doc.data();
        final uid = data['idUser'] ?? '';
        final divisiId = _userDivisiMap[uid] ?? 'unknown';

        // Filter divisi
        if (_selectedDivisiId != 'Semua' && divisiId != _selectedDivisiId) {
          continue;
        }

        // Simpan data yang lolos filter
        final item = Map<String, dynamic>.from(data);
        item['namaUser'] = data['nama'] ?? 'Tidak diketahui';
        item['divisiName'] = _getNamaDivisi(divisiId);
        tempData.add(item);

        final status = (data['status'] ?? '').toString().toLowerCase();
        switch (status) {
          case 'hadir':
            hadir++;
            break;
          case 'izin':
            izin++;
            break;
          case 'sakit':
            sakit++;
            break;
          case 'alfa':
            alfa++;
            break;
        }
      }

      if (mounted) {
        setState(() {
          _alfa = alfa;
          _izin = izin;
          _sakit = sakit;
          _hadir = hadir;
          _currentAbsensiData = tempData;
          _isLoadingPresensi = false;
        });
      }
    }, onError: (e) {
      debugPrint('absensi stream error: $e');
      if (mounted) setState(() => _isLoadingPresensi = false);
    });
  }

  void _listenAgenda() {
    _agendaSub = FirebaseFirestore.instance
        .collection('agendas')
        .where('aktif', isEqualTo: true)
        .snapshots()
        .listen((snap) {
      List<Map<String, dynamic>> list = [];
      for (var doc in snap.docs) {
        final d = doc.data();
        d['id'] = doc.id;
        list.add(d);
      }
      // Sort berdasarkan tanggal
      list.sort((a, b) {
        final ta = a['tanggal'];
        final tb = b['tanggal'];
        if (ta is Timestamp && tb is Timestamp) {
          return ta.compareTo(tb);
        }
        return 0;
      });
      if (mounted) {
        setState(() {
          _agendaList = list;
          _isLoadingAgenda = false;
        });
      }
    }, onError: (e) {
      debugPrint('agenda stream error: $e');
      if (mounted) setState(() => _isLoadingAgenda = false);
    });
  }

  void _listenPeserta() {
    // Ambil dari koleksi 'users' dengan role bukan admin
    _pesertaSub = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen((snap) {
      List<Map<String, dynamic>> list = [];
      for (var doc in snap.docs) {
        final d = doc.data();
        d['id'] = doc.id;
        // Filter hanya peserta magang (role != admin)
        final role = (d['role'] ?? '').toString().toLowerCase();
        if (role != 'admin' && role != 'superadmin') {
          list.add(d);
        }
      }
      if (mounted) {
        setState(() {
          _pesertaList = list;
          _isLoadingPeserta = false;
        });
      }
    }, onError: (e) {
      debugPrint('peserta stream error: $e');
      if (mounted) setState(() => _isLoadingPeserta = false);
    });
  }

  // ===========================================================================
  // HELPERS
  // ===========================================================================

  DateTime _senin(DateTime date) =>
      date.subtract(Duration(days: date.weekday - 1));

  List<DateTime> _weekDays(DateTime date) {
    final mon = _senin(date);
    return List.generate(7, (i) => mon.add(Duration(days: i)));
  }

  List<Map<String, dynamic>> _agendaForDay(DateTime date) {
    return _agendaList.where((a) {
      final ts = a['tanggal'];
      if (ts is! Timestamp) return false;
      final d = ts.toDate();
      return d.year == date.year && d.month == date.month && d.day == date.day;
    }).toList()
      ..sort((a, b) {
        final ja = a['jam'] ?? '00:00';
        final jb = b['jam'] ?? '00:00';
        return ja.compareTo(jb);
      });
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  String _getNamaDivisi(String? idDivisi) {
    if (idDivisi == null || idDivisi.isEmpty) return '-';
    final found = _divisiList.firstWhere(
      (d) => d['id'] == idDivisi,
      orElse: () => {'nama': idDivisi},
    );
    return found['nama'] ?? idDivisi;
  }

  Color _tipeColor(String? tipe) {
    switch (tipe) {
      case 'meeting':
        return const Color(0xFF4285F4);
      case 'tugas':
        return const Color(0xFFF4B400);
      case 'acara':
        return const Color(0xFF0F9D58);
      case 'pengumuman':
        return const Color(0xFFDB4437);
      default:
        return const Color(0xFF9B59B6);
    }
  }

  // 🔹 Menampilkan dialog daftar nama berdasarkan status
  void _showStatusDetail(String status) {
    final List<Map<String, dynamic>> filtered =
        _currentAbsensiData.where((item) {
      final itemStatus = (item['status'] ?? '').toString().toLowerCase();
      return itemStatus == status.toLowerCase();
    }).toList();

    if (filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak ada peserta dengan status $status')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Peserta $status'),
        content: Container(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final nama = filtered[i]['namaUser'] ?? 'Tidak diketahui';
              final divisi = filtered[i]['divisiName'] ?? '';
              return ListTile(
                leading: const Icon(Icons.person, color: primaryBlue),
                title: Text(nama),
                subtitle: divisi.isNotEmpty ? Text(divisi) : null,
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BUILD
  // ===========================================================================

  bool get _isMobile => MediaQuery.of(context).size.width < 600;

  @override
  Widget build(BuildContext context) {
    final padding = _isMobile ? 16.0 : 30.0;

    // Menambahkan SafeArea untuk mencegah overflow pada perangkat dengan notifikasi/bawah layar
    return SafeArea(
      child: ListView(
        padding: EdgeInsets.all(padding),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          // ── SECTION: PRESENSI ──
          _buildSectionTitle('PRESENSI'),
          const SizedBox(height: 16),
          _buildPresensiCard(),

          const SizedBox(height: 32),

          // ── SECTION: AGENDA SEMINGGU ──
          _buildSectionTitle('AGENDA SEMINGGU'),
          const SizedBox(height: 16),
          _isLoadingAgenda ? _buildLoadingCard() : _buildAgendaSection(),

          const SizedBox(height: 32),

          // ── SECTION: PESERTA MAGANG ──
          _buildSectionTitle('PESERTA MAGANG'),
          const SizedBox(height: 16),
          _isLoadingPeserta
              ? _buildLoadingCard(height: 180)
              : _buildPesertaSection(),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: textDark,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildLoadingCard({double height = 120}) {
    return Container(
      height: height,
      decoration: _cardDecoration(),
      child: const Center(child: CircularProgressIndicator(color: primaryBlue)),
    );
  }

  // ===========================================================================
  // SECTION 1: PRESENSI
  // ===========================================================================

  Widget _buildPresensiCard() {
    return Container(
      padding: EdgeInsets.all(_isMobile ? 16 : 24),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Row
          _isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDatePicker(),
                    const SizedBox(height: 12),
                    _buildDivisiDropdown(),
                  ],
                )
              : Row(
                  children: [
                    Expanded(flex: 2, child: _buildDatePicker()),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: _buildDivisiDropdown()),
                    const Spacer(flex: 1),
                  ],
                ),
          const SizedBox(height: 24),

          // Status cards
          _isLoadingPresensi
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: primaryBlue),
                  ),
                )
              : _isMobile
                  ? Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatusCard(
                                  'ALFA',
                                  _alfa,
                                  const Color(0xFFF4B400),
                                  () => _showStatusDetail('alfa')),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatusCard(
                                  'IZIN',
                                  _izin,
                                  const Color(0xFF4285F4),
                                  () => _showStatusDetail('izin')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatusCard(
                                  'SAKIT',
                                  _sakit,
                                  const Color(0xFFDB4437),
                                  () => _showStatusDetail('sakit')),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatusCard(
                                  'HADIR',
                                  _hadir,
                                  const Color(0xFF0F9D58),
                                  () => _showStatusDetail('hadir')),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _buildStatusCardExpanded(
                            'ALFA',
                            _alfa,
                            const Color(0xFFF4B400),
                            () => _showStatusDetail('alfa')),
                        _buildStatusCardExpanded(
                            'IZIN',
                            _izin,
                            const Color(0xFF4285F4),
                            () => _showStatusDetail('izin')),
                        _buildStatusCardExpanded(
                            'SAKIT',
                            _sakit,
                            const Color(0xFFDB4437),
                            () => _showStatusDetail('sakit')),
                        _buildStatusCardExpanded(
                            'HADIR',
                            _hadir,
                            const Color(0xFF0F9D58),
                            () => _showStatusDetail('hadir')),
                      ],
                    ),
        ],
      ),
    );
  }

  Widget _buildDatePicker() {
    final formattedFallback =
        '${_namaHari[_selectedDate.weekday - 1]}, ${_selectedDate.day} ${_namaBulan[_selectedDate.month - 1]} ${_selectedDate.year}';

    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          builder: (ctx, child) => Theme(
            data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(primary: primaryBlue),
            ),
            child: child!,
          ),
        );
        if (picked != null) {
          setState(() {
            _selectedDate = picked;
            _isLoadingPresensi = true;
          });
          _listenAbsensi();
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bgGrey,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 16, color: primaryBlue),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                formattedFallback,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textDark,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_drop_down, color: textGrey),
          ],
        ),
      ),
    );
  }

  Widget _buildDivisiDropdown() {
    if (_divisiList.isEmpty) return const LinearProgressIndicator();

    return DropdownButtonFormField<String>(
      value: _selectedDivisiId,
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: bgGrey,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryBlue, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        prefixIcon: const Icon(Icons.business, size: 18, color: primaryBlue),
      ),
      items: _divisiList
          .map((d) => DropdownMenuItem<String>(
                value: d['id'] as String,
                child: Text(
                  d['nama'] as String,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: textDark),
                ),
              ))
          .toList(),
      onChanged: (val) {
        if (val != null) {
          setState(() {
            _selectedDivisiId = val;
            _isLoadingPresensi = true;
          });
          _listenAbsensi();
        }
      },
    );
  }

  // 🔹 Status card untuk mobile (dengan onTap)
  Widget _buildStatusCard(
      String title, int count, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5)),
            const SizedBox(height: 6),
            Text('$count',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('user',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.8), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  // 🔹 Status card untuk desktop (dengan onTap)
  Widget _buildStatusCardExpanded(
      String title, int count, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.35),
                blurRadius: 12,
                offset: const Offset(0, 5),
              )
            ],
          ),
          child: Column(
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              Text('$count',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('user',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.8), fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // SECTION 2: AGENDA SEMINGGU
  // ===========================================================================

  Widget _buildAgendaSection() {
    final days = _weekDays(DateTime.now());

    if (_isMobile) {
      // layout mobile tetap sama (aman)
      return Container(
        decoration: _cardDecoration(),
        child: Column(
          children: days.map((d) => _buildAgendaDayRowMobile(d)).toList(),
        ),
      );
    }

    // LAYOUT DESKTOP - DIPERBAIKI untuk mencegah overflow
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header hari
          Row(
            children:
                days.map((d) => Expanded(child: _buildDayHeader(d))).toList(),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: borderColor),
          const SizedBox(height: 12),
          // Baris agenda dengan batasan tinggi maksimum
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: days.asMap().entries.map((entry) {
                  final i = entry.key;
                  final d = entry.value;
                  final items = _agendaForDay(d);
                  final isLast = i == days.length - 1;
                  return Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          right: isLast
                              ? BorderSide.none
                              : const BorderSide(color: borderColor, width: 1),
                        ),
                      ),
                      child: Column(
                        children: items.isEmpty
                            ? [
                                const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Text('-',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: textGrey, fontSize: 12)),
                                )
                              ]
                            : items
                                .map((item) => _buildAgendaChip(item))
                                .toList(),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayHeader(DateTime d) {
    final isToday = _isToday(d);
    return Column(
      children: [
        Text(
          _namaHari[d.weekday - 1],
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: isToday ? primaryBlue : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isToday ? primaryBlue : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '${d.day}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isToday ? Colors.white : textDark,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAgendaChip(Map<String, dynamic> item) {
    final tipe = item['tipe'] as String? ?? 'lainnya';
    final color = _tipeColor(tipe);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item['jam'] ?? '',
            style: TextStyle(
                fontSize: 10, color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            item['judul'] ?? '',
            style: const TextStyle(fontSize: 11, color: textDark),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAgendaDayRowMobile(DateTime d) {
    final isToday = _isToday(d);
    final items = _agendaForDay(d);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isToday ? primaryBlue.withOpacity(0.04) : Colors.transparent,
        border:
            Border(bottom: BorderSide(color: Colors.grey.shade100, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Text(
                  _namaHari[d.weekday - 1],
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isToday ? primaryBlue : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isToday ? primaryBlue : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${d.day}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: isToday ? Colors.white : textDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Tidak ada agenda',
                      style: TextStyle(color: Colors.grey[400], fontSize: 12),
                    ),
                  )
                : Column(
                    children:
                        items.map((item) => _buildAgendaChip(item)).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SECTION 3: PESERTA MAGANG
  // ===========================================================================

  Widget _buildPesertaSection() {
    if (_pesertaList.isEmpty) {
      return Container(
        height: 160,
        decoration: _cardDecoration(),
        child: const Center(
          child: Text(
            'Belum ada peserta magang',
            style: TextStyle(color: textGrey, fontSize: 14),
          ),
        ),
      );
    }

    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(right: 8),
        itemCount: _pesertaList.length,
        itemBuilder: (_, i) => _buildPesertaCard(_pesertaList[i]),
      ),
    );
  }

  Widget _buildPesertaCard(Map<String, dynamic> data) {
    final nama = data['nama'] ?? '-';
    final divisiId = data['idDivisi'] ?? '';
    final namaDivisi = _getNamaDivisi(divisiId);
    final kampus = data['asalKampus'] ?? '-';
    final String fotoBase64 = data['photoBase64'] ?? '';
    final initials = nama.isNotEmpty
        ? nama.trim().split(' ').take(2).map((w) => w[0]).join().toUpperCase()
        : '?';

    return Container(
      width: 150,
      margin: const EdgeInsets.only(left: 0, right: 12, top: 4, bottom: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: borderColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Foto
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: primaryBlue.withOpacity(0.12),
              border: Border.all(color: primaryBlue.withOpacity(0.3), width: 2),
            ),
            clipBehavior: Clip.hardEdge,
            child: fotoBase64.isNotEmpty
                ? Image.memory(
                    base64Decode(fotoBase64),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildPlaceholder(initials),
                  )
                : _buildPlaceholder(initials),
          ),
          const SizedBox(height: 10),
          // Nama
          Text(
            nama,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 4),
          // Divisi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: primaryBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              namaDivisi,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: primaryBlue,
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Kampus
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.school, size: 10, color: textGrey),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  kampus,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: textGrey,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(String initials) {
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: primaryBlue,
        ),
      ),
    );
  }

  // ===========================================================================
  // HELPERS UI
  // ===========================================================================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.08),
          blurRadius: 16,
          offset: const Offset(0, 4),
        )
      ],
    );
  }
}
