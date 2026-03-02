import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PresensiScreen extends StatefulWidget {
  const PresensiScreen({Key? key}) : super(key: key);

  @override
  State<PresensiScreen> createState() => _PresensiScreenState();
}

class _PresensiScreenState extends State<PresensiScreen> {
  String selectedDivisi = 'IT';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("MONITORING PRESENSI",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            _buildFilterDivisi(),
          ],
        ),
        const SizedBox(height: 25),

        // Tabel Presensi
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
            ],
          ),
          child: Column(
            children: [
              // Header Tabel
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0066B3),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(15)),
                ),
                child: const Row(
                  children: [
                    Expanded(
                        child: Text("Nama",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        child: Text("Jam Masuk",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        child: Text("Jam Pulang",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        child: Text("Status",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        child: Text("Lampiran",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    Expanded(
                        child: Text("Lokasi",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                  ],
                ),
              ),
              // Body Tabel (Data Dummy - Siap dihubungkan ke StreamBuilder)
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 5,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Expanded(child: Text("Narendra Vox")),
                        const Expanded(child: Text("08:00")),
                        const Expanded(child: Text("17:00")),
                        Expanded(child: _buildStatusBadge("HADIR")),
                        const Expanded(
                            child: Icon(Icons.attachment,
                                size: 20, color: Colors.blue)),
                        const Expanded(
                            child: Text("Kantor Pusat",
                                style: TextStyle(fontSize: 12))),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterDivisi() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedDivisi,
          items: ['IT', 'HRD', 'Legal', 'Finance'].map((String value) {
            return DropdownMenuItem<String>(
                value: value, child: Text("Divisi: $value"));
          }).toList(),
          onChanged: (val) => setState(() => selectedDivisi = val!),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0F9D58).withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(status,
          style: const TextStyle(
              color: Color(0xFF0F9D58),
              fontWeight: FontWeight.bold,
              fontSize: 12),
          textAlign: TextAlign.center),
    );
  }
}
