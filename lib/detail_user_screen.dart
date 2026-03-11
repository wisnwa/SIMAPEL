import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class DetailUserScreen extends StatelessWidget {
  final Function(String) onNavigate;
  final String userId; // Menggunakan ID untuk sinkronisasi database

  const DetailUserScreen(
      {Key? key, required this.onNavigate, required this.userId})
      : super(key: key);

  // Helper untuk memformat Timestamp Firestore ke String
  String _formatDate(dynamic date) {
    if (date == null) return "-";
    if (date is Timestamp) {
      DateTime dt = date.toDate();
      return DateFormat('dd MMM yyyy').format(dt);
    }
    return date.toString();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      // Mengambil data secara real-time dari Firestore
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Center(child: Text("Terjadi kesalahan"));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text("Data user tidak ditemukan"));
        }

        // Data terbaru dari database
        var userData = snapshot.data!.data() as Map<String, dynamic>;

        return ListView(
          padding: const EdgeInsets.all(30),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, size: 28),
                  onPressed: () => onNavigate('Manajemen User'),
                ),
                const SizedBox(width: 10),
                const Text("Detail User",
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.grey.withOpacity(0.1), blurRadius: 10)
                  ]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profil Foto
                  Center(
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: NetworkImage(userData['photoUrl'] !=
                                  null &&
                              userData['photoUrl'] != ""
                          ? userData['photoUrl']
                          : "https://ui-avatars.com/api/?name=${userData['nama']}&size=150&background=0066B3&color=fff"),
                    ),
                  ),
                  const SizedBox(height: 30),

                  _buildReadOnlyField("Nama Lengkap", userData['nama'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "Asal Kampus / Sekolah", userData['asalKampus'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "Periode Magang", userData['periodeMagang'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "No Telp / WA", userData['noTelpWA'] ?? "-"),
                  const SizedBox(height: 25),

                  _buildReadOnlyField("Email", userData['email'] ?? "-"),
                  const SizedBox(height: 25),

                  // Memanggil helper khusus untuk menampilkan Nama Divisi secara sinkron
                  _buildDivisiField(userData['idDivisi']),
                  const SizedBox(height: 25),

                  _buildReadOnlyField(
                      "Nama Dosen / Guru", userData['namaDosen'] ?? "-"),
                  const SizedBox(height: 25),

                  const Text("Dokumen / Pengantar",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),

                  // Logika Tombol Dokumen
                  userData['docUrl'] != null && userData['docUrl'] != ""
                      ? OutlinedButton.icon(
                          onPressed: () {
                            debugPrint(
                                "Membuka dokumen: ${userData['docUrl']}");
                          },
                          icon: const Icon(Icons.insert_drive_file,
                              color: Color(0xFF0066B3)),
                          label: const Text("Lihat Dokumen Terlampir",
                              style: TextStyle(color: Color(0xFF0066B3))),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                vertical: 20, horizontal: 30),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        )
                      : const Text("Tidak ada dokumen yang diunggah",
                          style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          ],
        );
      },
    );
  }

  // Widget khusus untuk detail (Read Only) - UI TETAP SAMA
  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w500, color: Colors.grey)),
        const SizedBox(height: 10),
        TextField(
          readOnly: true,
          controller: TextEditingController(text: value),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          ),
        ),
      ],
    );
  }

  // Helper untuk sinkronisasi Nama Divisi berdasarkan ID
  Widget _buildDivisiField(String? idDivisi) {
    if (idDivisi == null || idDivisi == "-") {
      return _buildReadOnlyField("Divisi", "-");
    }

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('divisi')
          .where('idDivisi', isEqualTo: idDivisi)
          .limit(1)
          .get(),
      builder: (context, snapshot) {
        String nama = (snapshot.hasData && snapshot.data!.docs.isNotEmpty)
            ? (snapshot.data!.docs.first.data()
                    as Map<String, dynamic>)['namaDivisi'] ??
                idDivisi
            : (snapshot.connectionState == ConnectionState.waiting
                ? "Memuat..."
                : idDivisi);

        return _buildReadOnlyField("Divisi", nama);
      },
    );
  }
}
