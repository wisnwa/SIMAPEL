import 'package:flutter/material.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final padding = isMobile ? 16.0 : 30.0;

    return ListView(
      padding: EdgeInsets.all(padding),
      children: [
        const Text("PRESENSI",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        _buildPresensiCard(context, isMobile),

        const SizedBox(height: 24),

        const Text("AGENDA SEMINGGU",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        _buildAgendaSection(context, isMobile),

        const SizedBox(height: 40),

        const Text("PESERTA MAGANG",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        _buildChartCard(),
      ],
    );
  }

  // ─────────────────── PRESENSI CARD ───────────────────
  Widget _buildPresensiCard(BuildContext context, bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 30),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text("Selasa, 10 Februari 2026",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(20)),
                child: const Text("IT",
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          isMobile
              ? GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: [
                    _buildStatusCard("ALFA", "10 User", const Color(0xFFF4B400)),
                    _buildStatusCard("IZIN", "5 User", const Color(0xFF4285F4)),
                    _buildStatusCard("SAKIT", "4 User", const Color(0xFFDB4437)),
                    _buildStatusCard("HADIR", "30 User", const Color(0xFF0F9D58)),
                  ],
                )
              : Row(
                  children: [
                    _buildStatusCardExpanded("ALFA", "10 User", const Color(0xFFF4B400)),
                    _buildStatusCardExpanded("IZIN", "5 User", const Color(0xFF4285F4)),
                    _buildStatusCardExpanded("SAKIT", "4 User", const Color(0xFFDB4437)),
                    _buildStatusCardExpanded("HADIR", "30 User", const Color(0xFF0F9D58)),
                  ],
                ),
        ],
      ),
    );
  }

  // ─────────────────── AGENDA SECTION ──────────────────
  Widget _buildAgendaSection(BuildContext context, bool isMobile) {
    // ✅ Typed explicitly sebagai List<Map<String, dynamic>> agar tidak ada masalah cast
    final List<Map<String, dynamic>> agendaData = [
      {
        'hari': 'Sen',
        'tanggal': '09',
        'isToday': false,
        'agenda': <Map<String, dynamic>>[
          {'judul': 'Briefing Divisi IT', 'jam': '08:00', 'color': const Color(0xFF4285F4)},
          {'judul': 'Review Project', 'jam': '13:00', 'color': const Color(0xFF0F9D58)},
        ],
      },
      {
        'hari': 'Sel',
        'tanggal': '10',
        'isToday': true,
        'agenda': <Map<String, dynamic>>[
          {'judul': 'Stand-up Meeting', 'jam': '09:00', 'color': const Color(0xFF4285F4)},
          {'judul': 'Presentasi Magang', 'jam': '14:00', 'color': const Color(0xFFF4B400)},
          {'judul': 'Evaluasi Mingguan', 'jam': '16:00', 'color': const Color(0xFFDB4437)},
        ],
      },
      {
        'hari': 'Rab',
        'tanggal': '11',
        'isToday': false,
        'agenda': <Map<String, dynamic>>[
          {'judul': 'Workshop Flutter', 'jam': '10:00', 'color': const Color(0xFF0F9D58)},
        ],
      },
      {
        'hari': 'Kam',
        'tanggal': '12',
        'isToday': false,
        'agenda': <Map<String, dynamic>>[
          {'judul': 'Rapat Koordinasi', 'jam': '08:30', 'color': const Color(0xFF4285F4)},
          {'judul': 'Demo Fitur Baru', 'jam': '15:00', 'color': const Color(0xFFDB4437)},
        ],
      },
      {
        'hari': 'Jum',
        'tanggal': '13',
        'isToday': false,
        'agenda': <Map<String, dynamic>>[
          {'judul': 'Laporan Mingguan', 'jam': '09:00', 'color': const Color(0xFFF4B400)},
          {'judul': 'Penutupan Sprint', 'jam': '16:00', 'color': const Color(0xFF0F9D58)},
        ],
      },
      {
        'hari': 'Sab',
        'tanggal': '14',
        'isToday': false,
        'agenda': <Map<String, dynamic>>[],
      },
      {
        'hari': 'Min',
        'tanggal': '15',
        'isToday': false,
        'agenda': <Map<String, dynamic>>[],
      },
    ];

    if (isMobile) {
      return Container(
        decoration: _cardDecoration(),
        child: Column(
          children: agendaData.map((day) => _buildAgendaDayRow(day)).toList(),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: agendaData.map((day) {
                return Expanded(
                  child: _buildDayHeader(
                    day['hari'] as String,
                    day['tanggal'] as String,
                    day['isToday'] as bool,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: agendaData.map((day) {
                  // ✅ Fix: sudah typed, tidak perlu cast ulang
                  final agendaList =
                      day['agenda'] as List<Map<String, dynamic>>;
                  return Expanded(
                    child: Column(
                      children: agendaList.isEmpty
                          ? [
                              Container(
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 4),
                                padding: const EdgeInsets.all(8),
                                child: const Text('-',
                                    style: TextStyle(
                                        color: Colors.grey, fontSize: 12),
                                    textAlign: TextAlign.center),
                              ),
                            ]
                          : agendaList
                              .map((item) => _buildAgendaChip(item))
                              .toList(),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildDayHeader(String hari, String tanggal, bool isToday) {
    return Column(
      children: [
        Text(hari,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isToday ? const Color(0xFF0066B3) : Colors.grey[600])),
        const SizedBox(height: 6),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isToday ? const Color(0xFF0066B3) : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(tanggal,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isToday ? Colors.white : Colors.black87)),
          ),
        ),
      ],
    );
  }

  Widget _buildAgendaChip(Map<String, dynamic> item) {
    final color = item['color'] as Color;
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
          Text(item['jam'] as String,
              style: TextStyle(
                  fontSize: 10, color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(item['judul'] as String,
              style: const TextStyle(fontSize: 11, color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _buildAgendaDayRow(Map<String, dynamic> day) {
    final isToday = day['isToday'] as bool;
    // ✅ Fix: sudah typed, tidak perlu cast ulang
    final agendaList = day['agenda'] as List<Map<String, dynamic>>;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isToday
            ? const Color(0xFF0066B3).withOpacity(0.04)
            : Colors.transparent,
        border: Border(
            bottom: BorderSide(color: Colors.grey.shade100, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Text(day['hari'] as String,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: isToday
                            ? const Color(0xFF0066B3)
                            : Colors.grey[600])),
                const SizedBox(height: 4),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isToday
                        ? const Color(0xFF0066B3)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(day['tanggal'] as String,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isToday ? Colors.white : Colors.black87)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: agendaList.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Tidak ada agenda',
                        style:
                            TextStyle(color: Colors.grey[400], fontSize: 12)),
                  )
                : Column(
                    children: agendaList
                        .map((item) => _buildAgendaChip(item))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────── CHART CARD ──────────────────
  Widget _buildChartCard() {
    return Container(
      height: 350,
      padding: const EdgeInsets.all(30),
      decoration: _cardDecoration(),
      child: const Center(
        child: Text(
            "Area Barchart (Data Dummy)\nNanti di-implementasi menggunakan package fl_chart",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey)),
      ),
    );
  }

  // ──────────── STATUS CARD (Mobile: grid item) ─────────
  Widget _buildStatusCard(String title, String count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(10)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(count,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // ──────────── STATUS CARD (Desktop: row expanded) ─────
  Widget _buildStatusCardExpanded(String title, String count, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(vertical: 30),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(10)),
        child: Column(
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(count,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // ───────────────────── HELPERS ───────────────────────
  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
      ],
    );
  }
}