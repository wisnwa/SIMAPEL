import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageUserScreen extends StatefulWidget {
  final Function(String) onNavigate;
  const ManageUserScreen({Key? key, required this.onNavigate})
      : super(key: key);

  @override
  State<ManageUserScreen> createState() => _ManageUserScreenState();
}

class _ManageUserScreenState extends State<ManageUserScreen> {
  String searchQuery = "";
  String? selectedDivisi = 'Semua Divisi';

  // Helper untuk mendapatkan Nama Divisi berdasarkan ID
  String getNamaDivisi(String id, List<QueryDocumentSnapshot> divisiDocs) {
    if (id == '-' || id.isEmpty) return 'Tanpa Divisi';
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

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('divisi').snapshots(),
      builder: (context, divisiSnapshot) {
        // Ambil data divisi dari Firestore
        final divisiDocs = divisiSnapshot.data?.docs ?? [];

        return ListView(
          padding: EdgeInsets.all(isMobile ? 16 : 30),
          children: [
            // ── HEADER ──
            _buildHeader(isMobile),

            const SizedBox(height: 20),

            // ── FILTER ──
            isMobile
                ? Column(
                    children: [
                      _buildSearchField(),
                      const SizedBox(height: 12),
                      _buildDivisiDropdown(divisiDocs),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(flex: 2, child: _buildSearchField()),
                      const SizedBox(width: 16),
                      Expanded(
                          flex: 1, child: _buildDivisiDropdown(divisiDocs)),
                    ],
                  ),

            const SizedBox(height: 20),

            // ── DATA USERS ──
            StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, userSnapshot) {
                if (userSnapshot.hasError)
                  return const Center(child: Text("Terjadi kesalahan"));
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var userDocs = userSnapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  bool matchName = data['nama']
                      .toString()
                      .toLowerCase()
                      .contains(searchQuery.toLowerCase());

                  // Filter berdasarkan ID Divisi (div_001, dsb) atau 'Semua Divisi'
                  bool matchDivisi = (selectedDivisi == 'Semua Divisi' ||
                      data['idDivisi'] == selectedDivisi);

                  return matchName && matchDivisi;
                }).toList();

                return isMobile
                    ? _buildMobileCardList(context, userDocs, divisiDocs)
                    : _buildDesktopTable(context, userDocs, divisiDocs);
              },
            ),
          ],
        );
      },
    );
  }

  // ─────────────── DROPDOWN DENGAN VALIDASI DUPLIKAT ──────────────────────

  Widget _buildDivisiDropdown(List<QueryDocumentSnapshot> divisiDocs) {
    // 1. Gunakan Set untuk melacak ID unik agar tidak ada duplikat di items
    Set<String> uniqueIds = {'Semua Divisi'};

    // 2. Inisialisasi item dropdown
    List<DropdownMenuItem<String>> items = [
      const DropdownMenuItem(value: 'Semua Divisi', child: Text('Semua Divisi'))
    ];

    for (var doc in divisiDocs) {
      var data = doc.data() as Map<String, dynamic>;
      String? id = data['idDivisi'];
      String? nama = data['namaDivisi'];

      // 3. Hanya tambahkan jika ID valid dan belum ada di Set
      if (id != null && id.isNotEmpty && !uniqueIds.contains(id)) {
        items.add(DropdownMenuItem(
          value: id,
          child: Text(nama ?? "Tanpa Nama"),
        ));
        uniqueIds.add(id); // Tandai ID ini sudah terdaftar
      }
    }

    // 4. VALIDASI: Jika selectedDivisi tidak ada di daftar unik, reset ke 'Semua Divisi'
    // Ini krusial untuk mencegah "Assertion failed"
    String safeValue =
        uniqueIds.contains(selectedDivisi) ? selectedDivisi! : 'Semua Divisi';

    return DropdownButtonFormField<String>(
      value: safeValue,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
      ),
      items: items,
      onChanged: (val) {
        setState(() {
          selectedDivisi = val;
        });
      },
    );
  }

  // ─────────────── HEADER & SEARCH ──────────────────────

  Widget _buildHeader(bool isMobile) {
    final title = const Text("Manajemen User",
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold));
    final button = ElevatedButton.icon(
      onPressed: () => widget.onNavigate('Create User'),
      icon: const Icon(Icons.person_add, color: Colors.white, size: 18),
      label: const Text("Tambah User",
          style: TextStyle(color: Colors.white, fontSize: 14)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0066B3),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    return isMobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, const SizedBox(height: 12), button])
        : Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, button]);
  }

  Widget _buildSearchField() {
    return TextField(
      onChanged: (value) => setState(() => searchQuery = value),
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

  // ─────────────── DESKTOP & MOBILE VIEWS (TABLE & CARD) ──────────────────

  Widget _buildDesktopTable(
      BuildContext context,
      List<QueryDocumentSnapshot> userDocs,
      List<QueryDocumentSnapshot> divisiDocs) {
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
          constraints:
              BoxConstraints(minWidth: MediaQuery.of(context).size.width - 60),
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFF0066B3)),
            columns: const [
              DataColumn(
                  label: Text('Nama',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white))),
              DataColumn(
                  label: Text('No Telp/WA',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white))),
              DataColumn(
                  label: Text('Email',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white))),
              DataColumn(
                  label: Text('Role',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white))),
              DataColumn(
                  label: Text('Divisi',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white))),
              DataColumn(
                  label: Text('Detail',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white))),
              DataColumn(
                  label: Text('Aksi',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white))),
            ],
            rows: userDocs.map((doc) {
              var data = doc.data() as Map<String, dynamic>;
              String namaDivisi =
                  getNamaDivisi(data['idDivisi'] ?? '-', divisiDocs);

              return DataRow(cells: [
                DataCell(Text(data['nama'] ?? '-',
                    style: const TextStyle(fontSize: 13))),
                DataCell(Text(data['noTelpWA'] ?? '-',
                    style: const TextStyle(fontSize: 13))),
                DataCell(Text(data['email'] ?? '-',
                    style: const TextStyle(fontSize: 13))),
                DataCell(_buildRoleBadge(data['role'] ?? 'user')),
                DataCell(
                    Text(namaDivisi, style: const TextStyle(fontSize: 13))),
                DataCell(TextButton(
                  onPressed: () => widget.onNavigate('Detail User'),
                  child: const Text("Lihat Detail",
                      style: TextStyle(
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                          fontSize: 13)),
                )),
                DataCell(Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                        icon: const Icon(Icons.edit,
                            color: Colors.blue, size: 20),
                        onPressed: () {}),
                    IconButton(
                      icon:
                          const Icon(Icons.delete, color: Colors.red, size: 20),
                      onPressed: () => FirebaseFirestore.instance
                          .collection('users')
                          .doc(doc.id)
                          .delete(),
                    ),
                  ],
                )),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileCardList(
      BuildContext context,
      List<QueryDocumentSnapshot> userDocs,
      List<QueryDocumentSnapshot> divisiDocs) {
    return Column(
      children: userDocs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        String namaDivisi = getNamaDivisi(data['idDivisi'] ?? '-', divisiDocs);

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: Text(data['nama'] ?? '-',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15))),
                  _buildRoleBadge(data['role'] ?? 'user'),
                ],
              ),
              const SizedBox(height: 8),
              _buildInfoRow(Icons.phone, data['noTelpWA'] ?? '-'),
              const SizedBox(height: 4),
              _buildInfoRow(Icons.email, data['email'] ?? '-'),
              const SizedBox(height: 4),
              _buildInfoRow(Icons.business, namaDivisi),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _actionBtn(Icons.visibility, "Detail", Colors.blue,
                      () => widget.onNavigate('Detail User')),
                  _actionBtn(Icons.edit, "Edit", Colors.blue, () {}),
                  _actionBtn(
                      Icons.delete,
                      "Hapus",
                      Colors.red,
                      () => FirebaseFirestore.instance
                          .collection('users')
                          .doc(doc.id)
                          .delete()),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRoleBadge(String role) {
    bool isAdmin = role.toLowerCase() == 'admin';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAdmin
            ? Colors.red.withOpacity(0.1)
            : Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(role.toUpperCase(),
          style: TextStyle(
              color: isAdmin ? Colors.red : Colors.green,
              fontWeight: FontWeight.bold,
              fontSize: 11)),
    );
  }

  Widget _actionBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: TextButton.styleFrom(
          foregroundColor: color, visualDensity: VisualDensity.compact),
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
                overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
