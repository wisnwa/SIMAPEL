import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:simapel/services/wa_service.dart';

class DetailPermohonanScreen extends StatefulWidget {
  final Function(String) onNavigate;
  final String? submissionId;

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

  Future<String> _getNamaDivisi(String? idDivisi) async {
    if (idDivisi == null || idDivisi.isEmpty) return '-';
    try {
      final snap = await FirebaseFirestore.instance
          .collection('divisi')
          .where('idDivisi', isEqualTo: idDivisi)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return idDivisi;
      final data = snap.docs.first.data();
      return (data['namaDivisi'] ?? idDivisi).toString();
    } catch (_) {
      return idDivisi;
    }
  }

  List<String> _parsePeriodeMagang(String? periodeMagang) {
    final raw = (periodeMagang ?? '').trim();
    if (raw.isEmpty) return const ['-', '-'];
    final parts = raw.split(' - ');
    if (parts.length >= 2) {
      return [parts[0].trim(), parts[1].trim()];
    }
    return [raw, '-'];
  }

  Future<void> _kirimNotifikasiStatus({
    required Map<String, dynamic> data,
    required bool isApproved,
  }) async {
    final nomor = (data['noTelpWA'] ?? '').toString().trim();
    final nama = (data['nama'] ?? '').toString().trim();
    final institusi = (data['asalKampus'] ?? '').toString().trim();
    if (nomor.isEmpty || nama.isEmpty) return;

    final idDivisi = (data['idDivisi'] ?? data['divisi'])?.toString();
    final namaDivisi = await _getNamaDivisi(idDivisi);

    late final String pesan;
    late final String jenisPesan;
    if (isApproved) {
      final periode = _parsePeriodeMagang(data['periodeMagang']?.toString());
      pesan = WaService.pesanDiterima(
        nama: nama,
        divisi: namaDivisi,
        tanggalMulai: periode[0],
        tanggalSelesai: periode[1],
        noTelp: nomor,
        institusi: institusi.isEmpty ? null : institusi,
      );
      jenisPesan = 'diterima';
    } else {
      pesan = WaService.pesanDitolak(
        nama: nama,
        divisi: namaDivisi,
        noTelp: nomor,
        institusi: institusi.isEmpty ? null : institusi,
      );
      jenisPesan = 'ditolak';
    }

    final hasil = await WaService.kirimPesan(
      nomorTujuan: nomor,
      pesan: pesan,
      jenisPesan: jenisPesan,
      penerimaNama: nama,
    );

    if (!mounted) return;
    final success = hasil['success'] == true;
    if (!success) {
      _showSnackBar(
        'Notifikasi WhatsApp gagal dikirim: ${hasil['message'] ?? '-'}',
        Colors.orange,
      );
    }
  }

  // --- FUNGSI BUKA LINK GOOGLE DRIVE ---
  Future<void> _openDriveLink(String? url) async {
    if (url == null || url.isEmpty) {
      _showSnackBar("Link Google Drive tidak ditemukan", Colors.orange);
      return;
    }
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showSnackBar("Tidak dapat membuka link", Colors.red);
      }
    } catch (e) {
      _showSnackBar("Error: $e", Colors.red);
    }
  }

  // --- LOGIKA APPROVAL (SETUJU / TOLAK) ---
  Future<void> _handleApproval(
      Map<String, dynamic> data, bool isApproved) async {
    setState(() => _isProcessing = true);

    try {
      final submissionRef = FirebaseFirestore.instance
          .collection('submissions')
          .doc(widget.submissionId);

      if (isApproved) {
        // 1. Update Status Submission
        await submissionRef.update({'status': 'Disetujui'});

        // 2. Generate ID User Custom (user_001, dst)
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

        // 3. Simpan ke koleksi 'users' dengan membawa SEMUA data dokumen & foto
        await FirebaseFirestore.instance
            .collection('users')
            .doc(customDocId)
            .set({
          'nama': data['nama'],
          'noTelpWA': data['noTelpWA'],
          'email': data['email'],
          'password': data['noTelpWA'], // Password default adalah nomor WA
          'role': "User",
          'createdAt': FieldValue.serverTimestamp(),
          'asalKampus': data['asalKampus'],
          'periodeMagang': data['periodeMagang'],
          'idDivisi': data['idDivisi'] ?? data['divisi'],
          'namaDosen': data['namaDosen'] ?? '-',
          'status': 'Aktif',
          'submissionId': widget.submissionId,
          // Integrasi Foto & Link Drive
          'photoBase64': data['photoBase64'],
          'docUrl': data['docUrl'],
        });

        _showSnackBar(
            "Berhasil! Akun $customDocId telah dibuat.", Colors.green);

        // 4. Notifikasi WA (DITERIMA)
        await _kirimNotifikasiStatus(data: data, isApproved: true);
      } else {
        // Logika Tolak
        await submissionRef.update({'status': 'Ditolak'});
        _showSnackBar("Permohonan telah ditolak.", Colors.red);

        // Notifikasi WA (DITOLAK)
        await _kirimNotifikasiStatus(data: data, isApproved: false);
      }

      // Kembali ke daftar permohonan
      widget.onNavigate('Permohonan Magang');
    } catch (e) {
      _showSnackBar("Terjadi kesalahan: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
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
    if (widget.submissionId == null)
      return const Center(child: Text("ID Tidak Ditemukan"));

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('submissions')
          .doc(widget.submissionId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (!snapshot.data!.exists)
          return const Center(child: Text("Data tidak ditemukan"));

        var data = snapshot.data!.data() as Map<String, dynamic>;

        return ListView(
          padding: const EdgeInsets.all(30),
          children: [
            _buildHeader(),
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
                  // Menampilkan Foto dari Base64
                  Center(
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: (data['photoBase64'] != null)
                          ? MemoryImage(base64Decode(data['photoBase64']))
                          : null,
                      child: (data['photoBase64'] == null)
                          ? const Icon(Icons.person,
                              size: 60, color: Colors.grey)
                          : null,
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
                  _buildDivisiField(data['idDivisi'] ?? data['divisi']),
                  const SizedBox(height: 25),
                  _buildReadOnlyField(
                      "Nama Dosen / Guru", data['namaDosen'] ?? '-'),
                  const SizedBox(height: 25),

                  // Bagian Link Google Drive
                  const Text("Dokumen / Pengantar",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _openDriveLink(data['docUrl']),
                    icon: const Icon(Icons.link, color: Color(0xFF0066B3)),
                    label: const Text("Lihat Surat Pengantar (Google Drive)",
                        style: TextStyle(color: Color(0xFF0066B3))),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          vertical: 20, horizontal: 30),
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),

                  const SizedBox(height: 50),
                  _buildActionButtons(data),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // --- UI HELPERS ---

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back, size: 28),
          onPressed: () => widget.onNavigate('Permohonan Magang'),
        ),
        const SizedBox(width: 10),
        const Text("Detail Pendaftar Magang",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      ],
    );
  }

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

  Widget _buildDivisiField(String? idDivisi) {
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
                idDivisi ??
                '-'
            : (idDivisi ?? '-');
        return _buildReadOnlyField("Divisi", nama);
      },
    );
  }

  Widget _buildActionButtons(Map<String, dynamic> data) {
    if (data['status'] == 'pending' || data['status'] == null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          ElevatedButton(
            onPressed:
                _isProcessing ? null : () => _handleApproval(data, false),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 20)),
            child: const Text("Tolak", style: TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 20),
          ElevatedButton(
            onPressed: _isProcessing ? null : () => _handleApproval(data, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066B3),
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 20)),
            child: _isProcessing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text("Setuju", style: TextStyle(color: Colors.white)),
          ),
        ],
      );
    } else {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: data['status'] == 'Disetujui'
                ? Colors.green.withOpacity(0.1)
                : Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text("STATUS: ${data['status'].toString().toUpperCase()}",
              style: TextStyle(
                  color:
                      data['status'] == 'Disetujui' ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold)),
        ),
      );
    }
  }
}
