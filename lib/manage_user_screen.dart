import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageUserScreen extends StatefulWidget {
  final Function(String, {String? id}) onNavigate;
  final String currentRole; // Menampung role yang login (Admin / SuperAdmin)

  const ManageUserScreen({
    Key? key,
    required this.onNavigate,
    required this.currentRole,
  }) : super(key: key);

  @override
  State<ManageUserScreen> createState() => _ManageUserScreenState();
}

class _ManageUserScreenState extends State<ManageUserScreen> {
  String searchQuery = "";
  String? selectedDivisi = 'Semua Divisi';

  // Helper untuk mendapatkan Nama Divisi berdasarkan ID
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

  // ── MODAL DIALOG EDIT USER ──
  Future<void> _showEditDialog(QueryDocumentSnapshot targetDoc, List<QueryDocumentSnapshot> divisiDocs) async {
    var data = targetDoc.data() as Map<String, dynamic>;
    String targetRole = data['role'] ?? 'User';

    // Inisialisasi controller berdasarkan data yang sudah ada
    TextEditingController namaCtrl = TextEditingController(text: data['nama']);
    TextEditingController telpCtrl = TextEditingController(text: data['noTelpWA']);

    // Khusus Admin / SuperAdmin
    TextEditingController emailCtrl = TextEditingController(text: data['email']);

    // Khusus User Biasa
    TextEditingController kampusCtrl = TextEditingController(text: data['asalKampus']);
    TextEditingController periodeCtrl = TextEditingController(text: data['periodeMagang']);
    TextEditingController dosenCtrl = TextEditingController(text: data['namaDosen']);
    TextEditingController docUrlCtrl = TextEditingController(text: data['docUrl']);
    
    // Validasi idDivisi agar tidak error di Dropdown
    String? editDivisiId = data['idDivisi'];
    if (editDivisiId != null && editDivisiId.isNotEmpty) {
      bool exists = divisiDocs.any((d) => (d.data() as Map)['idDivisi'] == editDivisiId);
      if (!exists) editDivisiId = null;
    } else {
      editDivisiId = null;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: Text('Edit Data $targetRole'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
                    TextField(controller: telpCtrl, decoration: const InputDecoration(labelText: 'No Telp/WA')),
                    
                    // JIKA YANG DIEDIT ADALAH ADMIN / SUPERADMIN
                    if (targetRole == 'Admin' || targetRole == 'SuperAdmin') ...[
                      TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
                    ] 
                    // JIKA YANG DIEDIT ADALAH USER MAGANG
                    else ...[
                      TextField(controller: kampusCtrl, decoration: const InputDecoration(labelText: 'Asal Kampus')),
                      TextField(controller: periodeCtrl, decoration: const InputDecoration(labelText: 'Periode Magang (Misal: 1/3/2026 - 30/4/2026)')),
                      TextField(controller: dosenCtrl, decoration: const InputDecoration(labelText: 'Nama Dosen')),
                      TextField(controller: docUrlCtrl, decoration: const InputDecoration(labelText: 'Link Dokumen')),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: editDivisiId,
                        decoration: const InputDecoration(labelText: 'Divisi'),
                        items: divisiDocs.map((d) {
                          var dData = d.data() as Map<String, dynamic>;
                          return DropdownMenuItem<String>(
                            value: dData['idDivisi'],
                            child: Text(dData['namaDivisi'] ?? 'Tanpa Nama'),
                          );
                        }).toList(),
                        onChanged: (val) => setStateModal(() => editDivisiId = val),
                      ),
                    ]
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0066B3)),
                  onPressed: () async {
                    // Kumpulkan data yang mau diupdate
                    Map<String, dynamic> updates = {
                      'nama': namaCtrl.text,
                      'noTelpWA': telpCtrl.text,
                    };

                    if (targetRole == 'Admin' || targetRole == 'SuperAdmin') {
                      updates['email'] = emailCtrl.text;
                    } else {
                      updates['asalKampus'] = kampusCtrl.text;
                      updates['periodeMagang'] = periodeCtrl.text;
                      updates['namaDosen'] = dosenCtrl.text;
                      updates['docUrl'] = docUrlCtrl.text;
                      updates['idDivisi'] = editDivisiId;
                    }

                    // Eksekusi update ke Firestore
                    await FirebaseFirestore.instance.collection('users').doc(targetDoc.id).update(updates);
                    
                    if (mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data berhasil diperbarui')));
                    }
                  },
                  child: const Text('Simpan Perubahan', style: TextStyle(color: Colors.white)),
                )
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('divisi').snapshots(),
      builder: (context, divisiSnapshot) {
        final divisiDocs = divisiSnapshot.data?.docs ?? [];

        return ListView(
          padding: EdgeInsets.all(isMobile ? 16 : 30),
          children: [
            _buildHeader(isMobile),
            const SizedBox(height: 20),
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
                      Expanded(flex: 1, child: _buildDivisiDropdown(divisiDocs)),
                    ],
                  ),
            const SizedBox(height: 20),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, userSnapshot) {
                if (userSnapshot.hasError) return const Center(child: Text("Terjadi kesalahan"));
                if (userSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                var userDocs = userSnapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  bool matchName = data['nama'].toString().toLowerCase().contains(searchQuery.toLowerCase());
                  bool matchDivisi = (selectedDivisi == 'Semua Divisi' || data['idDivisi'] == selectedDivisi);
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

  // ─────────────── DROPDOWN ──────────────────────
  Widget _buildDivisiDropdown(List<QueryDocumentSnapshot> divisiDocs) {
    Set<String> uniqueIds = {'Semua Divisi'};
    List<DropdownMenuItem<String>> items = [
      const DropdownMenuItem(value: 'Semua Divisi', child: Text('Semua Divisi'))
    ];

    for (var doc in divisiDocs) {
      var data = doc.data() as Map<String, dynamic>;
      String? id = data['idDivisi'];
      String? nama = data['namaDivisi'];

      if (id != null && id.isNotEmpty && !uniqueIds.contains(id)) {
        items.add(DropdownMenuItem(value: id, child: Text(nama ?? "Tanpa Nama")));
        uniqueIds.add(id);
      }
    }

    String safeValue = uniqueIds.contains(selectedDivisi) ? selectedDivisi! : 'Semua Divisi';

    return DropdownButtonFormField<String>(
      value: safeValue,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
      ),
      items: items,
      onChanged: (val) => setState(() => selectedDivisi = val),
    );
  }

  // ─────────────── HEADER & SEARCH ──────────────────────
  Widget _buildHeader(bool isMobile) {
    final title = const Text("Manajemen User", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold));
    
    // Render tombol Tambah User HANYA jika rolenya SuperAdmin
    final button = widget.currentRole == 'SuperAdmin' 
      ? ElevatedButton.icon(
          onPressed: () => widget.onNavigate('Create User'),
          icon: const Icon(Icons.person_add, color: Colors.white, size: 18),
          label: const Text("Tambah User", style: TextStyle(color: Colors.white, fontSize: 14)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0066B3),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        )
      : const SizedBox.shrink(); // Kosongkan jika cuma Admin biasa

    return isMobile
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, const SizedBox(height: 12), button])
        : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [title, button]);
  }

  Widget _buildSearchField() {
    return TextField(
      onChanged: (value) => setState(() => searchQuery = value),
      decoration: InputDecoration(
        hintText: "Cari Nama...",
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
      ),
    );
  }

  // ─────────────── DESKTOP TABLE ──────────────────
  Widget _buildDesktopTable(BuildContext context, List<QueryDocumentSnapshot> userDocs, List<QueryDocumentSnapshot> divisiDocs) {
    bool isSuperAdmin = widget.currentRole == 'SuperAdmin';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)],
      ),
      clipBehavior: Clip.hardEdge,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 60),
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFF0066B3)),
            columns: [
              const DataColumn(label: Text('Nama', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
              const DataColumn(label: Text('No Telp/WA', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
              const DataColumn(label: Text('Email', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
              const DataColumn(label: Text('Role', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
              const DataColumn(label: Text('Divisi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
              const DataColumn(label: Text('Detail', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
              // Kolom aksi hanya muncul jika SuperAdmin
              if (isSuperAdmin) const DataColumn(label: Text('Aksi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
            ],
            rows: userDocs.map((doc) {
              var data = doc.data() as Map<String, dynamic>;
              String namaDivisi = getNamaDivisi(data['idDivisi'] ?? '-', divisiDocs);

              return DataRow(cells: [
                DataCell(Text(data['nama'] ?? '-', style: const TextStyle(fontSize: 13))),
                DataCell(Text(data['noTelpWA'] ?? '-', style: const TextStyle(fontSize: 13))),
                DataCell(Text(data['email'] ?? '-', style: const TextStyle(fontSize: 13))),
                DataCell(_buildRoleBadge(data['role'] ?? 'user')),
                DataCell(Text(namaDivisi, style: const TextStyle(fontSize: 13))),
                DataCell(TextButton(
                  onPressed: () => widget.onNavigate('Detail User', id: doc.id),
                  child: const Text("Lihat Detail", style: TextStyle(color: Colors.blue, decoration: TextDecoration.underline, fontSize: 13)),
                )),
                // Icon aksi Edit/Delete hanya muncul jika SuperAdmin
                if (isSuperAdmin)
                  DataCell(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                        onPressed: () => _showEditDialog(doc, divisiDocs), // Panggil modal Edit
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                        onPressed: () => _showDeleteConfirmation(doc.id),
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

  // ─────────────── MOBILE CARD LIST ──────────────────
  Widget _buildMobileCardList(BuildContext context, List<QueryDocumentSnapshot> userDocs, List<QueryDocumentSnapshot> divisiDocs) {
    bool isSuperAdmin = widget.currentRole == 'SuperAdmin';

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
            boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(data['nama'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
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
                  _actionBtn(Icons.visibility, "Detail", Colors.blue, () => widget.onNavigate('Detail User', id: doc.id)),
                  
                  // Tombol Edit/Delete hanya untuk SuperAdmin
                  if (isSuperAdmin) ...[
                    _actionBtn(Icons.edit, "Edit", Colors.blue, () => _showEditDialog(doc, divisiDocs)),
                    _actionBtn(Icons.delete, "Hapus", Colors.red, () => _showDeleteConfirmation(doc.id)),
                  ]
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // Helper konfirmasi Hapus (opsional tapi disarankan)
  void _showDeleteConfirmation(String docId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Akun'),
        content: const Text('Apakah Anda yakin ingin menghapus akun ini secara permanen?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              FirebaseFirestore.instance.collection('users').doc(docId).delete();
              Navigator.pop(ctx);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          )
        ],
      )
    );
  }

  Widget _buildRoleBadge(String role) {
    bool isAdmin = role.toLowerCase() == 'admin' || role.toLowerCase() == 'superadmin';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAdmin ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(role.toUpperCase(),
          style: TextStyle(
              color: isAdmin ? Colors.red : Colors.green,
              fontWeight: FontWeight.bold,
              fontSize: 11)),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: TextButton.styleFrom(foregroundColor: color, visualDensity: VisualDensity.compact),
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