import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ManagePermohonanScreen extends StatefulWidget {
  final Function(String, {String? id}) onNavigate;
  const ManagePermohonanScreen({Key? key, required this.onNavigate})
      : super(key: key);

  @override
  State<ManagePermohonanScreen> createState() => _ManagePermohonanScreenState();
}

class _ManagePermohonanScreenState extends State<ManagePermohonanScreen> {
  // 1. Deklarasi Controller & State di level paling atas
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = "";
  String selectedDivisi = 'Semua Divisi';
  String selectedStatus = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Helper Lookup Nama Divisi
  String getNamaDivisi(String id, List<QueryDocumentSnapshot> divisiDocs) {
    if (id == '-' || id.isEmpty) return '-';
    try {
      final doc = divisiDocs.firstWhere(
        (d) => (d.data() as Map<String, dynamic>)['idDivisi'] == id,
      );
      return (doc.data() as Map<String, dynamic>)['namaDivisi'] ?? 'Tanpa Nama';
    } catch (e) {
      return id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    // KUNCI UTAMA: StreamBuilder Divisi di paling luar untuk data dropdown & lookup
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('divisi').snapshots(),
      builder: (context, divisiSnapshot) {
        final divisiDocs = divisiSnapshot.data?.docs ?? [];

        // Gunakan Scaffold atau Material supaya layout stabil
        return Scaffold(
          backgroundColor: const Color(0xFFF5F5F5),
          body: Column(
            children: [
              // --- AREA STATIC (TIDAK AKAN REBUILD OLEH STREAM DATA) ---
              Padding(
                padding: EdgeInsets.all(isMobile ? 16 : 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Manajemen Permohonan Magang",
                        style: TextStyle(
                            fontSize: isMobile ? 18 : 24,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),

                    // Filter Bar
                    isMobile
                        ? _buildMobileFilter(divisiDocs)
                        : _buildDesktopFilter(divisiDocs),
                  ],
                ),
              ),

              // --- AREA DYNAMIC (Hanya bagian ini yang rebuild saat data Firestore berubah) ---
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('submissions')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError)
                      return const Center(child: Text("Error"));
                    if (snapshot.connectionState == ConnectionState.waiting)
                      return const Center(child: CircularProgressIndicator());

                    // Logika Filter
                    final docs = snapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      bool matchName = (data['nama'] ?? '')
                          .toString()
                          .toLowerCase()
                          .contains(searchQuery.toLowerCase());
                      bool matchDivisi = (selectedDivisi == 'Semua Divisi' ||
                          (data['divisi'] ?? data['idDivisi']) ==
                              selectedDivisi);
                      bool matchStatus = (selectedStatus == 'Semua' ||
                          (data['status'] ?? 'pending')
                                  .toString()
                                  .toLowerCase() ==
                              selectedStatus.toLowerCase());
                      return matchName && matchDivisi && matchStatus;
                    }).toList();

                    return ListView(
                      padding:
                          EdgeInsets.symmetric(horizontal: isMobile ? 16 : 30),
                      children: [
                        docs.isEmpty
                            ? const Center(child: Text("Data tidak ditemukan"))
                            : (isMobile
                                ? _buildMobileCardList(docs, divisiDocs)
                                : _buildDesktopTable(
                                    context, docs, divisiDocs)),
                        const SizedBox(height: 30),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- UI FILTER (Kursor Dijamin Aman Karena di Luar Stream Data) ---

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        // Hanya update query, UI List di bawah yang akan bereaksi
        setState(() {
          searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: "Cari nama...",
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildDivisiDropdown(List<QueryDocumentSnapshot> divisiDocs) {
    List<DropdownMenuItem<String>> items = [
      const DropdownMenuItem(value: 'Semua Divisi', child: Text('Semua Divisi'))
    ];
    for (var doc in divisiDocs) {
      var data = doc.data() as Map<String, dynamic>;
      items.add(DropdownMenuItem(
          value: data['idDivisi'],
          child: Text(data['namaDivisi'] ?? "Tanpa Nama")));
    }
    return DropdownButtonFormField<String>(
      value: selectedDivisi,
      decoration: _dropdownDecoration(),
      items: items,
      onChanged: (val) => setState(() => selectedDivisi = val!),
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedStatus,
      decoration: _dropdownDecoration(),
      items: ['Semua', 'pending', 'Disetujui', 'Ditolak']
          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
          .toList(),
      onChanged: (val) => setState(() => selectedStatus = val!),
    );
  }

  InputDecoration _dropdownDecoration() => InputDecoration(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
      );

  Widget _buildDesktopFilter(List<QueryDocumentSnapshot> divisiDocs) {
    return Row(
      children: [
        Expanded(flex: 2, child: _buildSearchField()),
        const SizedBox(width: 16),
        Expanded(flex: 1, child: _buildDivisiDropdown(divisiDocs)),
        const SizedBox(width: 16),
        Expanded(flex: 1, child: _buildStatusDropdown()),
      ],
    );
  }

  Widget _buildMobileFilter(List<QueryDocumentSnapshot> divisiDocs) {
    return Column(
      children: [
        _buildSearchField(),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildDivisiDropdown(divisiDocs)),
            const SizedBox(width: 10),
            Expanded(child: _buildStatusDropdown()),
          ],
        ),
      ],
    );
  }

  // --- UI TABLE & CARDS ---

  Widget _buildDesktopTable(
      BuildContext context,
      List<QueryDocumentSnapshot> docs,
      List<QueryDocumentSnapshot> divisiDocs) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(15)),
      clipBehavior: Clip.hardEdge,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(const Color(0xFF0066B3)),
        columns: const [
          DataColumn(
              label: Text('Nama',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Divisi',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Kampus',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Aksi',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Status',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold))),
        ],
        rows: docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return DataRow(cells: [
            DataCell(Text(data['nama'] ?? '-')),
            DataCell(Text(getNamaDivisi(
                data['divisi'] ?? data['idDivisi'] ?? '-', divisiDocs))),
            DataCell(Text(data['asalKampus'] ?? '-')),
            DataCell(ElevatedButton(
              onPressed: () =>
                  widget.onNavigate('Detail Permohonan', id: doc.id),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0066B3)),
              child:
                  const Text("Tinjau", style: TextStyle(color: Colors.white)),
            )),
            DataCell(_buildStatusBadge(data['status'] ?? 'pending')),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _buildMobileCardList(List<QueryDocumentSnapshot> docs,
      List<QueryDocumentSnapshot> divisiDocs) {
    return Column(
      children: docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(data['nama'] ?? '-'),
            subtitle: Text(getNamaDivisi(
                data['divisi'] ?? data['idDivisi'] ?? '-', divisiDocs)),
            trailing: _buildStatusBadge(data['status'] ?? 'pending'),
            onTap: () => widget.onNavigate('Detail Permohonan', id: doc.id),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = status.toLowerCase() == 'disetujui'
        ? Colors.green
        : (status.toLowerCase() == 'ditolak' ? Colors.red : Colors.orange);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Text(status.toUpperCase(),
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
