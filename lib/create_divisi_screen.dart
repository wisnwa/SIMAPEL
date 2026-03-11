import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CreateDivisiScreen extends StatefulWidget {
  final Function(String) onNavigate;
  const CreateDivisiScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  State<CreateDivisiScreen> createState() => _CreateDivisiScreenState();
}

class _CreateDivisiScreenState extends State<CreateDivisiScreen> {
  final TextEditingController _namaDivisiCtrl = TextEditingController();
  final TextEditingController _namaMentorCtrl = TextEditingController();
  final TextEditingController _noHpMentorCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _namaDivisiCtrl.dispose();
    _namaMentorCtrl.dispose();
    _noHpMentorCtrl.dispose();
    super.dispose();
  }

  // --- LOGIKA GENERATE ID & SIMPAN DATA ---
  Future<void> _simpanData() async {
    if (_namaDivisiCtrl.text.isEmpty || _namaMentorCtrl.text.isEmpty || _noHpMentorCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Harap isi semua field!"), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final divisiRef = FirebaseFirestore.instance.collection('divisi');
      
      // 1. Mencari ID terakhir untuk membuat auto-increment (div_00X)
      final querySnapshot = await divisiRef.orderBy('idDivisi', descending: true).limit(1).get();
      
      String newId = "div_001"; // Default jika data masih kosong
      
      if (querySnapshot.docs.isNotEmpty) {
        String lastId = querySnapshot.docs.first['idDivisi'] as String; // Contoh: "div_002"
        int lastNumber = int.tryParse(lastId.split('_').last) ?? 0;
        newId = "div_${(lastNumber + 1).toString().padLeft(3, '0')}";
      }

      // 2. Menyimpan data baru ke Firestore
      await divisiRef.doc(newId).set({
        'idDivisi': newId,
        'namaDivisi': _namaDivisiCtrl.text.trim(),
        'namaMentor': _namaMentorCtrl.text.trim(),
        'noHpMentor': _noHpMentorCtrl.text.trim(),
      });

      setState(() => _isLoading = false);
      
      // 3. Kembali ke halaman manajemen jika berhasil
      widget.onNavigate('Manajemen Divisi');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Berhasil membuat divisi baru!"), backgroundColor: Colors.green));
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Terjadi kesalahan: $e"), backgroundColor: Colors.red));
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
              onPressed: () => widget.onNavigate('Manajemen Divisi'),
            ),
            const SizedBox(width: 10),
            const Text("Create Divisi", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 30),
        Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)]
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField("Nama Divisi", _namaDivisiCtrl),
              const SizedBox(height: 30),
              _buildTextField("Nama PIC (Mentor)", _namaMentorCtrl),
              const SizedBox(height: 30),
              _buildTextField("No HP PIC", _noHpMentorCtrl, keyboardType: TextInputType.phone),
              const SizedBox(height: 50),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _simpanData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066B3),
                    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                  ),
                  child: _isLoading 
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white))
                      : const Text("Create", style: TextStyle(color: Colors.white, fontSize: 18)),
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          ),
        ),
      ],
    );
  }
}