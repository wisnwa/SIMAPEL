import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MODEL
// ─────────────────────────────────────────────────────────────────────────────

enum TipeAgenda { meeting, tugas, acara, pengumuman, lainnya }

extension TipeAgendaExt on TipeAgenda {
  String get label {
    switch (this) {
      case TipeAgenda.meeting:
        return 'Meeting';
      case TipeAgenda.tugas:
        return 'Tugas';
      case TipeAgenda.acara:
        return 'Acara';
      case TipeAgenda.pengumuman:
        return 'Pengumuman';
      case TipeAgenda.lainnya:
        return 'Lainnya';
    }
  }

  Color get color {
    switch (this) {
      case TipeAgenda.meeting:
        return const Color(0xFF4285F4);
      case TipeAgenda.tugas:
        return const Color(0xFFF4B400);
      case TipeAgenda.acara:
        return const Color(0xFF0F9D58);
      case TipeAgenda.pengumuman:
        return const Color(0xFFDB4437);
      case TipeAgenda.lainnya:
        return const Color(0xFF9B59B6);
    }
  }

  IconData get icon {
    switch (this) {
      case TipeAgenda.meeting:
        return Icons.groups;
      case TipeAgenda.tugas:
        return Icons.task_alt;
      case TipeAgenda.acara:
        return Icons.celebration;
      case TipeAgenda.pengumuman:
        return Icons.campaign;
      case TipeAgenda.lainnya:
        return Icons.event_note;
    }
  }
}

class AgendaItem {
  final String id;
  String judul;
  String? deskripsi;
  DateTime tanggal;
  String jam;
  String? jamSelesai;
  TipeAgenda tipe;
  bool aktif;

  AgendaItem({
    required this.id,
    required this.judul,
    this.deskripsi,
    required this.tanggal,
    required this.jam,
    this.jamSelesai,
    required this.tipe,
    this.aktif = true,
  });

  // ── Konversi dari Firestore Document ────────────────────────────────────
  factory AgendaItem.fromFirestore(DocumentSnapshot doc) {
    try {
      final data = doc.data() as Map<String, dynamic>;
      // Timestamp bisa null jika dokumen rusak — fallback ke hari ini
      DateTime tanggal;
      final ts = data['tanggal'];
      if (ts is Timestamp) {
        tanggal = ts.toDate();
      } else {
        tanggal = DateTime.now();
      }
      return AgendaItem(
        id: doc.id,
        judul: (data['judul'] as String?) ?? '',
        deskripsi: data['deskripsi'] as String?,
        tanggal: tanggal,
        jam: (data['jam'] as String?) ?? '00:00',
        jamSelesai: data['jamSelesai'] as String?,
        tipe: TipeAgenda.values.firstWhere(
          (e) => e.name == (data['tipe'] as String?),
          orElse: () => TipeAgenda.lainnya,
        ),
        aktif: (data['aktif'] as bool?) ?? true,
      );
    } catch (e) {
      debugPrint('fromFirestore error on doc \${doc.id}: \$e');
      // Return item placeholder agar satu dokumen rusak tidak crash seluruh list
      return AgendaItem(
        id: doc.id,
        judul: '[Data tidak valid]',
        tanggal: DateTime.now(),
        jam: '00:00',
        tipe: TipeAgenda.lainnya,
        aktif: false,
      );
    }
  }

  // ── Konversi ke Map untuk Firestore ─────────────────────────────────────
  // Field nullable TIDAK dimasukkan jika null agar tidak ada nilai null
  // eksplisit di Firestore yang bisa menyebabkan cast error saat dibaca.
  Map<String, dynamic> toFirestore() {
    final map = <String, dynamic>{
      'judul': judul,
      'tanggal': Timestamp.fromDate(
        DateTime(tanggal.year, tanggal.month, tanggal.day),
      ),
      'jam': jam,
      'tipe': tipe.name,
      'aktif': aktif,
    };
    if (deskripsi != null && deskripsi!.isNotEmpty) {
      map['deskripsi'] = deskripsi;
    }
    if (jamSelesai != null && jamSelesai!.isNotEmpty) {
      map['jamSelesai'] = jamSelesai;
    }
    return map;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FIRESTORE SERVICE
// ─────────────────────────────────────────────────────────────────────────────

class AgendaService {
  static final _db = FirebaseFirestore.instance;
  static CollectionReference get _col => _db.collection('agendas');

  /// Aktifkan offline persistence — panggil sekali di main() sebelum runApp().
  /// Dengan ini data tetap terbaca dari cache lokal saat restart / offline.
  static void enableOffline() {
    _db.settings = const Settings(
      persistenceEnabled: true, // cache lokal di device
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  /// Stream realtime semua agenda aktif.
  /// Sorting dilakukan di sisi Dart agar tidak perlu Composite Index Firestore.
  static Stream<List<AgendaItem>> streamAll() {
    return _col.where('aktif', isEqualTo: true).snapshots().map((snap) {
      final items = <AgendaItem>[];
      for (final doc in snap.docs) {
        try {
          items.add(AgendaItem.fromFirestore(doc));
        } catch (e) {
          debugPrint('Skip doc \${doc.id}: \$e');
        }
      }
      items.sort((a, b) => a.tanggal.compareTo(b.tanggal));
      return items;
    });
  }

  /// Tambah agenda baru — Firestore akan generate ID otomatis
  static Future<void> tambah(AgendaItem item) async {
    await _col.add(item.toFirestore());
  }

  /// Update agenda yang sudah ada berdasarkan ID
  static Future<void> update(AgendaItem item) async {
    await _col.doc(item.id).update(item.toFirestore());
  }

  /// Soft delete: set aktif = false (data tetap tersimpan di Firestore)
  static Future<void> hapus(String id) async {
    await _col.doc(id).update({'aktif': false});
  }

  // Gunakan hapusPermanent jika ingin benar-benar menghapus dokumen
  // static Future<void> hapusPermanent(String id) => _col.doc(id).delete();
}

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({Key? key}) : super(key: key);

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  int _viewMode = 0;
  late DateTime _focusDate;
  TipeAgenda? _filterTipe;

  // ── List lokal yang di-sync dari Firestore via Stream ────────────────────
  List<AgendaItem> _agendaList = [];
  bool _isLoading = true;
  StreamSubscription<List<AgendaItem>>? _agendaSub;

  // ── Warna tema ───────────────────────────────────────────────────────────
  static const Color primaryBlue = Color(0xFF0066B3);
  static const Color lightBlue = Color(0xFFE8F4FD);
  static const Color bgGrey = Color(0xFFF5F6FA);
  static const Color borderColor = Color(0xFFDDE3EE);
  static const Color textDark = Color(0xFF1E2B3C);
  static const Color textGrey = Color(0xFF6B7A8D);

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

  bool get _isMobile => MediaQuery.of(context).size.width < 600;

  @override
  void initState() {
    super.initState();
    _focusDate = DateTime.now();
    _tabController = TabController(length: 2, vsync: this);
    _tabController
        .addListener(() => setState(() => _viewMode = _tabController.index));

    // ── Aktifkan offline cache sebelum subscribe ─────────────────────────
    // Harus dipanggil sebelum query pertama agar cache lokal aktif.
    AgendaService.enableOffline();

    // ── Subscribe ke Firestore stream ────────────────────────────────────
    _agendaSub = AgendaService.streamAll().listen(
      (items) {
        if (mounted) {
          setState(() {
            _agendaList = items;
            _isLoading = false;
          });
        }
      },
      onError: (e) {
        debugPrint('Firestore stream error: $e');
        if (mounted) setState(() => _isLoading = false);
      },
    );
  }

  @override
  void dispose() {
    _agendaSub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  // ── Helpers tanggal ──────────────────────────────────────────────────────

  DateTime _senin(DateTime date) =>
      date.subtract(Duration(days: date.weekday - 1));

  List<DateTime> _weekDays(DateTime date) {
    final mon = _senin(date);
    return List.generate(7, (i) => mon.add(Duration(days: i)));
  }

  List<DateTime?> _monthCells(DateTime date) {
    final first = DateTime(date.year, date.month, 1);
    final last = DateTime(date.year, date.month + 1, 0);
    return [
      for (int i = 0; i < first.weekday - 1; i++) null,
      for (int d = 1; d <= last.day; d++) DateTime(date.year, date.month, d),
    ];
  }

  List<AgendaItem> _agendaForDay(DateTime date) {
    return _agendaList.where((a) {
      final sameDay = a.tanggal.year == date.year &&
          a.tanggal.month == date.month &&
          a.tanggal.day == date.day;
      final tipeOk = _filterTipe == null || a.tipe == _filterTipe;
      return sameDay && a.aktif && tipeOk;
    }).toList()
      ..sort((a, b) => a.jam.compareTo(b.jam));
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  // ── Navigasi ─────────────────────────────────────────────────────────────
  void _prev() => setState(() {
        _focusDate = _viewMode == 0
            ? _focusDate.subtract(const Duration(days: 7))
            : DateTime(_focusDate.year, _focusDate.month - 1);
      });

  void _next() => setState(() {
        _focusDate = _viewMode == 0
            ? _focusDate.add(const Duration(days: 7))
            : DateTime(_focusDate.year, _focusDate.month + 1);
      });

  void _goToday() => setState(() => _focusDate = DateTime.now());

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primaryBlue),
            )
          : Column(
              children: [
                _buildHeader(),
                _buildTabBar(),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildWeeklyView(),
                      _buildMonthlyView(),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFormAgenda(null),
        backgroundColor: primaryBlue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Tambah Agenda',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    final weekDays = _weekDays(_focusDate);
    final rangeLabel = _viewMode == 0
        ? '${weekDays.first.day} – ${weekDays.last.day} ${_namaBulan[weekDays.last.month - 1]} ${weekDays.last.year}'
        : '${_namaBulan[_focusDate.month - 1]} ${_focusDate.year}';

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding:
          EdgeInsets.fromLTRB(_isMobile ? 16 : 28, 16, _isMobile ? 16 : 28, 14),
      child: _isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: lightBlue,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.calendar_month,
                        color: primaryBlue, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Manajemen Agenda',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: textDark)),
                          Text('Pengaturan > Agenda',
                              style: TextStyle(fontSize: 11, color: textGrey)),
                        ]),
                  ),
                  _buildTotalBadge(),
                ]),
                const SizedBox(height: 12),
                _buildNavRow(rangeLabel),
              ],
            )
          : Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: lightBlue, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.calendar_month,
                    color: primaryBlue, size: 24),
              ),
              const SizedBox(width: 14),
              const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Manajemen Agenda',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: textDark)),
                    SizedBox(height: 2),
                    Text('Pengaturan > Agenda',
                        style: TextStyle(fontSize: 12, color: textGrey)),
                  ]),
              const Spacer(),
              _buildNavRow(rangeLabel),
              const SizedBox(width: 16),
              _buildTotalBadge(),
            ]),
    );
  }

  Widget _buildNavRow(String rangeLabel) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _navBtn(Icons.chevron_left, _prev),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: _goToday,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Text(rangeLabel,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: primaryBlue)),
          ),
        ),
        const SizedBox(width: 4),
        _navBtn(Icons.chevron_right, _next),
        const SizedBox(width: 8),
        _todayBtn(),
      ],
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor)),
          child: Icon(icon, size: 20, color: textDark),
        ),
      );

  Widget _todayBtn() => OutlinedButton(
        onPressed: _goToday,
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryBlue,
          side: const BorderSide(color: primaryBlue),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Text('Hari Ini',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      );

  Widget _buildTotalBadge() {
    final total = _agendaList.where((a) => a.aktif).length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: lightBlue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.event_note, size: 14, color: primaryBlue),
        const SizedBox(width: 6),
        Text('$total Agenda',
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: primaryBlue)),
      ]),
    );
  }

  // ── Tab Bar ───────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: Column(children: [
        Row(children: [
          Expanded(
            child: TabBar(
              controller: _tabController,
              labelColor: primaryBlue,
              unselectedLabelColor: textGrey,
              indicatorColor: primaryBlue,
              indicatorWeight: 3,
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              unselectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w400, fontSize: 14),
              tabs: const [
                Tab(icon: Icon(Icons.view_week, size: 16), text: 'Mingguan'),
                Tab(
                    icon: Icon(Icons.calendar_view_month, size: 16),
                    text: 'Bulanan'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _buildFilterChip(),
          ),
        ]),
        const Divider(height: 1, thickness: 1, color: borderColor),
      ]),
    );
  }

  Widget _buildFilterChip() {
    return PopupMenuButton<TipeAgenda?>(
      onSelected: (val) => setState(() => _filterTipe = val),
      itemBuilder: (_) => [
        const PopupMenuItem(value: null, child: Text('Semua Tipe')),
        ...TipeAgenda.values.map((t) => PopupMenuItem(
              value: t,
              child: Row(children: [
                Icon(t.icon, color: t.color, size: 16),
                const SizedBox(width: 8),
                Text(t.label),
              ]),
            )),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _filterTipe != null
              ? _filterTipe!.color.withOpacity(0.1)
              : lightBlue,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: _filterTipe != null
                  ? _filterTipe!.color.withOpacity(0.4)
                  : const Color(0xFFBFDBFE)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.filter_list,
              size: 14, color: _filterTipe?.color ?? primaryBlue),
          const SizedBox(width: 4),
          Text(
            _filterTipe?.label ?? 'Filter',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _filterTipe?.color ?? primaryBlue),
          ),
        ]),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // VIEW MINGGUAN
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildWeeklyView() {
    final days = _weekDays(_focusDate);
    final padding = _isMobile ? 16.0 : 24.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(children: [
        _buildWeeklySummary(days),
        const SizedBox(height: 20),
        _isMobile ? _buildWeeklyMobile(days) : _buildWeeklyDesktop(days),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _buildWeeklySummary(List<DateTime> days) {
    final allItems = days.expand((d) => _agendaForDay(d)).toList();
    final counts = <TipeAgenda, int>{};
    for (final t in TipeAgenda.values) {
      counts[t] = allItems.where((a) => a.tipe == t).length;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ringkasan Minggu Ini',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: textDark)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: TipeAgenda.values.map((t) {
            final count = counts[t] ?? 0;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: t.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: t.color.withOpacity(0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(t.icon, size: 13, color: t.color),
                const SizedBox(width: 5),
                Text('${t.label}: $count',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: t.color)),
              ]),
            );
          }).toList(),
        ),
      ]),
    );
  }

  Widget _buildWeeklyDesktop(List<DateTime> days) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)
        ],
      ),
      child: Column(children: [
        Container(
          decoration: const BoxDecoration(
            color: primaryBlue,
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: Row(
            children: days.map((d) {
              final today = _isToday(d);
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: today
                      ? BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(0))
                      : null,
                  child: Column(children: [
                    Text(_namaHari[d.weekday - 1],
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: today ? Colors.white : Colors.white70)),
                    const SizedBox(height: 4),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: today ? Colors.white : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text('${d.day}',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: today ? primaryBlue : Colors.white)),
                      ),
                    ),
                  ]),
                ),
              );
            }).toList(),
          ),
        ),
        IntrinsicHeight(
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
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      ...items.map((item) => _buildAgendaChipDesktop(item)),
                      InkWell(
                        onTap: () => _showFormAgenda(null, defaultDate: d),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: borderColor, style: BorderStyle.solid),
                          ),
                          child:
                              const Icon(Icons.add, size: 14, color: textGrey),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ]),
    );
  }

  Widget _buildWeeklyMobile(List<DateTime> days) {
    return Column(
      children: days.map((d) {
        final items = _agendaForDay(d);
        final today = _isToday(d);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: today ? primaryBlue.withOpacity(0.4) : borderColor,
                width: today ? 1.5 : 1),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)
            ],
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: today ? lightBlue : const Color(0xFFF8F9FA),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: today ? primaryBlue : Colors.transparent,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: today ? primaryBlue : borderColor),
                  ),
                  child: Center(
                    child: Text('${d.day}',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: today ? Colors.white : textDark)),
                  ),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_namaHari[d.weekday - 1],
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: today ? primaryBlue : textDark)),
                  Text('${_namaBulan[d.month - 1]} ${d.year}',
                      style: const TextStyle(fontSize: 11, color: textGrey)),
                ]),
                const Spacer(),
                Text('${items.length} agenda',
                    style: const TextStyle(fontSize: 11, color: textGrey)),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _showFormAgenda(null, defaultDate: d),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        color: lightBlue,
                        borderRadius: BorderRadius.circular(6)),
                    child: const Icon(Icons.add, size: 16, color: primaryBlue),
                  ),
                ),
              ]),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: const [
                  Icon(Icons.event_available, size: 14, color: textGrey),
                  SizedBox(width: 6),
                  Text('Tidak ada agenda',
                      style: TextStyle(fontSize: 12, color: textGrey)),
                ]),
              )
            else
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                    children: items
                        .map((item) => _buildAgendaChipMobile(item))
                        .toList()),
              ),
          ]),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // VIEW BULANAN
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildMonthlyView() {
    final cells = _monthCells(_focusDate);
    final padding = _isMobile ? 12.0 : 24.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(children: [
        _buildMonthlyCalendar(cells),
        const SizedBox(height: 20),
        _buildMonthlyAgendaList(),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _buildMonthlyCalendar(List<DateTime?> cells) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)
        ],
      ),
      child: Column(children: [
        Container(
          decoration: const BoxDecoration(
            color: primaryBlue,
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: Row(
            children: _namaHari
                .map((h) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(h,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ),
                    ))
                .toList(),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: _isMobileStatic ? 1.0 : 1.2,
          ),
          itemCount: cells.length,
          itemBuilder: (_, i) {
            final d = cells[i];
            if (d == null) return const SizedBox();
            final items = _agendaForDay(d);
            final today = _isToday(d);
            final maxShow = _isMobile ? 1 : 2;

            return InkWell(
              onTap: () => _showDayDetailSheet(d),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: const BorderSide(color: borderColor, width: 0.5),
                    right: i % 7 != 6
                        ? const BorderSide(color: borderColor, width: 0.5)
                        : BorderSide.none,
                  ),
                  color: today ? lightBlue : Colors.transparent,
                ),
                padding: const EdgeInsets.all(4),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: today ? primaryBlue : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text('${d.day}',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: today ? Colors.white : textDark)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      ...items.take(maxShow).map((item) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 2),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 3, vertical: 1),
                            decoration: BoxDecoration(
                              color: item.tipe.color.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(3),
                              border: Border(
                                  left: BorderSide(
                                      color: item.tipe.color, width: 2)),
                            ),
                            child: Text(item.judul,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 8,
                                    color: item.tipe.color,
                                    fontWeight: FontWeight.w600)),
                          )),
                      if (items.length > maxShow)
                        Text('+${items.length - maxShow}',
                            style:
                                const TextStyle(fontSize: 8, color: textGrey)),
                    ]),
              ),
            );
          },
        ),
      ]),
    );
  }

  Widget _buildMonthlyAgendaList() {
    final items = _agendaList.where((a) {
      final inMonth = a.tanggal.year == _focusDate.year &&
          a.tanggal.month == _focusDate.month;
      final tipeOk = _filterTipe == null || a.tipe == _filterTipe;
      return inMonth && tipeOk;
    }).toList()
      ..sort((a, b) => a.tanggal.compareTo(b.tanggal));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.list_alt, color: primaryBlue, size: 18),
          const SizedBox(width: 8),
          Text(
              'Semua Agenda — ${_namaBulan[_focusDate.month - 1]} ${_focusDate.year}',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: textDark)),
          const Spacer(),
          Text('${items.length} item',
              style: const TextStyle(fontSize: 12, color: textGrey)),
        ]),
        const Divider(height: 20),
        if (items.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Column(children: [
                Icon(Icons.event_busy, size: 40, color: textGrey),
                SizedBox(height: 10),
                Text('Tidak ada agenda bulan ini',
                    style: TextStyle(color: textGrey, fontSize: 13)),
              ]),
            ),
          )
        else
          ...items.map((item) => _buildAgendaListTile(item)),
      ]),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CHIP / TILE WIDGETS
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildAgendaChipDesktop(AgendaItem item) {
    return GestureDetector(
      onTap: () => _showDetailAgenda(item),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: item.tipe.color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border(left: BorderSide(color: item.tipe.color, width: 3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.jam,
              style: TextStyle(
                  fontSize: 9,
                  color: item.tipe.color,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 1),
          Text(item.judul,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: textDark)),
        ]),
      ),
    );
  }

  Widget _buildAgendaChipMobile(AgendaItem item) {
    return GestureDetector(
      onTap: () => _showDetailAgenda(item),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: item.tipe.color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: item.tipe.color, width: 3)),
        ),
        child: Row(children: [
          Icon(item.tipe.icon, size: 14, color: item.tipe.color),
          const SizedBox(width: 8),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(item.judul,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textDark)),
                Text(
                    '${item.jam}${item.jamSelesai != null ? " – ${item.jamSelesai}" : ""} · ${item.tipe.label}',
                    style: TextStyle(fontSize: 11, color: item.tipe.color)),
              ])),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 16, color: textGrey),
            onSelected: (v) {
              if (v == 'edit') _showFormAgenda(item);
              if (v == 'delete') _konfirmasiHapus(item);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    Icon(Icons.edit, size: 14, color: primaryBlue),
                    SizedBox(width: 8),
                    Text('Edit')
                  ])),
              PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete, size: 14, color: Color(0xFFDC2626)),
                    SizedBox(width: 8),
                    Text('Hapus', style: TextStyle(color: Color(0xFFDC2626)))
                  ])),
            ],
          ),
        ]),
      ),
    );
  }

  Widget _buildAgendaListTile(AgendaItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: item.tipe.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(item.tipe.icon, color: item.tipe.color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.judul,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
          const SizedBox(height: 2),
          Text(
            '${item.tanggal.day} ${_namaBulan[item.tanggal.month - 1]}  •  ${item.jam}${item.jamSelesai != null ? " – ${item.jamSelesai}" : ""}',
            style: const TextStyle(fontSize: 11, color: textGrey),
          ),
        ])),
        _buildTipeBadge(item.tipe),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, size: 16, color: textGrey),
          onSelected: (v) {
            if (v == 'edit') _showFormAgenda(item);
            if (v == 'delete') _konfirmasiHapus(item);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
                value: 'edit',
                child: Row(children: [
                  Icon(Icons.edit, size: 14, color: primaryBlue),
                  SizedBox(width: 8),
                  Text('Edit')
                ])),
            PopupMenuItem(
                value: 'delete',
                child: Row(children: [
                  Icon(Icons.delete, size: 14, color: Color(0xFFDC2626)),
                  SizedBox(width: 8),
                  Text('Hapus', style: TextStyle(color: Color(0xFFDC2626)))
                ])),
          ],
        ),
      ]),
    );
  }

  Widget _buildTipeBadge(TipeAgenda tipe) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tipe.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tipe.color.withOpacity(0.3)),
      ),
      child: Text(tipe.label,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.w700, color: tipe.color)),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DETAIL SHEET
  // ─────────────────────────────────────────────────────────────────────────
  void _showDayDetailSheet(DateTime date) {
    final items = _agendaForDay(date);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        builder: (_, ctrl) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _isToday(date) ? primaryBlue : lightBlue,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text('${date.day}',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: _isToday(date) ? Colors.white : primaryBlue)),
                ),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    '${_namaHari[date.weekday - 1]}, ${date.day} ${_namaBulan[date.month - 1]} ${date.year}',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textDark)),
                Text('${items.length} agenda',
                    style: const TextStyle(fontSize: 12, color: textGrey)),
              ]),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _showFormAgenda(null, defaultDate: date);
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8)),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Tambah',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ]),
            const Divider(height: 24),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text('Tidak ada agenda',
                          style: TextStyle(color: textGrey)))
                  : ListView(
                      controller: ctrl,
                      children:
                          items.map((i) => _buildAgendaChipMobile(i)).toList()),
            ),
          ]),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DETAIL AGENDA
  // ─────────────────────────────────────────────────────────────────────────
  void _showDetailAgenda(AgendaItem item) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: _isMobile ? double.infinity : 400,
          padding: const EdgeInsets.all(24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: item.tipe.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10)),
                    child:
                        Icon(item.tipe.icon, color: item.tipe.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(item.judul,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textDark)),
                        _buildTipeBadge(item.tipe),
                      ])),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 20, color: textGrey)),
                ]),
                const Divider(height: 24),
                _detailRow(Icons.calendar_today, 'Tanggal',
                    '${_namaHari[item.tanggal.weekday - 1]}, ${item.tanggal.day} ${_namaBulan[item.tanggal.month - 1]} ${item.tanggal.year}'),
                const SizedBox(height: 10),
                _detailRow(Icons.access_time, 'Waktu',
                    '${item.jam}${item.jamSelesai != null ? " – ${item.jamSelesai}" : ""}'),
                if (item.deskripsi != null) ...[
                  const SizedBox(height: 10),
                  _detailRow(Icons.notes, 'Deskripsi', item.deskripsi!),
                ],
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(
                      child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _konfirmasiHapus(item);
                    },
                    icon: const Icon(Icons.delete,
                        size: 14, color: Color(0xFFDC2626)),
                    label: const Text('Hapus',
                        style:
                            TextStyle(color: Color(0xFFDC2626), fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFDC2626)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8))),
                  )),
                  const SizedBox(width: 10),
                  Expanded(
                      child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showFormAgenda(item);
                    },
                    icon: const Icon(Icons.edit, size: 14),
                    label: const Text('Edit', style: TextStyle(fontSize: 13)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8))),
                  )),
                ]),
              ]),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 16, color: primaryBlue),
      const SizedBox(width: 10),
      SizedBox(
          width: 72,
          child: Text(label,
              style: const TextStyle(fontSize: 12, color: textGrey))),
      Expanded(
          child: Text(value,
              style: const TextStyle(
                  fontSize: 13, color: textDark, fontWeight: FontWeight.w500))),
    ]);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // FORM TAMBAH / EDIT — TERINTEGRASI FIRESTORE
  // ─────────────────────────────────────────────────────────────────────────
  void _showFormAgenda(AgendaItem? existing, {DateTime? defaultDate}) {
    final judulCtrl = TextEditingController(text: existing?.judul ?? '');
    final deskCtrl = TextEditingController(text: existing?.deskripsi ?? '');
    DateTime selDate = existing?.tanggal ?? defaultDate ?? DateTime.now();
    String selJam = existing?.jam ?? '08:00';
    String? selJamEnd = existing?.jamSelesai;
    TipeAgenda selTipe = existing?.tipe ?? TipeAgenda.meeting;
    final isEdit = existing != null;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          insetPadding: EdgeInsets.symmetric(
              horizontal: _isMobile ? 16 : 40, vertical: 24),
          child: Container(
            width: _isMobile ? double.infinity : 480,
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: lightBlue,
                            borderRadius: BorderRadius.circular(8)),
                        child: Icon(
                            isEdit ? Icons.edit_calendar : Icons.add_task,
                            color: primaryBlue,
                            size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(
                              isEdit ? 'Edit Agenda' : 'Tambah Agenda Baru',
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: textDark))),
                      IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close,
                              color: textGrey, size: 20)),
                    ]),
                    const Divider(height: 24),

                    // Judul
                    _formLabel('Judul Agenda *'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: judulCtrl,
                      style: const TextStyle(fontSize: 13, color: textDark),
                      decoration:
                          _inputDeco('contoh: Stand-up Meeting').copyWith(
                        prefixIcon:
                            const Icon(Icons.title, size: 18, color: textGrey),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Tipe
                    _formLabel('Tipe Agenda'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: TipeAgenda.values.map((t) {
                        final sel = selTipe == t;
                        return GestureDetector(
                          onTap: () => setLocal(() => selTipe = t),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: sel ? t.color : t.color.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color:
                                      sel ? t.color : t.color.withOpacity(0.3)),
                            ),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(t.icon,
                                  size: 13,
                                  color: sel ? Colors.white : t.color),
                              const SizedBox(width: 5),
                              Text(t.label,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: sel ? Colors.white : t.color)),
                            ]),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Tanggal
                    _formLabel('Tanggal *'),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) setLocal(() => selDate = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFBFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(children: [
                          const Icon(Icons.calendar_today,
                              size: 18, color: textGrey),
                          const SizedBox(width: 10),
                          Text(
                            '${_namaHari[selDate.weekday - 1]}, ${selDate.day} ${_namaBulan[selDate.month - 1]} ${selDate.year}',
                            style:
                                const TextStyle(fontSize: 13, color: textDark),
                          ),
                          const Spacer(),
                          const Icon(Icons.arrow_drop_down, color: textGrey),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Jam
                    Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            _formLabel('Jam Mulai *'),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                final t = await showTimePicker(
                                  context: ctx,
                                  initialTime: TimeOfDay(
                                    hour: int.parse(selJam.split(':')[0]),
                                    minute: int.parse(selJam.split(':')[1]),
                                  ),
                                );
                                if (t != null)
                                  setLocal(() => selJam =
                                      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
                              },
                              child: _timePickerBox(selJam),
                            ),
                          ])),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            _formLabel('Jam Selesai'),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                final init = selJamEnd != null
                                    ? TimeOfDay(
                                        hour:
                                            int.parse(selJamEnd!.split(':')[0]),
                                        minute:
                                            int.parse(selJamEnd!.split(':')[1]))
                                    : TimeOfDay.now();
                                final t = await showTimePicker(
                                    context: ctx, initialTime: init);
                                if (t != null)
                                  setLocal(() => selJamEnd =
                                      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
                              },
                              child:
                                  _timePickerBox(selJamEnd ?? '– Opsional –'),
                            ),
                          ])),
                    ]),
                    const SizedBox(height: 16),

                    // Deskripsi
                    _formLabel('Deskripsi'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: deskCtrl,
                      maxLines: 3,
                      style: const TextStyle(fontSize: 13, color: textDark),
                      decoration:
                          _inputDeco('Keterangan tambahan (opsional)').copyWith(
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 40),
                          child: Icon(Icons.notes, size: 18, color: textGrey),
                        ),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Tombol aksi
                    Row(children: [
                      Expanded(
                          child: OutlinedButton(
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: textGrey,
                            side: const BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 14)),
                        child: const Text('Batal'),
                      )),
                      const SizedBox(width: 12),
                      Expanded(
                          child: ElevatedButton.icon(
                        // ── SIMPAN KE FIRESTORE ──────────────────────
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (judulCtrl.text.trim().isEmpty) {
                                  _showSnack(
                                      'Judul agenda tidak boleh kosong!');
                                  return;
                                }
                                setLocal(() => isSaving = true);
                                try {
                                  if (isEdit) {
                                    // Update field lokal dulu
                                    existing!.judul = judulCtrl.text.trim();
                                    existing.deskripsi =
                                        deskCtrl.text.trim().isEmpty
                                            ? null
                                            : deskCtrl.text.trim();
                                    existing.tanggal = selDate;
                                    existing.jam = selJam;
                                    existing.jamSelesai = selJamEnd;
                                    existing.tipe = selTipe;
                                    // Kirim ke Firestore
                                    await AgendaService.update(existing);
                                  } else {
                                    // Buat objek baru (id dummy, akan di-replace Firestore)
                                    final newItem = AgendaItem(
                                      id: '',
                                      judul: judulCtrl.text.trim(),
                                      deskripsi: deskCtrl.text.trim().isEmpty
                                          ? null
                                          : deskCtrl.text.trim(),
                                      tanggal: selDate,
                                      jam: selJam,
                                      jamSelesai: selJamEnd,
                                      tipe: selTipe,
                                    );
                                    await AgendaService.tambah(newItem);
                                  }
                                  if (mounted) Navigator.pop(ctx);
                                  _showSnack(
                                      isEdit
                                          ? 'Agenda diperbarui!'
                                          : 'Agenda ditambahkan!',
                                      isSuccess: true);
                                } catch (e) {
                                  setLocal(() => isSaving = false);
                                  _showSnack(
                                      'Gagal menyimpan: ${e.toString()}');
                                }
                              },
                        icon: isSaving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : Icon(isEdit ? Icons.save : Icons.add, size: 16),
                        label: Text(
                            isSaving
                                ? 'Menyimpan...'
                                : isEdit
                                    ? 'Simpan Perubahan'
                                    : 'Tambah Agenda',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 14)),
                      )),
                    ]),
                  ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _timePickerBox(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(children: [
        const Icon(Icons.access_time, size: 18, color: textGrey),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 13, color: textDark)),
      ]),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HAPUS — TERINTEGRASI FIRESTORE
  // ─────────────────────────────────────────────────────────────────────────
  void _konfirmasiHapus(AgendaItem item) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Container(
          width: _isMobile ? double.infinity : 320,
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2), shape: BoxShape.circle),
              child: const Icon(Icons.delete_forever,
                  color: Color(0xFFDC2626), size: 28),
            ),
            const SizedBox(height: 16),
            const Text('Hapus Agenda?',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textDark)),
            const SizedBox(height: 8),
            Text('"${item.judul}" akan dihapus permanen.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: textGrey)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                    foregroundColor: textGrey,
                    side: const BorderSide(color: borderColor),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 12)),
                child: const Text('Batal'),
              )),
              const SizedBox(width: 10),
              Expanded(
                  child: ElevatedButton(
                // ── HAPUS DARI FIRESTORE ─────────────────────────
                onPressed: () async {
                  try {
                    await AgendaService.hapus(item.id);
                    if (mounted) Navigator.pop(context);
                    _showSnack('Agenda dihapus!', isSuccess: true);
                  } catch (e) {
                    _showSnack('Gagal menghapus: ${e.toString()}');
                  }
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 12)),
                child: const Text('Hapus',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              )),
            ]),
          ]),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SHARED HELPERS
  // ─────────────────────────────────────────────────────────────────────────
  static const bool _isMobileStatic = false;

  Widget _formLabel(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: textDark));

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textGrey, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFFAFBFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
    );
  }

  void _showSnack(String msg, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor:
          isSuccess ? const Color(0xFF16A34A) : const Color(0xFF0066B3),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      duration: const Duration(seconds: 2),
    ));
  }
}
