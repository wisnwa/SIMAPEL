import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class PermissionScreen extends StatefulWidget {
  final String userId;

  const PermissionScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  final _formKey = GlobalKey<FormState>();

  String _jenisPerizinan = 'Izin';
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _driveLinkController = TextEditingController();
  bool _isSubmitting = false;
  String _userName = '';

  final List<String> _jenisOptions = ['Izin', 'Sakit'];

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  @override
  void dispose() {
    _driveLinkController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserName() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      if (doc.exists && mounted) {
        setState(() {
          _userName = doc.data()?['nama'] ?? 'Unknown';
        });
      }
    } catch (e) {
      debugPrint('Error fetching user name: $e');
    }
  }

  Future<void> _submitPermission() async {
    if (!_formKey.currentState!.validate()) return;

    final link = _driveLinkController.text.trim();
    if (link.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap masukkan link Google Drive')),
      );
      return;
    }
    if (!link.contains('drive.google.com')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Link harus merupakan Google Drive URL yang valid')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Format tanggal untuk field di dalam dokumen (pakai underscore)
      String tanggalField = DateFormat('yyyy_MM_dd').format(_selectedDate);
      // Format untuk ID dokumen: user_{userId}_{YYYYMMDD} (tanpa underscore)
      String docId =
          '${widget.userId}_${DateFormat('yyyyMMdd').format(_selectedDate)}';

      await FirebaseFirestore.instance.collection('absensi').doc(docId).set({
        'idUser': widget.userId,
        'lampiran': link,
        'nama': _userName,
        'status': _jenisPerizinan,
        'tanggal': tanggalField,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perizinan berhasil dikirim')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perizinan Magang'),
        backgroundColor: const Color(0xFF0066B3),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Perizinan Magang',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  // Jenis Perizinan
                  const Text('Jenis Perizinan',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _jenisPerizinan,
                    items: _jenisOptions.map((e) {
                      return DropdownMenuItem(value: e, child: Text(e));
                    }).toList(),
                    onChanged: (val) => setState(() => _jenisPerizinan = val!),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Tanggal Perizinan
                  const Text('Tanggal Perizinan',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && picked != _selectedDate) {
                        setState(() => _selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(DateFormat('dd MMMM yyyy', 'id_ID')
                              .format(_selectedDate)),
                          const Icon(Icons.calendar_today, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Unggah File Pendukung (Link Google Drive)
                  const Text('Unggah File Pendukung (Link Google Drive)',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _driveLinkController,
                    decoration: InputDecoration(
                      hintText: 'Masukkan link Google Drive',
                      prefixIcon: const Icon(Icons.link),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Link tidak boleh kosong';
                      }
                      if (!value.contains('drive.google.com')) {
                        return 'Harus berupa link Google Drive yang valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  // Tombol Kirim dengan teks putih
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitPermission,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0066B3),
                        foregroundColor: Colors.white, // ← warna teks putih
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Kirim',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
