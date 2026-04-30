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

  Future<void> _handleApproval(
      Map<String, dynamic> data, bool isApproved) async {
    setState(() => _isProcessing = true);

    try {
      final submissionRef = FirebaseFirestore.instance
          .collection('submissions')
          .doc(widget.submissionId);

      if (isApproved) {
        await submissionRef.update({'status': 'Disetujui'});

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

        final userData = {
          'nama': data['nama'] ?? '',
          'noTelpWA': data['noTelpWA'] ?? '',
          'email': data['email'] ?? '',
          'password': data['noTelpWA'] ?? '',
          'role': "User",
          'createdAt': FieldValue.serverTimestamp(),
          'asalKampus': data['asalKampus'] ?? '',
          'periodeMagang': data['periodeMagang'] ?? '',
          'idDivisi': data['idDivisi'] ?? data['divisi'] ?? '',
          'namaDosen': data['namaDosen'] ?? '-',
          'status': 'Aktif',
          'submissionId': widget.submissionId,
          'photoBase64':
              data.containsKey('photoBase64') ? data['photoBase64'] : null,
          'docUrl': data.containsKey('docUrl') ? data['docUrl'] : null,
        };

        await FirebaseFirestore.instance
            .collection('users')
            .doc(customDocId)
            .set(userData);

        _showSnackBar(
            "Berhasil! Akun $customDocId telah dibuat.", Colors.green);

        await _kirimNotifikasiStatus(data: data, isApproved: true);
      } else {
        await submissionRef.update({'status': 'Ditolak'});
        _showSnackBar("Permohonan telah ditolak.", Colors.red);
        await _kirimNotifikasiStatus(data: data, isApproved: false);
      }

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

    return Scaffold(
      body: StreamBuilder<DocumentSnapshot>(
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

          // Gunakan SingleChildScrollView untuk seluruh halaman
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.grey.withOpacity(0.1), blurRadius: 10)
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Foto dengan ukuran lebih kecil
                      Center(
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: (data['photoBase64'] != null &&
                                  data['photoBase64'].toString().isNotEmpty)
                              ? MemoryImage(base64Decode(data['photoBase64']))
                              : null,
                          child: (data['photoBase64'] == null ||
                                  data['photoBase64'].toString().isEmpty)
                              ? const Icon(Icons.person,
                                  size: 50, color: Colors.grey)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Gunakan ListView.separated di dalam Column dengan shrinkWrap
                      ..._buildInfoFields(data),

                      const SizedBox(height: 30),
                      _buildActionButtons(data),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Method baru untuk membangun semua field info
  List<Widget> _buildInfoFields(Map<String, dynamic> data) {
    final fields = [
      {'label': 'Nama Lengkap', 'value': data['nama'] ?? '-'},
      {'label': 'Asal Kampus / Sekolah', 'value': data['asalKampus'] ?? '-'},
      {'label': 'Periode Magang', 'value': data['periodeMagang'] ?? '-'},
      {'label': 'No Telp / WA', 'value': data['noTelpWA'] ?? '-'},
      {'label': 'Email', 'value': data['email'] ?? '-'},
      {'label': 'Nama Dosen / Guru', 'value': data['namaDosen'] ?? '-'},
    ];

    List<Widget> widgets = [];

    for (var field in fields) {
      widgets.add(_buildReadOnlyField(field['label']!, field['value']!));
      widgets.add(const SizedBox(height: 20));
    }

    // Tambah field Divisi (FutureBuilder)
    widgets.add(_buildDivisiField(data['idDivisi'] ?? data['divisi']));
    widgets.add(const SizedBox(height: 20));

    // Tambah bagian Dokumen
    widgets.add(
      const Text("Dokumen / Pengantar",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
    );
    widgets.add(const SizedBox(height: 10));
    widgets.add(
      OutlinedButton.icon(
        onPressed: () => _openDriveLink(data['docUrl']),
        icon: const Icon(Icons.link, color: Color(0xFF0066B3), size: 18),
        label: const Text("Lihat Surat Pengantar (Google Drive)",
            style: TextStyle(color: Color(0xFF0066B3), fontSize: 13)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );

    return widgets;
  }

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back, size: 24),
          onPressed: () => widget.onNavigate('Permohonan Magang'),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            "Detail Pendaftar Magang",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w500, color: Colors.grey)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            value,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildDivisiField(String? idDivisi) {
    final divisiId = idDivisi ?? '';
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('divisi')
          .where('idDivisi', isEqualTo: divisiId)
          .limit(1)
          .get(),
      builder: (context, snapshot) {
        String nama = '-';
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          final docData =
              snapshot.data!.docs.first.data() as Map<String, dynamic>;
          nama = docData['namaDivisi'] ?? divisiId;
        } else if (divisiId.isNotEmpty) {
          nama = divisiId;
        }
        return _buildReadOnlyField("Divisi", nama);
      },
    );
  }

  Widget _buildActionButtons(Map<String, dynamic> data) {
    final status = data['status'] ?? 'pending';
    if (status == 'pending' || status == null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed:
                  _isProcessing ? null : () => _handleApproval(data, false),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text("Tolak", style: TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed:
                  _isProcessing ? null : () => _handleApproval(data, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066B3),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text("Setuju", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      );
    } else {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: status == 'Disetujui'
              ? Colors.green.withOpacity(0.1)
              : Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          "STATUS: ${status.toString().toUpperCase()}",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: status == 'Disetujui' ? Colors.green : Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      );
    }
  }
}
