import 'package:flutter/material.dart';

class PresensiScreen extends StatefulWidget {
  const PresensiScreen({Key? key}) : super(key: key);

  @override
  State<PresensiScreen> createState() => _PresensiScreenState();
}

class _PresensiScreenState extends State<PresensiScreen> {
  String selectedDivisi = 'Semua Divisi';
  final TextEditingController _searchController = TextEditingController();

  // Rasio flex tiap kolom (total = 12)
  // Nama, Jam, Status, Lokasi, Aktivitas, Lampiran, Aksi
  static const List<int> _colFlex = [2, 2, 1, 2, 3, 1, 1];

  static const List<Map<String, String?>> _dummyData = [
    {
      'nama': 'Narendra Vox',
      'tgl': '10 Feb 2026',
      'jam': '08:00 - 17:00',
      'status': 'Hadir',
      'aktivitas': 'Migrasi database Firestore dan integrasi UI.',
      'lokasi': 'Kantor Pusat',
      'lampiran': null,
    },
    {
      'nama': 'Siti Aminah',
      'tgl': '10 Feb 2026',
      'jam': '-',
      'status': 'Izin',
      'aktivitas': '-',
      'lokasi': '-',
      'lampiran': 'surat_izin_siti.pdf',
    },
    {
      'nama': 'Andi Permana',
      'tgl': '10 Feb 2026',
      'jam': '-',
      'status': 'Sakit',
      'aktivitas': '-',
      'lokasi': '-',
      'lampiran': 'surat_sakit_andi.pdf',
    },
    {
      'nama': 'Budi Santoso',
      'tgl': '10 Feb 2026',
      'jam': '-',
      'status': 'Alfa',
      'aktivitas': '-',
      'lokasi': '-',
      'lampiran': null,
    },
  ];

  Future<void> _selectDate(BuildContext context) async {
    await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Hadir':  return const Color(0xFF0F9D58);
      case 'Izin':   return const Color(0xFF2196F3);
      case 'Sakit':  return const Color(0xFFF44336);
      case 'Alfa':   return const Color(0xFFFFC107);
      default:       return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return ListView(
      padding: EdgeInsets.all(isMobile ? 16 : 30),
      children: [
        Text(
          "Monitoring Presensi & Logbook",
          style: TextStyle(
              fontSize: isMobile ? 18 : 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),

        isMobile ? _buildMobileFilter() : _buildDesktopFilter(),
        const SizedBox(height: 20),

        isMobile ? _buildMobileCards() : _buildDesktopTable(),
        const SizedBox(height: 24),

        isMobile
            ? SizedBox(width: double.infinity, child: _buildExportButton())
            : Align(alignment: Alignment.centerLeft, child: _buildExportButton()),
      ],
    );
  }

  // ─────────────────── FILTER ──────────────────────────
  Widget _buildDesktopFilter() {
    return Row(
      children: [
        Expanded(flex: 2, child: _buildSearchField()),
        const SizedBox(width: 16),
        Expanded(flex: 1, child: _buildDivisiDropdown()),
        const SizedBox(width: 16),
        Expanded(flex: 1, child: _buildDateField()),
      ],
    );
  }

  Widget _buildMobileFilter() {
    return Column(
      children: [
        _buildSearchField(),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildDivisiDropdown()),
            const SizedBox(width: 10),
            Expanded(child: _buildDateField()),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: "Cari Nama Peserta...",
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildDivisiDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedDivisi,
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      items: ['Semua Divisi', 'IT', 'HRD', 'Keuangan']
          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
          .toList(),
      onChanged: (val) => setState(() => selectedDivisi = val!),
    );
  }

  Widget _buildDateField() {
    return TextField(
      readOnly: true,
      onTap: () => _selectDate(context),
      decoration: InputDecoration(
        hintText: "Pilih Tanggal",
        suffixIcon:
            const Icon(Icons.calendar_month, color: Color(0xFF0066B3)),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  Widget _buildExportButton() {
    return ElevatedButton.icon(
      onPressed: () {},
      icon: const Icon(Icons.download, color: Colors.white, size: 18),
      label: const Text("Ekspor ke Excel",
          style: TextStyle(color: Colors.white)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green[700],
        padding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // ─────────────────── DESKTOP TABLE ───────────────────
  // Menggunakan LayoutBuilder agar tabel selalu full-width.
  // Lebar tiap kolom dihitung proporsional dari lebar aktual container,
  // dikurangi padding horizontal (16*2=32) agar tidak overflow.
  Widget _buildDesktopTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalFlex = _colFlex.fold(0, (a, b) => a + b);
          // Kurangi padding kiri+kanan dari total lebar
          final availableWidth = constraints.maxWidth - 32;
          final widths = _colFlex
              .map((f) => availableWidth * f / totalFlex)
              .toList();

          return Column(
            children: [
              // Header
              Container(
                color: const Color(0xFF0066B3),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    _buildHeaderCell(widths[0], 'Nama / Tgl'),
                    _buildHeaderCell(widths[1], 'Jam (M/P)'),
                    _buildHeaderCell(widths[2], 'Status'),
                    _buildHeaderCell(widths[3], 'Lokasi'),
                    _buildHeaderCell(widths[4], 'Ringkasan Aktivitas'),
                    _buildHeaderCell(widths[5], 'Lampiran'),
                    _buildHeaderCell(widths[6], 'Aksi'),
                  ],
                ),
              ),
              // Rows
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _dummyData.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, thickness: 1),
                itemBuilder: (_, i) =>
                    _buildDesktopRow(_dummyData[i], widths),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeaderCell(double width, String label) {
    return SizedBox(
      width: width,
      child: Text(label,
          style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13)),
    );
  }

  Widget _buildDesktopRow(Map<String, String?> d, List<double> widths) {
    final color = _statusColor(d['status']!);
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Nama & Tgl
          SizedBox(
            width: widths[0],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d['nama']!,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                Text(d['tgl']!,
                    style: const TextStyle(
                        fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          // Jam
          SizedBox(
            width: widths[1],
            child: Text(d['jam']!,
                style: const TextStyle(fontSize: 13)),
          ),
          // Status
          SizedBox(
            width: widths[2],
            child: _buildStatusBadge(d['status']!, color),
          ),
          // Lokasi
          SizedBox(
            width: widths[3],
            child: Text(d['lokasi']!,
                style: const TextStyle(fontSize: 13)),
          ),
          // Aktivitas
          SizedBox(
            width: widths[4],
            child: Text(d['aktivitas']!,
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
                style: const TextStyle(fontSize: 13)),
          ),
          // Lampiran
          SizedBox(
            width: widths[5],
            child: _buildLampiran(d['lampiran']),
          ),
          // Aksi
          SizedBox(
            width: widths[6],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit,
                      color: Colors.blue, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(Icons.delete,
                      color: Colors.red, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────── MOBILE CARDS ────────────────────
  Widget _buildMobileCards() {
    return Column(
      children: _dummyData.map((d) => _buildMobileCard(d)).toList(),
    );
  }

  Widget _buildMobileCard(Map<String, String?> d) {
    final color = _statusColor(d['status']!);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8)
        ],
      ),
      child: Column(
        children: [
          // Header card
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12)),
              border: Border(left: BorderSide(color: color, width: 4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d['nama']!,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(d['tgl']!,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                _buildStatusBadge(d['status']!, color),
              ],
            ),
          ),
          // Body card
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildInfoRow(Icons.access_time, "Jam", d['jam']!),
                const SizedBox(height: 6),
                _buildInfoRow(Icons.location_on, "Lokasi", d['lokasi']!),
                const SizedBox(height: 6),
                _buildInfoRow(
                    Icons.description, "Aktivitas", d['aktivitas']!),
                if (d['lampiran'] != null) ...[
                  const SizedBox(height: 6),
                  _buildInfoRow(
                      Icons.attach_file, "Lampiran", d['lampiran']!,
                      isLink: true),
                ],
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.edit, size: 15),
                      label: const Text("Edit",
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.blue,
                          visualDensity: VisualDensity.compact),
                    ),
                    TextButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.delete, size: 15),
                      label: const Text("Hapus",
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                          visualDensity: VisualDensity.compact),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────── HELPERS ─────────────────────────
  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(status,
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildLampiran(String? lampiran) {
    if (lampiran == null) {
      return const Text("-",
          style: TextStyle(color: Colors.grey, fontSize: 13));
    }
    return InkWell(
      onTap: () => debugPrint("Membuka: $lampiran"),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.picture_as_pdf, color: Colors.red, size: 16),
          SizedBox(width: 4),
          Text("Lihat",
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue,
                  decoration: TextDecoration.underline)),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value,
      {bool isLink = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: Colors.grey[500]),
        const SizedBox(width: 8),
        SizedBox(
          width: 72,
          child: Text(label,
              style: TextStyle(fontSize: 12, color: Colors.grey[500])),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: isLink ? Colors.blue : Colors.black87,
              decoration: isLink
                  ? TextDecoration.underline
                  : TextDecoration.none,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}