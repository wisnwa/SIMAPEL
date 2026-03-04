import 'package:flutter/material.dart';

class PresensiScreen extends StatefulWidget {
  const PresensiScreen({Key? key}) : super(key: key);

  @override
  State<PresensiScreen> createState() => _PresensiScreenState();
}

class _PresensiScreenState extends State<PresensiScreen> {
  String selectedDivisi = 'Semua Divisi';
  final TextEditingController _searchController = TextEditingController();

  Future<void> _selectDate(BuildContext context) async {
    await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        const Text(
          "Monitoring Presensi & Logbook",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 30),

        // --- BAGIAN FILTER ---
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: "Cari Nama Peserta...",
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 1,
              child: DropdownButtonFormField<String>(
                value: selectedDivisi,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: ['Semua Divisi', 'IT', 'HRD', 'Keuangan']
                    .map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (val) => setState(() => selectedDivisi = val!),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 1,
              child: TextField(
                readOnly: true,
                onTap: () => _selectDate(context),
                decoration: InputDecoration(
                  hintText: "Pilih Tanggal",
                  suffixIcon: const Icon(Icons.calendar_month,
                      color: Color(0xFF0066B3)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),

        // --- TABEL PRESENSI ---
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
              )
            ],
          ),
          child: Column(
            children: [
              // Header Tabel
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF0066B3),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                ),
                child: const Row(
                  children: [
                    Expanded(
                        flex: 2,
                        child: Text("Nama / Tgl",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 2,
                        child: Text("Jam (M/P)",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 1,
                        child: Text("Status",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 2,
                        child: Text("Lokasi",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 3,
                        child: Text("Ringkasan Aktivitas",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 1,
                        child: Text("Lampiran",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 1,
                        child: Text("Aksi",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                  ],
                ),
              ),

              // Body Tabel dengan Data Dummy Baru
              ListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildCustomRow(
                      "Narendra Vox",
                      "10 Feb 2026",
                      "08:00 - 17:00",
                      "Hadir",
                      "Migrasi database Firestore dan integrasi UI.",
                      "Kantor Pusat",
                      null),
                  const Divider(height: 1),
                  _buildCustomRow("Siti Aminah", "10 Feb 2026", "-", "Izin",
                      "-.", "-", "surat_izin_siti.pdf"),
                  const Divider(height: 1),
                  _buildCustomRow("Andi Permana", "10 Feb 2026", "-", "Sakit",
                      "-", "-", "surat_sakit_andi.pdf"),
                  const Divider(height: 1),
                  _buildCustomRow("Budi Santoso", "10 Feb 2026", "-", "Alfa",
                      "-", "-", null),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),

        // --- TOMBOL EKSPOR ---
        Align(
          alignment: Alignment.centerLeft,
          child: ElevatedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.download, color: Colors.white, size: 18),
            label: const Text("Ekspor ke Excel",
                style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[700],
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
      ],
    );
  }

  // Widget Row Custom dengan Logika Warna Baru
  Widget _buildCustomRow(String nama, String tgl, String jam, String status,
      String aktivitas, String lokasi, String? lampiran) {
    // Logika Warna Berdasarkan Status
    Color statusColor;
    switch (status) {
      case 'Hadir':
        statusColor = const Color(0xFF0F9D58); // Hijau
        break;
      case 'Izin':
        statusColor = const Color(0xFF2196F3); // Biru
        break;
      case 'Sakit':
        statusColor = const Color(0xFFF44336); // Merah
        break;
      case 'Alfa':
        statusColor = const Color(0xFFFFC107); // Kuning
        break;
      default:
        statusColor = Colors.grey;
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          // Nama & Tgl
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(tgl,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          // Jam
          Expanded(flex: 2, child: Text(jam)),
          // Status
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: statusColor.withOpacity(0.5), width: 1),
              ),
              child: Text(
                status,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
          // Lokasi
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(lokasi, style: const TextStyle(fontSize: 13)),
            ),
          ),
          // Aktivitas
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                aktivitas,
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
          // Lampiran
          Expanded(
            flex: 1,
            child: lampiran != null
                ? InkWell(
                    onTap: () => debugPrint("Membuka file: $lampiran"),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.picture_as_pdf, color: Colors.red, size: 18),
                        SizedBox(width: 4),
                        Text("Lihat",
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                                decoration: TextDecoration.underline)),
                      ],
                    ),
                  )
                : const Text("-",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey)),
          ),
          // Aksi
          Expanded(
            flex: 1,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
