import 'package:flutter/material.dart';

class ManagePermohonanScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const ManagePermohonanScreen({Key? key, required this.onNavigate})
      : super(key: key);

  // Data dummy terpusat agar tidak duplikasi
  static const List<Map<String, String>> _dummyData = [
    {
      'tanggal': '10 Feb 2026',
      'nama': 'Budi Santoso',
      'phone': '08111222333',
      'email': 'budi@mail.com',
      'divisi': 'IT',
      'status': 'Belum Ditinjau',
    },
    {
      'tanggal': '09 Feb 2026',
      'nama': 'Siti Aminah',
      'phone': '08999888777',
      'email': 'siti@mail.com',
      'divisi': 'Keuangan',
      'status': 'Disetujui',
    },
    {
      'tanggal': '08 Feb 2026',
      'nama': 'Andi Permana',
      'phone': '08777666555',
      'email': 'andi@mail.com',
      'divisi': 'SDM',
      'status': 'Ditolak',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return ListView(
      padding: EdgeInsets.all(isMobile ? 16 : 30),
      children: [
        // ── JUDUL ──
        Text("Manajemen Permohonan Magang",
            style: TextStyle(
                fontSize: isMobile ? 18 : 24,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),

        // ── FILTER ──
        isMobile ? _buildMobileFilter() : _buildDesktopFilter(),

        const SizedBox(height: 20),

        // ── KONTEN ──
        isMobile
            ? _buildMobileCardList()
            : _buildDesktopTable(context),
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
        Expanded(flex: 1, child: _buildStatusDropdown()),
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
            Expanded(child: _buildStatusDropdown()),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      decoration: InputDecoration(
        hintText: "Search Name...",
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
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      hint: const Text("Divisi", overflow: TextOverflow.ellipsis),
      isExpanded: true,
      items: ['Semua Divisi', 'IT', 'Keuangan', 'SDM']
          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
          .toList(),
      onChanged: (_) {},
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      value: 'Semua',
      isExpanded: true,
      items: ['Semua', 'Belum Ditinjau', 'Disetujui', 'Ditolak']
          .map((v) => DropdownMenuItem(value: v, child: Text(v, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (_) {},
    );
  }

  // ─────────────────── DESKTOP TABLE ───────────────────
  Widget _buildDesktopTable(BuildContext context) {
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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.of(context).size.width - 60,
          ),
          child: DataTable(
            headingRowColor:
                MaterialStateProperty.all(const Color(0xFF0066B3)),
            columnSpacing: 20,
            horizontalMargin: 20,
            columns: const [
              DataColumn(
                  label: Text('Tanggal',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Nama',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('No Telp/WA',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Email',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Divisi',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Detail',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Status',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
            ],
            rows: _dummyData
                .map((d) => _buildDataRow(
                      d['tanggal']!,
                      d['nama']!,
                      d['phone']!,
                      d['email']!,
                      d['divisi']!,
                      d['status']!,
                    ))
                .toList(),
          ),
        ),
      ),
    );
  }

  DataRow _buildDataRow(String tanggal, String nama, String phone,
      String email, String divisi, String status) {
    final statusColor = _statusColor(status);
    return DataRow(cells: [
      DataCell(Text(tanggal, style: const TextStyle(fontSize: 13))),
      DataCell(Text(nama, style: const TextStyle(fontSize: 13))),
      DataCell(Text(phone, style: const TextStyle(fontSize: 13))),
      DataCell(Text(email, style: const TextStyle(fontSize: 13))),
      DataCell(Text(divisi, style: const TextStyle(fontSize: 13))),
      DataCell(
        SizedBox(
          height: 32,
          child: ElevatedButton(
            onPressed: () => onNavigate('Detail Permohonan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0066B3),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text("Tinjau",
                style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ),
      ),
      DataCell(_buildStatusBadge(status, statusColor)),
    ]);
  }

  // ─────────────────── MOBILE CARDS ────────────────────
  Widget _buildMobileCardList() {
    return Column(
      children: _dummyData.map((d) => _buildPermohonanCard(d)).toList(),
    );
  }

  Widget _buildPermohonanCard(Map<String, String> data) {
    final statusColor = _statusColor(data['status']!);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris atas: Nama + Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(data['nama']!,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(data['status']!, statusColor),
            ],
          ),
          const SizedBox(height: 10),

          // Info rows
          _buildInfoRow(Icons.calendar_today, data['tanggal']!),
          const SizedBox(height: 4),
          _buildInfoRow(Icons.phone, data['phone']!),
          const SizedBox(height: 4),
          _buildInfoRow(Icons.email, data['email']!),
          const SizedBox(height: 4),
          _buildInfoRow(Icons.business, data['divisi']!),

          const Divider(height: 20),

          // Tombol Tinjau
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => onNavigate('Detail Permohonan'),
              icon: const Icon(Icons.visibility, size: 16, color: Colors.white),
              label: const Text("Tinjau Permohonan",
                  style: TextStyle(color: Colors.white, fontSize: 13)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066B3),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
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
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 11),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[500]),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Disetujui':
        return Colors.green;
      case 'Ditolak':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}