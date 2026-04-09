import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class AttendanceHistoryScreen extends StatefulWidget {
  final String userId;
  const AttendanceHistoryScreen({super.key, required this.userId});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  String _selectedFilter = '7 Hari Terakhir';
  final List<String> _filters = [
    '7 Hari Terakhir',
    '30 Hari Terakhir',
    'Bulan ini',
    'Seluruh Tanggal'
  ];

  List<Map<String, dynamic>> _allRecords = [];
  List<Map<String, dynamic>> _filteredRecords = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('absensi')
          .where('idUser', isEqualTo: widget.userId)
          .get();

      List<Map<String, dynamic>> temp = [];
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['docId'] = doc.id;
        temp.add(data);
      }

      temp.sort((a, b) {
        DateTime dateA = _parseDate(a['tanggal']);
        DateTime dateB = _parseDate(b['tanggal']);
        return dateB.compareTo(dateA);
      });

      _allRecords = temp;
      _applyFilter();
    } catch (e) {
      debugPrint('Error fetching attendance: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  DateTime _parseDate(String tanggalStr) {
    List<String> parts = tanggalStr.split('_');
    return DateTime(
        int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  void _applyFilter() {
    setState(() {
      DateTime now = DateTime.now();
      DateTime startDate;

      switch (_selectedFilter) {
        case '7 Hari Terakhir':
          startDate = now.subtract(const Duration(days: 7));
          break;
        case '30 Hari Terakhir':
          startDate = now.subtract(const Duration(days: 30));
          break;
        case 'Bulan ini':
          startDate = DateTime(now.year, now.month, 1);
          break;
        case 'Seluruh Tanggal':
        default:
          _filteredRecords = List.from(_allRecords);
          _isLoading = false;
          return;
      }

      _filteredRecords = _allRecords.where((record) {
        DateTime recordDate = _parseDate(record['tanggal']);
        return recordDate
                .isAfter(startDate.subtract(const Duration(days: 1))) ||
            recordDate.isAtSameMomentAs(startDate);
      }).toList();
      _isLoading = false;
    });
  }

  String _formatTanggalDisplay(String tanggalStr) {
    List<String> parts = tanggalStr.split('_');
    DateTime date =
        DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
    return DateFormat('dd MMMM yyyy', 'id_ID').format(date);
  }

  // Ambil waktu check-in dari map checkIn
  String _getWaktuCheckIn(Map<String, dynamic> record) {
    final checkIn = record['checkIn'];
    if (checkIn is Map && checkIn.containsKey('jam')) {
      Timestamp ts = checkIn['jam'];
      return DateFormat('HH:mm:ss').format(ts.toDate());
    }
    return '--';
  }

  // Ambil waktu check-out dari map checkOut
  String _getWaktuCheckOut(Map<String, dynamic> record) {
    final checkOut = record['checkOut'];
    if (checkOut is Map && checkOut.containsKey('jam')) {
      Timestamp ts = checkOut['jam'];
      return DateFormat('HH:mm:ss').format(ts.toDate());
    }
    return '--';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'hadir':
        return Colors.green;
      case 'sakit':
        return Colors.orange;
      case 'izin':
        return Colors.blue;
      case 'alfa':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Ekspor ke Excel
  Future<void> _exportToExcel() async {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Riwayat Absensi'];

      sheetObject.appendRow([
        TextCellValue('Tanggal'),
        TextCellValue('Status'),
        TextCellValue('Check-In'),
        TextCellValue('Check-Out'),
        TextCellValue('Lampiran'),
      ]);

      for (var record in _filteredRecords) {
        sheetObject.appendRow([
          TextCellValue(_formatTanggalDisplay(record['tanggal'])),
          TextCellValue(record['status'] ?? '-'),
          TextCellValue(_getWaktuCheckIn(record)),
          TextCellValue(_getWaktuCheckOut(record)),
          TextCellValue(record['lampiran'] ?? '-'),
        ]);
      }

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/Riwayat_Absensi_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      File file = File(path);
      await file.writeAsBytes(excel.encode()!);

      if (!mounted) return;
      await Share.shareXFiles([XFile(path)], text: 'Riwayat Absensi');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal export Excel: $e')),
      );
    }
  }

  // Ekspor ke PDF
  Future<void> _exportToPDF() async {
    try {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text('Riwayat Absensi',
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: [
                'Tanggal',
                'Status',
                'Check-In',
                'Check-Out',
                'Lampiran'
              ],
              data: _filteredRecords.map((record) {
                return [
                  _formatTanggalDisplay(record['tanggal']),
                  record['status'] ?? '-',
                  _getWaktuCheckIn(record),
                  _getWaktuCheckOut(record),
                  record['lampiran'] ?? '-',
                ];
              }).toList(),
              border: pw.TableBorder.all(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      );

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/Riwayat_Absensi_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File(path);
      await file.writeAsBytes(await pdf.save());

      if (!mounted) return;
      await Share.shareXFiles([XFile(path)], text: 'Riwayat Absensi');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal export PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Absensi'),
        backgroundColor: const Color(0xFF0066B3),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed:
                _filteredRecords.isEmpty ? null : () => _showExportDialog(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(filter),
                      selected: _selectedFilter == filter,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedFilter = filter;
                            _applyFilter();
                          });
                        }
                      },
                      backgroundColor: Colors.grey.shade200,
                      selectedColor:
                          const Color(0xFF0066B3).withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        color: _selectedFilter == filter
                            ? const Color(0xFF0066B3)
                            : Colors.black87,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Cari...',
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (value) {
                setState(() {
                  if (value.isEmpty) {
                    _applyFilter();
                  } else {
                    _filteredRecords = _allRecords.where((record) {
                      return record['status']
                              ?.toLowerCase()
                              .contains(value.toLowerCase()) ??
                          false;
                    }).toList();
                  }
                });
              },
            ),
          ),
          // List riwayat
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredRecords.isEmpty
                    ? const Center(child: Text('Tidak ada data'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        itemCount: _filteredRecords.length,
                        itemBuilder: (context, index) {
                          final record = _filteredRecords[index];
                          final tanggal =
                              _formatTanggalDisplay(record['tanggal']);
                          final status = record['status'] ?? '-';
                          final checkIn = _getWaktuCheckIn(record);
                          final checkOut = _getWaktuCheckOut(record);
                          final lampiran = record['lampiran'];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        tanggal,
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _getStatusColor(status)
                                              .withValues(alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                              color: _getStatusColor(status)),
                                        ),
                                        child: Text(
                                          status.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: _getStatusColor(status),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  // Lokasi dihilangkan sesuai permintaan
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text('Waktu Check-in',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey)),
                                          const SizedBox(height: 4),
                                          Text(checkIn,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w500)),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text('Waktu Check-out',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey)),
                                          const SizedBox(height: 4),
                                          Text(checkOut,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w500)),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (lampiran != null && lampiran.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: InkWell(
                                        onTap: () {
                                          // Bisa ditambahkan fungsi buka link
                                        },
                                        child: const Text(
                                          'Lihat Lampiran',
                                          style: TextStyle(
                                              color: Color(0xFF0066B3),
                                              decoration:
                                                  TextDecoration.underline),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ekspor Data'),
        content: const Text('Pilih format ekspor:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _exportToExcel();
            },
            child: const Text('Excel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _exportToPDF();
            },
            child: const Text('PDF'),
          ),
        ],
      ),
    );
  }
}
