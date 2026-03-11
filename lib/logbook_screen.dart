import 'package:flutter/material.dart';

class LogbookScreen extends StatefulWidget {
  const LogbookScreen({Key? key}) : super(key: key);

  @override
  State<LogbookScreen> createState() => _LogbookScreenState();
}

class _LogbookScreenState extends State<LogbookScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        const Text("LOGBOOK PESERTA",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 25),

        // Filter Bar
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
            ],
          ),
          child: Row(
            children: [
              Expanded(
                  child: _buildFilterField("Nama Pemagang", "Cari nama...")),
              const SizedBox(width: 15),
              Expanded(child: _buildFilterField("Divisi", "Semua Divisi")),
              const SizedBox(width: 15),
              Expanded(child: _buildFilterField("Tanggal", "Pilih Tanggal")),
              const SizedBox(width: 20),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.search, color: Colors.white),
                label:
                    const Text("Cari", style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0066B3),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 30),

        // Tabel Logbook
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              _buildTableHeader(),
              _buildTableRow("10 Feb 2026",
                  "Migrasi database Firestore dan integrasi UI", "Hadir"),
              _buildTableRow(
                  "09 Feb 2026", "Slicing UI Dashboard Admin", "Hadir"),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text("Ekspor ke Excel"),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.green[700],
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterField(String label, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ],
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.all(15),
      color: Colors.grey[100],
      child: const Row(
        children: [
          Expanded(
              flex: 2,
              child: Text("Tanggal",
                  style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(
              flex: 4,
              child: Text("Ringkasan Aktivitas",
                  style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(
              flex: 2,
              child: Text("Status Absen",
                  style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(
              flex: 1,
              child:
                  Text("Aksi", style: TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildTableRow(String tgl, String activity, String status) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.black12))),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(tgl)),
          Expanded(flex: 4, child: Text(activity)),
          Expanded(flex: 2, child: Text(status)),
          const Expanded(
              flex: 1,
              child: Icon(Icons.visibility, color: Colors.blue, size: 20)),
        ],
      ),
    );
  }
}
