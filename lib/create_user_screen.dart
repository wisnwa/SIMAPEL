import 'package:flutter/material.dart';

class CreateUserScreen extends StatefulWidget {
  final Function(String) onNavigate;
  const CreateUserScreen({Key? key, required this.onNavigate})
      : super(key: key);

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  bool isUserRole =
      true; // TRUE = User Account (Default), FALSE = Admin Account

  final TextEditingController _dateController = TextEditingController();

  // Fungsi memunculkan kalender (dummy UI)
  Future<void> _selectDateRange(BuildContext context) async {
    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      // Builder ini memaksa kalender menjadi pop-up melayang di tengah layar
      builder: (context, child) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 400, // Lebar maksimal kalender
              maxHeight: 550, // Tinggi maksimal kalender
            ),
            child: Theme(
              // Menyesuaikan warna kalender dengan biru Pelindo
              data: ThemeData.light().copyWith(
                colorScheme: const ColorScheme.light(
                  primary: Color(0xFF0066B3),
                  onPrimary: Colors.white,
                  onSurface: Colors.black,
                ),
              ),
              child: child!,
            ),
          ),
        );
      },
    );

    if (picked != null) {
      setState(() {
        // Mengubah format menjadi Tanggal/Bulan/Tahun
        String start =
            "${picked.start.day}/${picked.start.month}/${picked.start.year}";
        String end = "${picked.end.day}/${picked.end.month}/${picked.end.year}";
        _dateController.text =
            "$start - $end"; // Masukkan teks ke dalam TextField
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

        // FORM INPUT
        Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
              ]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- TAMBAHAN RADIO BUTTON ROLE ---
              const Text("Pilih Role Akun",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: isUserRole,
                    activeColor: const Color(0xFF0066B3),
                    onChanged: (bool? value) {
                      setState(() {
                        isUserRole = value!;
                      });
                    },
                  ),
                  const Text("User (Pemagang)", style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 30),
                  Radio<bool>(
                    value: false,
                    groupValue: isUserRole,
                    activeColor: const Color(0xFF0066B3),
                    onChanged: (bool? value) {
                      setState(() {
                        isUserRole = value!;
                      });
                    },
                  ),
                  const Text("Admin", style: TextStyle(fontSize: 16)),
                ],
              ),
              const SizedBox(height: 30),
              // ----------------------------------

              _buildTextField("Nama Lengkap"),
              const SizedBox(height: 25),
              _buildTextField("No Telp / WA"),
              const SizedBox(height: 25),
              _buildTextField("Email"),

              // TAMPILKAN JIKA YANG DIPILIH ADALAH "USER" (isUserRole == true)
              if (isUserRole) ...[
                const SizedBox(height: 25),
                _buildTextField("Asal Kampus / Sekolah"),
                const SizedBox(height: 25),

                // Field Periode Magang (Dengan DateRange Picker)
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
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20),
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
                  onPressed: () => widget.onNavigate('Manajemen User'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0066B3),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 50, vertical: 20),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8))),
                  child: const Text("Create",
                      style: TextStyle(color: Colors.white, fontSize: 18)),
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
        Text(label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        TextField(
          decoration: InputDecoration(
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
