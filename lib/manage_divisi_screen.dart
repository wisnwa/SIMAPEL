import 'package:flutter/material.dart';

class ManageDivisiScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const ManageDivisiScreen({Key? key, required this.onNavigate})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return ListView(
      padding: EdgeInsets.all(isMobile ? 16 : 30),
      children: [
        // Header + Tombol Create (sejajar di desktop, tumpuk di mobile)
        isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Manajemen Divisi",
                      style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _buildCreateButton(),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Manajemen Divisi",
                      style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold)),
                  _buildCreateButton(),
                ],
              ),

        const SizedBox(height: 24),

        // Tabel
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                  color: Colors.grey.withOpacity(0.1), blurRadius: 10)
            ],
          ),
          clipBehavior: Clip.hardEdge,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              // Pastikan tabel minimal selebar layar
              constraints: BoxConstraints(
                minWidth: MediaQuery.of(context).size.width -
                    (isMobile ? 32 : 60),
              ),
              child: DataTable(
                headingRowColor:
                    MaterialStateProperty.all(const Color(0xFF0066B3)),
                columnSpacing: isMobile ? 16 : 24,
                horizontalMargin: isMobile ? 12 : 24,
                columns: const [
                  DataColumn(
                      label: Text('Nama Divisi',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white))),
                  DataColumn(
                      label: Text('PIC Divisi',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white))),
                  DataColumn(
                      label: Text('No HP PIC',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white))),
                  DataColumn(
                      label: Text('Aksi',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white))),
                ],
                rows: [
                  _buildDataRow(
                      'IT / Teknologi Informasi', 'Budi Santoso', '08123456789'),
                  _buildDataRow(
                      'Keuangan', 'Siti Aminah', '08987654321'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCreateButton() {
    return ElevatedButton.icon(
      onPressed: () => onNavigate('Create Divisi'),
      icon: const Icon(Icons.add, color: Colors.white, size: 18),
      label: const Text("Tambah Divisi",
          style: TextStyle(color: Colors.white, fontSize: 14)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0066B3),
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  DataRow _buildDataRow(String divisi, String pic, String phone) {
    return DataRow(cells: [
      DataCell(Text(divisi,
          style: const TextStyle(fontSize: 13),
          overflow: TextOverflow.ellipsis)),
      DataCell(Text(pic, style: const TextStyle(fontSize: 13))),
      DataCell(Text(phone, style: const TextStyle(fontSize: 13))),
      DataCell(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
            tooltip: 'Edit',
            onPressed: () {},
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
            tooltip: 'Hapus',
            onPressed: () {},
            visualDensity: VisualDensity.compact,
          ),
        ],
      )),
    ]);
  }
}