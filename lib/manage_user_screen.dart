import 'package:flutter/material.dart';

class ManageUserScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const ManageUserScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        const Text("Manajemen User", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        
        // BAGIAN FILTER
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                decoration: InputDecoration(
                  hintText: "Search Name...",
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 1,
              child: DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
                hint: const Text("Filter by Divisi"),
                items: ['Semua Divisi', 'IT', 'Keuangan', 'SDM'].map((String value) {
                  return DropdownMenuItem<String>(value: value, child: Text(value));
                }).toList(),
                onChanged: (_) {},
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // TABEL USER
        Container(
          width: double.infinity,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)]),
          clipBehavior: Clip.hardEdge,
          child: SingleChildScrollView(
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(const Color(0xFF0066B3)),
              columns: const [
                DataColumn(label: Text('Nama', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('No Telp/WA', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Email', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Role', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Divisi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Detail', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Aksi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
              ],
              rows: [
                _buildDataRow('Aan Setiawan', '0812345678', 'aan@mail.com', 'user', 'IT', context),
                _buildDataRow('Vox Purba', '0898765432', 'vox@mail.com', 'admin', 'Admin', context),
              ],
            ),
          ),
        ),
        const SizedBox(height: 30),
        
        // TOMBOL CREATE USER
        Align(
          alignment: Alignment.centerLeft,
          child: ElevatedButton(
            onPressed: () => onNavigate('Create User'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0066B3),
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
            ),
            child: const Text("Create User", style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ),
      ],
    );
  }

  DataRow _buildDataRow(String nama, String phone, String email, String role, String divisi, BuildContext context) {
    return DataRow(cells: [
      DataCell(Text(nama)),
      DataCell(Text(phone)),
      DataCell(Text(email)),
      DataCell(Text(role.toUpperCase(), style: TextStyle(color: role == 'admin' ? Colors.red : Colors.green, fontWeight: FontWeight.bold))),
      DataCell(Text(divisi)),
      DataCell(
        TextButton(
          onPressed: () => onNavigate('Detail User'), // Mengarah ke Detail User
          child: const Text("Lihat Detail", style: TextStyle(color: Colors.blue, decoration: TextDecoration.underline)),
        )
      ),
      DataCell(Row(
        children: [
          IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () {}),
          IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () {}),
        ],
      )),
    ]);
  }
}