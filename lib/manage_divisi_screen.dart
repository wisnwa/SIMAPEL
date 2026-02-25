import 'package:flutter/material.dart';

class ManageDivisiScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const ManageDivisiScreen({Key? key, required this.onNavigate})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        const Text("Manajemen Divisi",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 30),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
              ]),
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(Colors.grey[100]),
            columns: const [
              DataColumn(
                  label: Text('Nama Divisi',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Jumlah Pemagang',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('PIC Divisi',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('No HP PIC',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Aksi',
                      style: TextStyle(fontWeight: FontWeight.bold))),
            ],
            rows: [
              _buildDataRow('IT / Teknologi Informasi', '15', 'Budi Santoso',
                  '08123456789'),
              _buildDataRow('Keuangan', '8', 'Siti Aminah', '08987654321'),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Align(
          alignment: Alignment.centerLeft,
          child: ElevatedButton(
            onPressed: () => onNavigate('Create Divisi'),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066B3),
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            child: const Text("Create",
                style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ),
      ],
    );
  }

  DataRow _buildDataRow(
      String divisi, String jumlah, String pic, String phone) {
    return DataRow(cells: [
      DataCell(Text(divisi)),
      DataCell(Text(jumlah)),
      DataCell(Text(pic)),
      DataCell(Text(phone)),
      DataCell(Row(
        children: [
          IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () {}),
          IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () {}),
        ],
      )),
    ]);
  }
}
