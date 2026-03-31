import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';

class CreateUserScreen extends StatefulWidget {
  final Function(String) onNavigate;
  const CreateUserScreen({Key? key, required this.onNavigate})
      : super(key: key);

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  bool isUserRole = true; // TRUE = User (Pemagang), FALSE = Admin
  bool _isLoading = false;

  // Controllers
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _telpController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _kampusController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _dosenController = TextEditingController();
  final TextEditingController _driveController =
      TextEditingController(); // Controller Link Drive

  String? _selectedDivisiId;
  String? _photoBase64; // Penampung String Foto
  String? _fileName; // Penampung Nama File Foto

  @override
  void dispose() {
    _namaController.dispose();
    _telpController.dispose();
    _emailController.dispose();
    _kampusController.dispose();
    _dateController.dispose();
    _dosenController.dispose();
    _driveController.dispose();
    super.dispose();
  }

  // --- LOGIKA PICK FOTO & CONVERT KE BASE64 ---
  Future<void> _pickImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );

    if (result != null) {
      Uint8List? fileBytes = result.files.first.bytes;
      String fileName = result.files.first.name;

      if (fileBytes != null) {
        setState(() {
          _photoBase64 = base64Encode(fileBytes);
          _fileName = fileName;
        });
        _showSnackBar("Foto berhasil dipilih: $fileName", Colors.green);
      }
    }
  }

  // --- LOGIKA CREATE USER ---
  Future<void> _createUser() async {
    if (_namaController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty) {
      _showSnackBar("Nama Lengkap dan Email tidak boleh kosong!", Colors.red);
      return;
    }

    if (_telpController.text.trim().isEmpty) {
      _showSnackBar("Nomor WA wajib diisi sebagai", Colors.red);
      return;
    }

    if (isUserRole && _selectedDivisiId == null) {
      _showSnackBar("Silakan pilih divisi!", Colors.orange);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String prefix = isUserRole ? "user" : "admin";

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: isUserRole ? "User" : "Admin")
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
          "${prefix}_${(lastNumber + 1).toString().padLeft(3, '0')}";

      Map<String, dynamic> userData = {
        'nama': _namaController.text.trim(),
        'noTelpWA': _telpController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _telpController.text.trim(),
        'role': isUserRole ? "User" : "Admin",
        'createdAt': FieldValue.serverTimestamp(),
        'photoBase64': _photoBase64, // Simpan Foto Base64
      };

      if (isUserRole) {
        userData.addAll({
          'asalKampus': _kampusController.text.trim(),
          'periodeMagang': _dateController.text,
          'idDivisi': _selectedDivisiId,
          'namaDosen': _dosenController.text.trim(),
          'docUrl': _driveController.text.trim(), // Simpan Link Drive
          'status': 'Aktif',
        });
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(customDocId)
          .set(userData);

      if (mounted) {
        _showSnackBar(
            "Sukses! Akun $customDocId berhasil dibuat.", Colors.green);
        widget.onNavigate('Manajemen User');
      }
    } catch (e) {
      _showSnackBar("Terjadi kesalahan: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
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

  // --- UI COMPONENTS ---

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(30),
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, size: 28),
              onPressed: () => widget.onNavigate('Manajemen User'),
            ),
            const SizedBox(width: 10),
            const Text("Create User",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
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
              const Text("Pilih Role Akun",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: isUserRole,
                    activeColor: const Color(0xFF0066B3),
                    onChanged: (val) => setState(() {
                      isUserRole = val!;
                      _selectedDivisiId = null;
                    }),
                  ),
                  const Text("User (Pemagang)"),
                  const SizedBox(width: 30),
                  Radio<bool>(
                    value: false,
                    groupValue: isUserRole,
                    activeColor: const Color(0xFF0066B3),
                    onChanged: (val) => setState(() => isUserRole = val!),
                  ),
                  const Text("Admin"),
                ],
              ),
              const SizedBox(height: 30),

              // Foto Preview & Picker
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey[200],
                    backgroundImage: _photoBase64 != null
                        ? MemoryImage(base64Decode(_photoBase64!))
                        : null,
                    child: _photoBase64 == null
                        ? const Icon(Icons.camera_alt,
                            size: 40, color: Color(0xFF0066B3))
                        : null,
                  ),
                ),
              ),
              const Center(
                  child: Text("Klik untuk Upload Foto",
                      style: TextStyle(fontSize: 12, color: Colors.grey))),
              const SizedBox(height: 30),

              _buildTextField("Nama Lengkap *", _namaController),
              const SizedBox(height: 25),
              _buildTextField("No Telp / WA*", _telpController),
              const SizedBox(height: 25),
              _buildTextField("Email *", _emailController),

              if (isUserRole) ...[
                const SizedBox(height: 25),
                _buildTextField("Asal Kampus / Sekolah", _kampusController),
                const SizedBox(height: 25),
                const Text("Periode Magang",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                TextField(
                  readOnly: true,
                  onTap: () => _selectDateRange(context),
                  controller: _dateController,
                  decoration: InputDecoration(
                    hintText: "Pilih Tanggal Masuk - Keluar",
                    suffixIcon: const Icon(Icons.calendar_month,
                        color: Color(0xFF0066B3)),
                    border: _outlineBorder(),
                    enabledBorder: _outlineBorder(),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20),
                  ),
                ),
                const SizedBox(height: 25),
                _buildDivisiDropdown(),
                const SizedBox(height: 25),
                _buildTextField("Nama Dosen / Guru", _dosenController),
                const SizedBox(height: 25),
                _buildTextField("Link Google Drive (Dokumen Pengantar)",
                    _driveController), // Field Link Drive
              ],

              const SizedBox(height: 50),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createUser,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066B3),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 50, vertical: 20),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text("Create",
                          style: TextStyle(color: Colors.white, fontSize: 18)),
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  // --- UI HELPERS ---

  Widget _buildTextField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            border: _outlineBorder(),
            enabledBorder: _outlineBorder(),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildDivisiDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Pilih Divisi *",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('divisi').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const LinearProgressIndicator();
            return DropdownButtonFormField<String>(
              value: _selectedDivisiId,
              hint: const Text("Pilih Divisi"),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: _outlineBorder(),
                enabledBorder: _outlineBorder(),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              ),
              items: snapshot.data!.docs.map((doc) {
                return DropdownMenuItem<String>(
                  value: doc.id,
                  child: Text(doc['namaDivisi'] ?? 'Tanpa Nama'),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedDivisiId = val),
            );
          },
        ),
      ],
    );
  }

  OutlineInputBorder _outlineBorder() => OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      );

  Future<void> _selectDateRange(BuildContext context) async {
    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _dateController.text =
            "${picked.start.day}/${picked.start.month}/${picked.start.year} - ${picked.end.day}/${picked.end.month}/${picked.end.year}";
      });
    }
  }
}
