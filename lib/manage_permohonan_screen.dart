import 'package:flutter/material.dart';

class ManagePermohonanScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const ManagePermohonanScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        const Text("Manajemen Permohonan Magang", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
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
            const SizedBox(width: 20),
            Expanded(
              flex: 1,
              child: DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
                value: 'Semua',
                items: ['Semua', 'Belum Ditinjau', 'Disetujui', 'Ditolak'].map((String value) {
                  return DropdownMenuItem<String>(value: value, child: Text(value));
                }).toList(),
                onChanged: (_) {},
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // TABEL Permohonan
        Container(
          width: double.infinity,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)]),
          clipBehavior: Clip.hardEdge,
          child: SingleChildScrollView(
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(const Color(0xFF0066B3)),
              columns: const [
                DataColumn(label: Text('Tanggal', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Nama', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('No Telp/WA', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Email', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Divisi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Detail', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white,))),
              ],
              rows: [
                _buildDataRow('10 Feb 2026', 'Budi Santoso', '08111222333', 'budi@mail.com', 'IT', 'Belum Ditinjau', context),
                _buildDataRow('09 Feb 2026', 'Siti Aminah', '08999888777', 'siti@mail.com', 'Keuangan', 'Disetujui', context),
                _buildDataRow('08 Feb 2026', 'Andi Permana', '08777666555', 'andi@mail.com', 'SDM', 'Ditolak', context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  DataRow _buildDataRow(String tanggal, String nama, String phone, String email, String divisi, String status, BuildContext context) {
    // Menentukan warna badge status
    Color statusColor = Colors.grey; // Default abu-abu (Belum Ditinjau)
    if (status == 'Disetujui') statusColor = Colors.green;
    if (status == 'Ditolak') statusColor = Colors.red;

    return DataRow(cells: [
      DataCell(Text(tanggal)),
      DataCell(Text(nama)),
      DataCell(Text(phone)),
      DataCell(Text(email)),
      DataCell(Text(divisi)),
      DataCell(
        ElevatedButton(
          onPressed: () => onNavigate('Detail Permohonan'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0066B3),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
          ),
          child: const Text("Tinjau", style: TextStyle(color: Colors.white)),
        )
      ),
      DataCell(
        // Badge Status (Bukan tombol yang bisa ditekan)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: statusColor,
            borderRadius: BorderRadius.circular(20)
          ),
          child: Text(
            status, 
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)
          ),
        )
      ),
    ]);
  }
}