import 'package:flutter/material.dart';

class ManageUserScreen extends StatelessWidget {
  final Function(String) onNavigate;
  const ManageUserScreen({Key? key, required this.onNavigate}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return ListView(
      padding: EdgeInsets.all(isMobile ? 16 : 30),
      children: [
        // ── HEADER + TOMBOL CREATE ──
        isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Manajemen User",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildCreateButton(),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Manajemen User",
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  _buildCreateButton(),
                ],
              ),

        const SizedBox(height: 20),

        // ── FILTER ──
        isMobile
            ? Column(
                children: [
                  _buildSearchField(),
                  const SizedBox(height: 12),
                  _buildDivisiDropdown(),
                ],
              )
            : Row(
                children: [
                  Expanded(flex: 2, child: _buildSearchField()),
                  const SizedBox(width: 16),
                  Expanded(flex: 1, child: _buildDivisiDropdown()),
                ],
              ),

        const SizedBox(height: 20),

        // ── TABEL ──
        isMobile
            ? _buildMobileCardList(context)
            : _buildDesktopTable(context),
      ],
    );
  }

  // ─────────────── HEADER WIDGETS ──────────────────────
  Widget _buildCreateButton() {
    return ElevatedButton.icon(
      onPressed: () => onNavigate('Create User'),
      icon: const Icon(Icons.person_add, color: Colors.white, size: 18),
      label: const Text("Tambah User",
          style: TextStyle(color: Colors.white, fontSize: 14)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0066B3),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      decoration: InputDecoration(
        hintText: "Search Name...",
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildDivisiDropdown() {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
      ),
      hint: const Text("Filter by Divisi"),
      items: ['Semua Divisi', 'IT', 'Keuangan', 'SDM'].map((String value) {
        return DropdownMenuItem<String>(value: value, child: Text(value));
      }).toList(),
      onChanged: (_) {},
    );
  }

  // ─────────────── DESKTOP: DataTable ──────────────────
  Widget _buildDesktopTable(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.of(context).size.width - 60,
          ),
          child: DataTable(
            headingRowColor:
                MaterialStateProperty.all(const Color(0xFF0066B3)),
            columnSpacing: 20,
            horizontalMargin: 20,
            columns: const [
              DataColumn(
                  label: Text('Nama',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('No Telp/WA',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Email',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Role',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Divisi',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Detail',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
              DataColumn(
                  label: Text('Aksi',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white))),
            ],
            rows: [
              _buildDataRow('Aan Setiawan', '0812345678', 'aan@mail.com',
                  'user', 'IT', context),
              _buildDataRow('Vox Purba', '0898765432', 'vox@mail.com',
                  'admin', 'Admin', context),
            ],
          ),
        ),
      ),
    );
  }

  DataRow _buildDataRow(String nama, String phone, String email,
      String role, String divisi, BuildContext context) {
    return DataRow(cells: [
      DataCell(Text(nama, style: const TextStyle(fontSize: 13))),
      DataCell(Text(phone, style: const TextStyle(fontSize: 13))),
      DataCell(Text(email, style: const TextStyle(fontSize: 13))),
      DataCell(Text(
        role.toUpperCase(),
        style: TextStyle(
            color: role == 'admin' ? Colors.red : Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 13),
      )),
      DataCell(Text(divisi, style: const TextStyle(fontSize: 13))),
      DataCell(TextButton(
        onPressed: () => onNavigate('Detail User'),
        child: const Text("Lihat Detail",
            style: TextStyle(
                color: Colors.blue,
                decoration: TextDecoration.underline,
                fontSize: 13)),
      )),
      DataCell(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
            tooltip: 'Edit',
            visualDensity: VisualDensity.compact,
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
            tooltip: 'Hapus',
            visualDensity: VisualDensity.compact,
            onPressed: () {},
          ),
        ],
      )),
    ]);
  }

  // ─────────────── MOBILE: Card List ───────────────────
  Widget _buildMobileCardList(BuildContext context) {
    final users = [
      {
        'nama': 'Aan Setiawan',
        'phone': '0812345678',
        'email': 'aan@mail.com',
        'role': 'user',
        'divisi': 'IT',
      },
      {
        'nama': 'Vox Purba',
        'phone': '0898765432',
        'email': 'vox@mail.com',
        'role': 'admin',
        'divisi': 'Admin',
      },
    ];

    return Column(
      children: users.map((user) => _buildUserCard(user)).toList(),
    );
  }

  Widget _buildUserCard(Map<String, String> user) {
    final isAdmin = user['role'] == 'admin';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris atas: Nama + Badge Role
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(user['nama']!,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isAdmin
                      ? Colors.red.withOpacity(0.1)
                      : Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  user['role']!.toUpperCase(),
                  style: TextStyle(
                      color: isAdmin ? Colors.red : Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Info
          _buildInfoRow(Icons.phone, user['phone']!),
          const SizedBox(height: 4),
          _buildInfoRow(Icons.email, user['email']!),
          const SizedBox(height: 4),
          _buildInfoRow(Icons.business, user['divisi']!),

          const Divider(height: 20),

          // Aksi
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => onNavigate('Detail User'),
                icon: const Icon(Icons.visibility, size: 16),
                label: const Text("Detail", style: TextStyle(fontSize: 13)),
                style: TextButton.styleFrom(
                    foregroundColor: Colors.blue,
                    visualDensity: VisualDensity.compact),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.edit, size: 16),
                label: const Text("Edit", style: TextStyle(fontSize: 13)),
                style: TextButton.styleFrom(
                    foregroundColor: Colors.blue,
                    visualDensity: VisualDensity.compact),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.delete, size: 16),
                label: const Text("Hapus", style: TextStyle(fontSize: 13)),
                style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                    visualDensity: VisualDensity.compact),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[500]),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}