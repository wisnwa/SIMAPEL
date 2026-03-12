import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageDivisiScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const ManageDivisiScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return ListView(
      padding: EdgeInsets.all(isMobile ? 16 : 30),
      children: [
        // Header + Tombol Create
        isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Manajemen Divisi", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _buildCreateButton(),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Manajemen Divisi", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  _buildCreateButton(),
                ],
              ),
        const SizedBox(height: 24),

        // Tabel Data (Terhubung ke Firestore)
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)],
          ),
          clipBehavior: Clip.hardEdge,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('divisi').orderBy('idDivisi').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(padding: EdgeInsets.all(40.0), child: CircularProgressIndicator()),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Padding(padding: EdgeInsets.all(40.0), child: Text("Belum ada data divisi.")),
                );
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - (isMobile ? 32 : 60)),
                  child: DataTable(
                    headingRowColor: MaterialStateProperty.all(const Color(0xFF0066B3)),
                    columnSpacing: isMobile ? 16 : 24,
                    horizontalMargin: isMobile ? 12 : 24,
                    columns: const [
                      DataColumn(label: Text('Nama Divisi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
                      DataColumn(label: Text('PIC Divisi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
                      DataColumn(label: Text('No HP PIC', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
                      DataColumn(label: Text('Aksi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
                    ],
                    rows: snapshot.data!.docs.map((doc) {
                      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
                      return _buildDataRow(context, doc.id, data);
                    }).toList(),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCreateButton() {
    return ElevatedButton.icon(
      onPressed: () => onNavigate('Create Divisi'),
      icon: const Icon(Icons.add, color: Colors.white, size: 18),
      label: const Text("Tambah Divisi", style: TextStyle(color: Colors.white, fontSize: 14)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0066B3),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  DataRow _buildDataRow(BuildContext context, String docId, Map<String, dynamic> data) {
    return DataRow(cells: [
      DataCell(Text(data['namaDivisi'] ?? '-', style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
      DataCell(Text(data['namaMentor'] ?? '-', style: const TextStyle(fontSize: 13))),
      DataCell(Text(data['noHpMentor'] ?? '-', style: const TextStyle(fontSize: 13))),
      DataCell(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
            tooltip: 'Edit',
            onPressed: () => _showEditDialog(context, docId, data),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
            tooltip: 'Hapus',
            onPressed: () => _deleteDivisi(context, docId),
            visualDensity: VisualDensity.compact,
          ),
        ],
      )),
    ]);
  }

  // --- LOGIKA EDIT VIA POP-UP ---
  Future<void> _showEditDialog(BuildContext context, String docId, Map<String, dynamic> data) async {
    final TextEditingController namaDivisiCtrl = TextEditingController(text: data['namaDivisi']);
    final TextEditingController namaMentorCtrl = TextEditingController(text: data['namaMentor']);
    final TextEditingController noHpMentorCtrl = TextEditingController(text: data['noHpMentor']);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Divisi"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaDivisiCtrl,
                  decoration: const InputDecoration(labelText: "Nama Divisi"),
                ),
                TextField(
                  controller: namaMentorCtrl,
                  decoration: const InputDecoration(labelText: "Nama PIC (Mentor)"),
                ),
                TextField(
                  controller: noHpMentorCtrl,
                  decoration: const InputDecoration(labelText: "No HP PIC"),
                  keyboardType: TextInputType.phone,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0066B3)),
              onPressed: () async {
                await FirebaseFirestore.instance.collection('divisi').doc(docId).update({
                  'namaDivisi': namaDivisiCtrl.text.trim(),
                  'namaMentor': namaMentorCtrl.text.trim(),
                  'noHpMentor': noHpMentorCtrl.text.trim(),
                });
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text("Simpan", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // --- LOGIKA HAPUS DATA ---
  Future<void> _deleteDivisi(BuildContext context, String docId) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus Data"),
        content: const Text("Yakin ingin menghapus divisi ini?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      await FirebaseFirestore.instance.collection('divisi').doc(docId).delete();
    }
  }
}