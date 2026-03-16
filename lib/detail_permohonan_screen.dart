import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DetailPermohonanScreen extends StatefulWidget {
  final Function(String) onNavigate;
  final String? submissionId; // Terima ID dari halaman list

  const DetailPermohonanScreen({
    Key? key,
    required this.onNavigate,
    this.submissionId,
  }) : super(key: key);

  @override
  State<DetailPermohonanScreen> createState() => _DetailPermohonanScreenState();
}

class _DetailPermohonanScreenState extends State<DetailPermohonanScreen> {
  bool _isProcessing = false;

  // --- LOGIKA UPDATE STATUS & CREATE USER ---
  Future<void> _handleApproval(
      Map<String, dynamic> data, bool isApproved) async {
    setState(() => _isProcessing = true);

    try {
      final submissionRef = FirebaseFirestore.instance
          .collection('submissions')
          .doc(widget.submissionId);

      if (isApproved) {
        // 1. Update Status di Submissions
        await submissionRef.update({'status': 'Disetujui'});

        // 2. Logika Create User (Copied from CreateUserScreen logic)
        final snapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: "User")
            .get();

        int lastNumber = 0;
        for (var doc in snapshot.docs) {
          String docId = doc.id;
          if (docId.contains('_')) {
            int currentNum = int.tryParse(docId.split('_')[1]) ?? 0;
            if (currentNum > lastNumber) lastNumber = currentNum;
          }
        }

        String customDocId =
            "user_${(lastNumber + 1).toString().padLeft(3, '0')}";

        await FirebaseFirestore.instance
            .collection('users')
            .doc(customDocId)
            .set({
          'nama': data['nama'],
          'noTelpWA': data['noTelpWA'],
          'email': data['email'],
          'password': data['noTelpWA'], // Password = No WA
          'role': "User",
          'createdAt': FieldValue.serverTimestamp(),
          'asalKampus': data['asalKampus'],
          'periodeMagang': data['periodeMagang'],
          'idDivisi': data['divisi'] ?? data['idDivisi'], // Tetap simpan ID
          'namaDosen': data['namaDosen'] ?? '-',
          'status': 'Aktif',
          'submissionId': widget.submissionId,
        });

        _showSnackBar(
            "Permohonan Disetujui & Akun $customDocId Dibuat!", Colors.green);
      } else {
        await submissionRef.update({'status': 'Ditolak'});
        _showSnackBar("Permohonan Telah Ditolak.", Colors.red);
      }

      widget.onNavigate('Permohonan Magang');
    } catch (e) {
      _showSnackBar("Gagal memproses: $e", Colors.red);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(msg),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.submissionId == null) {
      return const Center(child: Text("ID Tidak Ditemukan"));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('submissions')
          .doc(widget.submissionId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (!snapshot.data!.exists)
          return const Center(child: Text("Data telah dihapus"));

        var data = snapshot.data!.data() as Map<String, dynamic>;

        return ListView(
          padding: const EdgeInsets.all(30),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, size: 28),
                  onPressed: () => widget.onNavigate('Permohonan Magang'),
                ),
                const SizedBox(width: 10),
                const Text("Detail Pendaftar Magang",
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
                  BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: NetworkImage(data['fotoUrl'] ??
                          "https://ui-avatars.com/api/?name=${data['nama'] ?? 'User'}&size=150"),
                    ),
                  ),
                  const SizedBox(height: 30),
                  _buildReadOnlyField("Nama Lengkap", data['nama'] ?? '-'),
                  const SizedBox(height: 25),
                  _buildReadOnlyField(
                      "Asal Kampus / Sekolah", data['asalKampus'] ?? '-'),
                  const SizedBox(height: 25),
                  _buildReadOnlyField(
                      "Periode Magang", data['periodeMagang'] ?? '-'),
                  const SizedBox(height: 25),
                  _buildReadOnlyField("No Telp / WA", data['noTelpWA'] ?? '-'),
                  const SizedBox(height: 25),
                  _buildReadOnlyField("Email", data['email'] ?? '-'),
                  const SizedBox(height: 25),

                  // SINKRONISASI DIVISI SESUAI REFERENSI LU
                  _buildDivisiField(data['divisi'] ?? data['idDivisi']),

                  const SizedBox(height: 25),
                  _buildReadOnlyField(
                      "Nama Dosen / Guru", data['namaDosen'] ?? '-'),
                  const SizedBox(height: 25),
                  const Text("Dokumen / Pengantar",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {},
                    icon: const Icon(Icons.download, color: Color(0xFF0066B3)),
                    label: Text(
                      data['fileName'] ?? "Download Pengantar_Magang.pdf",
                      style: const TextStyle(color: Color(0xFF0066B3)),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          vertical: 20, horizontal: 30),
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 50),

                  // TOMBOL AKSI
                  if (data['status'] == 'pending' || data['status'] == null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: _isProcessing
                              ? null
                              : () => _handleApproval(data, false),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 40, vertical: 20),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8))),
                          child: const Text("Tolak",
                              style:
                                  TextStyle(color: Colors.white, fontSize: 16)),
                        ),
                        const SizedBox(width: 20),
                        ElevatedButton(
                          onPressed: _isProcessing
                              ? null
                              : () => _handleApproval(data, true),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0066B3),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 40, vertical: 20),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8))),
                          child: _isProcessing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Text("Setuju",
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 16)),
                        ),
                      ],
                    )
                  else
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: data['status'] == 'Disetujui'
                              ? Colors.green.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "STATUS: ${data['status'].toString().toUpperCase()}",
                          style: TextStyle(
                            color: data['status'] == 'Disetujui'
                                ? Colors.green
                                : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            )
          ],
        );
      },
    );
  }

  // WIDGET READ ONLY (UI TETAP SAMA)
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

  // HELPER DIVISI SESUAI REFERENSI DETAILUSER (Query ke koleksi 'divisi')
  Widget _buildDivisiField(String? idDivisi) {
    if (idDivisi == null || idDivisi == "-") {
      return _buildReadOnlyField("Divisi", "-");
    }

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('divisi') // Mengikuti referensi koleksi lu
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
