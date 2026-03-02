import 'package:flutter/material.dart';

class CreateUserScreen extends StatefulWidget {
  final Function(String) onNavigate;
  const CreateUserScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  bool isUserRole = true; // TRUE = User Account, FALSE = Admin Account

  // Fungsi memunculkan kalender (dummy UI)
  Future<void> _selectDateRange(BuildContext context) async {
    await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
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
            const Text("Create User", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 20),

        // TAB SWITCHER (User Account vs Admin Account)
        Row(
          children: [
            InkWell(
              onTap: () => setState(() => isUserRole = true),
              child: Column(
                children: [
                  Text("User Account", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isUserRole ? const Color(0xFF0066B3) : Colors.grey)),
                  const SizedBox(height: 5),
                  Container(height: 3, width: 120, color: isUserRole ? const Color(0xFF0066B3) : Colors.transparent),
                ],
              ),
            ),
            const SizedBox(width: 30),
            InkWell(
              onTap: () => setState(() => isUserRole = false),
              child: Column(
                children: [
                  Text("Admin Account", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: !isUserRole ? const Color(0xFF0066B3) : Colors.grey)),
                  const SizedBox(height: 5),
                  Container(height: 3, width: 130, color: !isUserRole ? const Color(0xFF0066B3) : Colors.transparent),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),

        // FORM INPUT
        Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField("Nama Lengkap"),
              const SizedBox(height: 25),
              _buildTextField("No Telp / WA"),
              const SizedBox(height: 25),
              _buildTextField("Email"),
              
              // TAMPILKAN JIKA YANG DIPILIH ADALAH "USER ACCOUNT"
              if (isUserRole) ...[
                const SizedBox(height: 25),
                _buildTextField("Asal Kampus / Sekolah"),
                const SizedBox(height: 25),
                
                // Field Periode Magang (Dengan DateRange Picker)
                const Text("Periode Magang", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                TextField(
                  readOnly: true,
                  onTap: () => _selectDateRange(context),
                  decoration: InputDecoration(
                    hintText: "Pilih Tanggal Masuk - Keluar",
                    suffixIcon: const Icon(Icons.calendar_month, color: Color(0xFF0066B3)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  ),
                ),
                
                const SizedBox(height: 25),
                _buildTextField("Divisi"),
                const SizedBox(height: 25),
                _buildTextField("Nama Dosen / Guru"),
                const SizedBox(height: 25),
                
                // Tombol Upload File
                Row(
                  children: [
                    _buildUploadButton("Upload Dokumen / Pengantar", Icons.upload_file),
                    const SizedBox(width: 20),
                    _buildUploadButton("Upload Foto", Icons.camera_alt),
                  ],
                ),
              ],

              const SizedBox(height: 50),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => widget.onNavigate('Manajemen User'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066B3),
                    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                  ),
                  child: const Text("Create", style: TextStyle(color: Colors.white, fontSize: 18)),
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  Widget _buildTextField(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        TextField(
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadButton(String text, IconData icon) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: () {}, // Logika pick file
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