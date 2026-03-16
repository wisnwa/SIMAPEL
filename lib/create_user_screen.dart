import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  // Controllers untuk input teks
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _telpController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _kampusController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _dosenController = TextEditingController();

  // Variabel penampung ID Divisi dari Firestore
  String? _selectedDivisiId;

  @override
  void dispose() {
    _namaController.dispose();
    _telpController.dispose();
    _emailController.dispose();
    _kampusController.dispose();
    _dateController.dispose();
    _dosenController.dispose();
    super.dispose();
  }

  // ── LOGIKA SAVE DATA DENGAN AUTO-PASSWORD DARI NO WA ───────────────────
  Future<void> _createUser() async {
    // Validasi dasar
    if (_namaController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty) {
      _showSnackBar("Nama Lengkap dan Email tidak boleh kosong!", Colors.red);
      return;
    }

    // Validasi No Telp (Penting karena digunakan sebagai Password)
    if (_telpController.text.trim().isEmpty) {
      _showSnackBar("Nomor WA tidak boleh kosong (digunakan sebagai password)!",
          Colors.red);
      return;
    }

    if (isUserRole && _selectedDivisiId == null) {
      _showSnackBar("Silakan pilih divisi terlebih dahulu!", Colors.orange);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String prefix = isUserRole ? "user" : "admin";

      // 1. Ambil semua dokumen dengan role yang sama untuk generate ID custom
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: isUserRole ? "User" : "Admin")
          .get();

      int lastNumber = 0;

      // 2. Cari angka tertinggi dari ID yang sudah ada (user_001, user_005, dst)
      if (snapshot.docs.isNotEmpty) {
        for (var doc in snapshot.docs) {
          String docId = doc.id;
          if (docId.contains('_')) {
            int currentNum = int.tryParse(docId.split('_')[1]) ?? 0;
            if (currentNum > lastNumber) {
              lastNumber = currentNum;
            }
          }
        }
      }

      // 3. Tentukan nomor baru (Angka tertinggi + 1)
      int nextNumber = lastNumber + 1;
      String formattedNumber = nextNumber.toString().padLeft(3, '0');
      String customDocId = "${prefix}_$formattedNumber";

      // 4. Susun Data
      Map<String, dynamic> userData = {
        'nama': _namaController.text.trim(),
        'noTelpWA': _telpController.text.trim(),
        'email': _emailController.text.trim(),
        'password':
            _telpController.text.trim(), // LOGIKA BARU: Password = No WA
        'role': isUserRole ? "User" : "Admin",
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (isUserRole) {
        userData.addAll({
          'asalKampus': _kampusController.text.trim(),
          'periodeMagang': _dateController.text,
          'idDivisi': _selectedDivisiId,
          'namaDosen': _dosenController.text.trim(),
          'status': 'Aktif',
        });
      }

      // 5. Simpan ke Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(customDocId)
          .set(userData);

      if (mounted) {
        _showSnackBar(
            "Sukses! Akun $customDocId berhasil dibuat dengan password sesuai No. WA.",
            Colors.green);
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

  // ── DROPDOWN DIVISI REAL-TIME DARI FIRESTORE ───────────────────────────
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
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator(color: Color(0xFF0066B3));
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Text("Data divisi belum tersedia di database.",
                  style: TextStyle(color: Colors.red, fontSize: 14));
            }

            return DropdownButtonFormField<String>(
              value: _selectedDivisiId,
              hint: const Text("Pilih Divisi"),
              icon: const Icon(Icons.business_center, color: Color(0xFF0066B3)),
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
              onChanged: (val) {
                setState(() => _selectedDivisiId = val);
              },
            );
          },
        ),
      ],
    );
  }

  // ── UI HELPERS ──────────────────────────────────────────────────────────
  OutlineInputBorder _outlineBorder() {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: Colors.grey.shade300),
    );
  }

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

  Future<void> _selectDateRange(BuildContext context) async {
    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF0066B3)),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        _dateController.text =
            "${picked.start.day}/${picked.start.month}/${picked.start.year} - ${picked.end.day}/${picked.end.month}/${picked.end.year}";
      });
    }
  }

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
                  const Text("User (Pemagang)", style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 30),
                  Radio<bool>(
                    value: false,
                    groupValue: isUserRole,
                    activeColor: const Color(0xFF0066B3),
                    onChanged: (val) => setState(() => isUserRole = val!),
                  ),
                  const Text("Admin", style: TextStyle(fontSize: 16)),
                ],
              ),
              const SizedBox(height: 30),
              _buildTextField("Nama Lengkap", _namaController),
              const SizedBox(height: 25),
              _buildTextField("No Telp / WA", _telpController),
              const SizedBox(height: 25),
              _buildTextField("Email", _emailController),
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
                Row(
                  children: [
                    _buildUploadButton(
                        "Upload Dokumen / Pengantar", Icons.upload_file),
                    const SizedBox(width: 20),
                    _buildUploadButton("Upload Foto", Icons.camera_alt),
                  ],
                ),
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
                          borderRadius: BorderRadius.circular(8))),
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

  Widget _buildUploadButton(String text, IconData icon) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: () {},
        icon: Icon(icon, color: const Color(0xFF0066B3)),
        label: Text(text, style: const TextStyle(color: Colors.black87)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 20),
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
