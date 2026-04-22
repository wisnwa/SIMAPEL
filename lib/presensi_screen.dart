import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'package:universal_html/html.dart' as html;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';

class PresensiScreen extends StatefulWidget {
  const PresensiScreen({Key? key}) : super(key: key);

  @override
  State<PresensiScreen> createState() => _PresensiScreenState();
}

class _PresensiScreenState extends State<PresensiScreen> {
  // --- STATE FILTER ---
  String selectedDivisiId = 'Semua';
  String searchQuery = '';
  DateTime? startDate;
  DateTime? endDate;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  // --- STATE DATA ---
  List<Map<String, dynamic>> allData = [];
  List<Map<String, dynamic>> filteredData = [];
  Map<String, String> userDivisiMap = {};
  List<Map<String, dynamic>> divisiList = [];

  bool isLoading = true;

  static const List<int> _colFlex = [2, 2, 1, 2, 3, 1, 1];

  @override
  void initState() {
    super.initState();
    // === INISIALISASI FILTER TANGGAL = HARI INI (TANPA WAKTU) ===
    final DateTime now = DateTime.now();
    final DateTime todayStart = DateTime(now.year, now.month, now.day);
    startDate = todayStart;
    // PERUBAHAN: endDate juga di-set ke todayStart (00:00) bukan todayEnd (23:59)
    endDate = todayStart;
    // Format untuk ditampilkan di TextField
    _dateController.text = DateFormat('dd MMM yyyy').format(todayStart);
    // ==========================================================
    _fetchMasterData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  // ===========================================================================
  // 1. FETCHING DATA & LOGIKA RELASI (tidak diubah)
  // ===========================================================================

  Future<void> _fetchMasterData() async {
    try {
      final divSnap =
          await FirebaseFirestore.instance.collection('divisi').get();
      List<Map<String, dynamic>> tempDivisi = [
        {'id': 'Semua', 'nama': 'Semua Divisi'}
      ];
      for (var doc in divSnap.docs) {
        tempDivisi.add({'id': doc.id, 'nama': doc['namaDivisi']});
      }

      final userSnap =
          await FirebaseFirestore.instance.collection('users').get();
      Map<String, String> tempUserDivMap = {};
      for (var doc in userSnap.docs) {
        tempUserDivMap[doc.id] =
            doc.data().containsKey('idDivisi') ? doc['idDivisi'] : 'unknown';
      }

      setState(() {
        divisiList = tempDivisi;
        userDivisiMap = tempUserDivMap;
      });

      _listenToAbsensi();
    } catch (e) {
      debugPrint("Error fetch master: $e");
    }
  }

  void _listenToAbsensi() {
    FirebaseFirestore.instance
        .collection('absensi')
        .snapshots()
        .listen((snapshot) {
      List<Map<String, dynamic>> tempAllData = [];
      for (var doc in snapshot.docs) {
        var data = doc.data();
        data['docId'] = doc.id;
        String uId = data['idUser'] ?? '';
        data['idDivisi'] = userDivisiMap[uId] ?? 'unknown';
        tempAllData.add(data);
      }

      if (mounted) {
        setState(() {
          allData = tempAllData;
          isLoading = false;
        });
        _applyFilter();
      }
    });
  }

  // ===========================================================================
  // 2. LOGIKA FILTER & SEARCH (tidak diubah)
  // ===========================================================================

  void _applyFilter() {
    List<Map<String, dynamic>> temp = List.from(allData);

    if (searchQuery.isNotEmpty) {
      temp = temp.where((item) {
        String nama = (item['nama'] ?? '').toString().toLowerCase();
        return nama.contains(searchQuery.toLowerCase());
      }).toList();
    }

    if (selectedDivisiId != 'Semua') {
      temp =
          temp.where((item) => item['idDivisi'] == selectedDivisiId).toList();
    }

    if (startDate != null && endDate != null) {
      temp = temp.where((item) {
        String tglStr = item['tanggal'] ?? '';
        if (tglStr.isEmpty) return false;
        try {
          DateTime docDate = DateFormat("yyyy_MM_dd").parse(tglStr);
          // Filter inklusif: startDate <= docDate <= endDate
          // Menggunakan pendekatan subtract/add untuk menghindari masalah waktu
          return docDate
                  .isAfter(startDate!.subtract(const Duration(days: 1))) &&
              docDate.isBefore(endDate!.add(const Duration(days: 1)));
        } catch (e) {
          return false;
        }
      }).toList();
    }

    setState(() {
      filteredData = temp;
    });
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate!, end: endDate!)
          : null,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF0066B3)),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        startDate = picked.start;
        endDate = picked.end;
        String startStr = DateFormat('dd MMM yyyy').format(picked.start);
        String endStr = DateFormat('dd MMM yyyy').format(picked.end);
        if (picked.start == picked.end) {
          _dateController.text = startStr;
        } else {
          _dateController.text = "$startStr - $endStr";
        }
      });
      _applyFilter();
    }
  }

  // ===========================================================================
  // 3. OPERASI UPDATE, DELETE, & EXPORT (tidak diubah)
  // ===========================================================================

  Future<void> _deleteData(String docId) async {
    bool confirm = await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Hapus Presensi?"),
            content: const Text("Tindakan ini tidak bisa dibatalkan."),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("Batal")),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text("Hapus"),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      await FirebaseFirestore.instance
          .collection('absensi')
          .doc(docId)
          .delete();
    }
  }

  void _showEditDialog(Map<String, dynamic> data) {
    final statusCtrl = TextEditingController(text: data['status']);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Presensi"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: statusCtrl,
                decoration: const InputDecoration(
                    labelText: "Status (Hadir/Sakit/Izin/Alfa)")),
            const SizedBox(height: 10),
            const Text(
                "Fitur Edit Jam/Lokasi perlu pengembangan spesifik tipe data Timestamp/Geopoint.",
                style: TextStyle(color: Colors.grey, fontSize: 12))
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection('absensi')
                  .doc(data['docId'])
                  .update({
                'status': statusCtrl.text,
              });
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  void _exportToCsv() {
    if (filteredData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Tidak ada data untuk diekspor")));
      return;
    }

    List<List<dynamic>> rows = [];
    rows.add([
      "Tanggal",
      "Nama",
      "Jam Check-In",
      "Jam Check-Out",
      "Status",
      "Lokasi",
      "Aktivitas",
      "Ada Lampiran"
    ]);

    for (var d in filteredData) {
      String inStr = "-", outStr = "-", lokasiStr = "-", aktivitas = "-";

      if (d['checkIn'] != null) {
        Timestamp? tIn = d['checkIn']['jam'];
        if (tIn != null) inStr = DateFormat('HH:mm:ss').format(tIn.toDate());
        if (d['checkIn']['lokasi'] != null) {
          GeoPoint geo = d['checkIn']['lokasi'];
          lokasiStr = "${geo.latitude}, ${geo.longitude}";
        }
      }

      if (d['checkOut'] != null) {
        Timestamp? tOut = d['checkOut']['jam'];
        if (tOut != null) outStr = DateFormat('HH:mm:ss').format(tOut.toDate());
        aktivitas = d['checkOut']['kegiatan'] ?? "-";
      }

      String tglFormat = d['tanggal'] ?? '';

      rows.add([
        tglFormat,
        d['nama'] ?? '-',
        inStr,
        outStr,
        d['status'] ?? '-',
        lokasiStr,
        aktivitas,
        (d['lampiran'] != null && d['lampiran'] != "") ? "Ya" : "Tidak"
      ]);
    }

    String csv = const ListToCsvConverter().convert(rows);
    final bytes = utf8.encode(csv);
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.document.createElement('a') as html.AnchorElement
      ..href = url
      ..style.display = 'none'
      ..download = 'laporan_presensi.csv';
    html.document.body!.children.add(anchor);
    anchor.click();
    html.document.body!.children.remove(anchor);
    html.Url.revokeObjectUrl(url);
  }

  // ===========================================================================
  // 4. UI BUILDING (DENGAN PENINGKATAN RESPONSIF & LAMPIRAN)
  // ===========================================================================

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'hadir':
        return const Color(0xFF0F9D58);
      case 'izin':
        return const Color(0xFF2196F3);
      case 'sakit':
        return const Color(0xFFF44336);
      case 'alfa':
        return const Color(0xFFFFC107);
      default:
        return Colors.grey;
    }
  }

  String _formatJam(
      Map<String, dynamic>? checkIn, Map<String, dynamic>? checkOut) {
    String inStr = "--:--";
    String outStr = "--:--";
    if (checkIn != null && checkIn['jam'] != null) {
      inStr =
          DateFormat('HH:mm').format((checkIn['jam'] as Timestamp).toDate());
    }
    if (checkOut != null && checkOut['jam'] != null) {
      outStr =
          DateFormat('HH:mm').format((checkOut['jam'] as Timestamp).toDate());
    }
    if (inStr == "--:--" && outStr == "--:--") return "-";
    return "$inStr - $outStr";
  }

  String _formatLokasi(Map<String, dynamic>? checkIn) {
    if (checkIn == null || checkIn['lokasi'] == null) return "-";
    GeoPoint geo = checkIn['lokasi'];
    return "${geo.latitude.toStringAsFixed(4)}, ${geo.longitude.toStringAsFixed(4)}";
  }

  // ======================== LAMPIRAN: BUKA LINK ========================
  Future<void> _openLampiran(String? url) async {
    if (url == null || url.isEmpty) return;
    final Uri uri = Uri.tryParse(url) ?? Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak dapat membuka link lampiran")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return ListView(
      padding: EdgeInsets.all(isMobile ? 16 : 30),
      children: [
        Text("Monitoring Presensi & Logbook",
            style: TextStyle(
                fontSize: isMobile ? 18 : 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        isMobile ? _buildMobileFilter() : _buildDesktopFilter(),
        const SizedBox(height: 20),
        isLoading
            ? const Center(
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator()))
            : (isMobile ? _buildMobileCards() : _buildDesktopTable()),
        const SizedBox(height: 24),
        isMobile
            ? SizedBox(width: double.infinity, child: _buildExportButton())
            : Align(
                alignment: Alignment.centerLeft, child: _buildExportButton()),
      ],
    );
  }

  // ─────────────────── WIDGET FILTER (sama seperti semula) ──────────────────────────
  Widget _buildDesktopFilter() {
    return Row(
      children: [
        Expanded(flex: 2, child: _buildSearchField()),
        const SizedBox(width: 16),
        Expanded(flex: 1, child: _buildDivisiDropdown()),
        const SizedBox(width: 16),
        Expanded(flex: 1, child: _buildDateField()),
      ],
    );
  }

  Widget _buildMobileFilter() {
    return Column(
      children: [
        _buildSearchField(),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildDivisiDropdown()),
            const SizedBox(width: 10),
            Expanded(child: _buildDateField()),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (val) {
        setState(() => searchQuery = val);
        _applyFilter();
      },
      decoration: InputDecoration(
        hintText: "Cari Nama Peserta...",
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
    if (divisiList.isEmpty) return const LinearProgressIndicator();

    return DropdownButtonFormField<String>(
      value: selectedDivisiId,
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      items: divisiList
          .map((v) => DropdownMenuItem(
              value: v['id'].toString(), child: Text(v['nama'].toString())))
          .toList(),
      onChanged: (val) {
        setState(() => selectedDivisiId = val!);
        _applyFilter();
      },
    );
  }

  Widget _buildDateField() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _dateController,
            readOnly: true,
            onTap: () => _selectDateRange(context),
            decoration: InputDecoration(
              hintText: "Pilih Tanggal",
              suffixIcon:
                  const Icon(Icons.calendar_month, color: Color(0xFF0066B3)),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
          ),
        ),
        if (startDate != null)
          IconButton(
            icon: const Icon(Icons.close, color: Colors.red),
            onPressed: () {
              setState(() {
                startDate = null;
                endDate = null;
                _dateController.clear();
              });
              _applyFilter();
            },
          )
      ],
    );
  }

  Widget _buildExportButton() {
    return ElevatedButton.icon(
      onPressed: _exportToCsv,
      icon: const Icon(Icons.download, color: Colors.white, size: 18),
      label: const Text("Ekspor ke CSV", style: TextStyle(color: Colors.white)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green[700],
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // ─────────────────── TABEL DESKTOP DENGAN HORIZONTAL SCROLL & TOOLTIP ───────────────────
  Widget _buildDesktopTable() {
    if (filteredData.isEmpty) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(40),
              child: Text("Data tidak ditemukan")));
    }

    // Bungkus dengan SingleChildScrollView agar bisa scroll horizontal jika layar terlalu sempit
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        width: MediaQuery.of(context).size.width *
            0.95, // lebar relatif agar tidak keci
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalFlex = _colFlex.fold(0, (a, b) => a + b);
            final availableWidth = constraints.maxWidth - 32;
            final widths =
                _colFlex.map((f) => availableWidth * f / totalFlex).toList();

            return Column(
              children: [
                Container(
                  color: const Color(0xFF0066B3),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      _buildHeaderCell(widths[0], 'Nama / Tgl'),
                      _buildHeaderCell(widths[1], 'Jam (M/P)'),
                      _buildHeaderCell(widths[2], 'Status'),
                      _buildHeaderCell(widths[3], 'Lokasi'),
                      _buildHeaderCell(widths[4], 'Ringkasan Aktivitas'),
                      _buildHeaderCell(widths[5], 'Lampiran'),
                      _buildHeaderCell(widths[6], 'Aksi'),
                    ],
                  ),
                ),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredData.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, thickness: 1),
                  itemBuilder: (_, i) =>
                      _buildDesktopRow(filteredData[i], widths),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderCell(double width, String label) {
    return SizedBox(
      width: width,
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
    );
  }

  Widget _buildDesktopRow(Map<String, dynamic> d, List<double> widths) {
    final color = _statusColor(d['status'] ?? 'Unknown');
    String tglStr = d['tanggal'] ?? '';
    tglStr = tglStr.replaceAll("_", "-");

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Nama / Tanggal (dengan tooltip)
          SizedBox(
            width: widths[0],
            child: Tooltip(
              message: "${d['nama'] ?? '-'}\n$tglStr",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d['nama'] ?? '-',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(tglStr,
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
            ),
          ),
          // Jam
          SizedBox(
            width: widths[1],
            child: Text(_formatJam(d['checkIn'], d['checkOut']),
                style: const TextStyle(fontSize: 13)),
          ),
          // Status
          SizedBox(
            width: widths[2],
            child: _buildStatusBadge(d['status'] ?? '-', color),
          ),
          // Lokasi (dengan tooltip)
          SizedBox(
            width: widths[3],
            child: Tooltip(
              message: _formatLokasi(d['checkIn']),
              child: Text(_formatLokasi(d['checkIn']),
                  style: const TextStyle(fontSize: 13)),
            ),
          ),
          // Aktivitas (tooltip)
          SizedBox(
            width: widths[4],
            child: Tooltip(
              message: d['checkOut']?['kegiatan'] ?? '-',
              child: Text(d['checkOut']?['kegiatan'] ?? '-',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 13)),
            ),
          ),
          // Lampiran (bisa dibuka)
          SizedBox(
            width: widths[5],
            child: _buildLampiran(d['lampiran']),
          ),
          // Aksi
          SizedBox(
            width: widths[6],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _showEditDialog(d)),
                IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _deleteData(d['docId'])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────── MOBILE CARDS (lampiran juga bisa dibuka) ───────────────────
  Widget _buildMobileCards() {
    if (filteredData.isEmpty)
      return const Center(child: Text("Data tidak ditemukan"));
    return Column(
      children: filteredData.map((d) => _buildMobileCard(d)).toList(),
    );
  }

  Widget _buildMobileCard(Map<String, dynamic> d) {
    final color = _statusColor(d['status'] ?? 'Unknown');
    String tglStr = (d['tanggal'] ?? '').toString().replaceAll("_", "-");

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8)
          ]),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(left: BorderSide(color: color, width: 4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d['nama'] ?? '-',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(tglStr,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                _buildStatusBadge(d['status'] ?? '-', color),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildInfoRow(Icons.access_time, "Jam",
                    _formatJam(d['checkIn'], d['checkOut'])),
                const SizedBox(height: 6),
                _buildInfoRow(
                    Icons.location_on, "Lokasi", _formatLokasi(d['checkIn'])),
                const SizedBox(height: 6),
                _buildInfoRow(Icons.description, "Aktivitas",
                    d['checkOut']?['kegiatan'] ?? '-'),
                if (d['lampiran'] != null && d['lampiran'] != "") ...[
                  const SizedBox(height: 6),
                  _buildInfoRow(Icons.attach_file, "Lampiran", d['lampiran'],
                      isLink: true),
                ],
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                        onPressed: () => _showEditDialog(d),
                        icon: const Icon(Icons.edit, size: 15),
                        label:
                            const Text("Edit", style: TextStyle(fontSize: 12)),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.blue,
                            visualDensity: VisualDensity.compact)),
                    TextButton.icon(
                        onPressed: () => _deleteData(d['docId']),
                        icon: const Icon(Icons.delete, size: 15),
                        label:
                            const Text("Hapus", style: TextStyle(fontSize: 12)),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                            visualDensity: VisualDensity.compact)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.5))),
      child: Text(status,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  // ======================== LAMPIRAN: SEKARANG BISA DIKLIK & BUKA LINK ========================
  Widget _buildLampiran(String? lampiran) {
    if (lampiran == null || lampiran.isEmpty) {
      return const Text("-",
          style: TextStyle(color: Colors.grey, fontSize: 13));
    }
    return InkWell(
      onTap: () => _openLampiran(lampiran),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.picture_as_pdf, color: Colors.red, size: 16),
          SizedBox(width: 4),
          Text("Link",
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue,
                  decoration: TextDecoration.underline)),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value,
      {bool isLink = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: Colors.grey[500]),
        const SizedBox(width: 8),
        SizedBox(
            width: 72,
            child: Text(label,
                style: TextStyle(fontSize: 12, color: Colors.grey[500]))),
        Expanded(
          child: GestureDetector(
            onTap:
                isLink && value.isNotEmpty ? () => _openLampiran(value) : null,
            child: Text(
              value,
              style: TextStyle(
                  fontSize: 13,
                  color: isLink ? Colors.blue : Colors.black87,
                  decoration:
                      isLink ? TextDecoration.underline : TextDecoration.none),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ),
      ],
    );
  }
}