import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WaService {
  static const String _watzapBase = 'https://api.watzap.id/v1';

  static String apiKey = 'V3ELWOCBWBWHDEMX';
  static String numberKey = '9xrrMY7QHl8gSB5I';
  static String endpointUrl = _watzapBase;

  static bool isActive = true;
  static DateTime? _lastConfigFetch;

  static String templatePendaftaran = '';
  static String templateDiterima = '';
  static String templateDitolak = '';

  static Future<void> refreshConfigFromFirestore({bool force = false}) async {
    try {
      final now = DateTime.now();
      if (!force &&
          _lastConfigFetch != null &&
          now.difference(_lastConfigFetch!) < const Duration(minutes: 3)) {
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('wa_gateway')
          .get();

      final raw = doc.data();
      if (raw == null) {
        _lastConfigFetch = now;
        return;
      }

      apiKey = (raw['apiKey'] ?? apiKey).toString().trim();
      endpointUrl = (raw['endpointUrl'] ?? endpointUrl).toString().trim();
      numberKey = (raw['nomorPengirim'] ?? numberKey).toString().trim();
      isActive = (raw['isActive'] ?? isActive) == true;

      final templates = raw['templates'];
      if (templates is Map) {
        templatePendaftaran = (templates['pendaftaran'] ?? templatePendaftaran)
            .toString();
        templateDiterima = (templates['diterima'] ?? templateDiterima).toString();
        templateDitolak = (templates['ditolak'] ?? templateDitolak).toString();
      }

      _lastConfigFetch = now;
    } catch (e) {
      debugPrint('WaService.refreshConfigFromFirestore error: $e');
    }
  }

  static String _resolveSendMessageEndpoint() {
    final configured = endpointUrl.trim();
    if (configured.isEmpty) return '$_watzapBase/send_message';
    if (configured.contains('send_message')) return configured;
    if (configured.endsWith('/')) return '${configured}send_message';
    return '$configured/send_message';
  }

  static Future<void> _logToFirestore({
    required String nomor,
    required bool success,
    required int responseTimeMs,
    required String errorMessage,
    required String jenisPesan,
    String? penerimaNama,
  }) async {
    try {
      final batch = FirebaseFirestore.instance.batch();

      final logRef = FirebaseFirestore.instance.collection('wa_log').doc();
      batch.set(logRef, {
        'dikirimPada': FieldValue.serverTimestamp(),
        'errorMessage': errorMessage,
        'jenisPesan': jenisPesan,
        'penerimaNama': penerimaNama ?? '-',
        'penerimaNomor': nomor,
        'responseTime': responseTimeMs,
        'status': success ? 'berhasil' : 'gagal',
      });

      final gatewayRef = FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('wa_gateway');
      batch.set(
        gatewayRef,
        {
          'statistik.totalTerkirim': FieldValue.increment(1),
          'statistik.pesanBerhasil': FieldValue.increment(success ? 1 : 0),
          'statistik.pesanGagal': FieldValue.increment(success ? 0 : 1),
          'statistik.avgResponseTime': responseTimeMs,
        },
        SetOptions(merge: true),
      );

      await batch.commit();
    } catch (e) {
      debugPrint('WaService._logToFirestore error: $e');
    }
  }

  // ── Simpan history ke SharedPreferences ─────────────────────────────────
  static Future<void> _simpanHistory({
  required String nomor,
  required String pesan,
  required bool berhasil,
  required String keterangan,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString('wa_history') ?? '[]';
    final List<dynamic> raw = jsonDecode(existing);

    // Cast eksplisit setiap item lama
    final List<Map<String, dynamic>> list = raw
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    // Tambah item baru
    list.insert(0, <String, dynamic>{
      'nomor': nomor,
      'pesan': pesan.length > 80 ? '${pesan.substring(0, 80)}...' : pesan,
      'berhasil': berhasil,
      'keterangan': keterangan,
      'waktu': DateTime.now().toIso8601String(),
    });

    final trimmed = list.take(50).toList();
    await prefs.setString('wa_history', jsonEncode(trimmed));
  } catch (e) {
    print('ERROR simpan history: $e');
  }
}

  // ── Ambil history ────────────────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getHistory() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('wa_history') ?? '[]';
    final List<dynamic> list = jsonDecode(raw);
    // Cast eksplisit setiap item
    return list.map((item) {
      return Map<String, dynamic>.from(item as Map);
    }).toList();
  } catch (e) {
    print('ERROR getHistory: $e');
    return [];
  }
}

  // ── Hapus semua history ──────────────────────────────────────────────────
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('wa_history');
  }

  // ── Kirim Pesan ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> kirimPesan({
    required String nomorTujuan,
    required String pesan,
    String jenisPesan = 'lainnya',
    String? penerimaNama,
  }) async {
    await refreshConfigFromFirestore();

    try {
      String nomor = nomorTujuan.replaceAll(RegExp(r'\D'), '');
      if (nomor.startsWith('0')) nomor = '62${nomor.substring(1)}';
      if (!nomor.startsWith('62')) nomor = '62$nomor';

      if (!isActive) {
        await _simpanHistory(
          nomor: nomor,
          pesan: pesan,
          berhasil: false,
          keterangan: 'WA Gateway nonaktif',
        );
        return {
          'success': false,
          'message': 'WA Gateway nonaktif',
        };
      }

      final url = _resolveSendMessageEndpoint();

      print('=== KIRIM PESAN ===');
      print('URL: $url');
      print('Nomor: $nomor');

      final startTime = DateTime.now().millisecondsSinceEpoch;

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'api_key': apiKey,
          'number_key': numberKey,
          'phone_no': nomor,
          'message': pesan,
        }),
      ).timeout(const Duration(seconds: 20));

      final responseTimeMs =
          DateTime.now().millisecondsSinceEpoch - startTime;

      print('Status Code: ${response.statusCode}');
      print('Response: ${response.body}');

      final data = jsonDecode(response.body);
      final status = data['status'].toString();
      final ack = data['ack']?.toString() ?? '';
      final berhasil = status == '200' || ack == 'successfully';
      final keterangan = berhasil
          ? 'Terkirim'
          : (data['message'] ?? 'Gagal mengirim pesan');

      // Simpan ke history
      await _simpanHistory(
        nomor: nomor,
        pesan: pesan,
        berhasil: berhasil,
        keterangan: keterangan,
      );

      // Update statistik
      final prefs = await SharedPreferences.getInstance();
      final total = (prefs.getInt('wa_stat_terkirim') ?? 0) + 1;
      final sukses = (prefs.getInt('wa_stat_berhasil') ?? 0) + (berhasil ? 1 : 0);
      final gagal = (prefs.getInt('wa_stat_gagal') ?? 0) + (berhasil ? 0 : 1);
      await prefs.setInt('wa_stat_terkirim', total);
      await prefs.setInt('wa_stat_berhasil', sukses);
      await prefs.setInt('wa_stat_gagal', gagal);

      await _logToFirestore(
        nomor: nomor,
        success: berhasil,
        responseTimeMs: responseTimeMs,
        errorMessage: berhasil ? '-' : keterangan,
        jenisPesan: jenisPesan,
        penerimaNama: penerimaNama,
      );

      if (berhasil) {
        return {'success': true, 'message': 'Pesan berhasil dikirim'};
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Gagal mengirim pesan',
        };
      }
    } catch (e) {
      print('ERROR kirimPesan: $e');
      await _simpanHistory(
        nomor: nomorTujuan,
        pesan: pesan,
        berhasil: false,
        keterangan: 'Error: $e',
      );

      // Tetap coba log ke Firestore (best effort)
      try {
        await _logToFirestore(
          nomor: nomorTujuan,
          success: false,
          responseTimeMs: 0,
          errorMessage: e.toString(),
          jenisPesan: jenisPesan,
          penerimaNama: penerimaNama,
        );
      } catch (_) {}

      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ── Test Koneksi ─────────────────────────────────────────────────────────
  static Future<bool> testKoneksi() async {
    try {
      const url = '$_watzapBase/send_message';

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'api_key': apiKey,
          'number_key': numberKey,
          'phone_no': '6282162122434',
          'message': 'test',
        }),
      ).timeout(const Duration(seconds: 15));

      print('Status Code: ${response.statusCode}');
      print('Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final statusCode = data['status'].toString();
        if (statusCode == '1002' || statusCode == '1003') return false;
        return true;
      }
      return false;
    } catch (e) {
      print('ERROR testKoneksi: $e');
      return false;
    }
  }

  static String pesanUjiCoba() {
    return 'Pesan Uji Coba SIMAPEL\n\n'
        'Halo! Ini adalah pesan uji coba dari sistem SIMAPEL PELINDO.\n\n'
        'Jika Anda menerima pesan ini, berarti integrasi WA Gateway berhasil!\n\n'
        'Pesan ini dikirim otomatis oleh sistem.';
  }

  static String pesanPendaftaran({
    required String nama,
    required String divisi,
    required String tanggal,
    String? noTelp,
    String? institusi,
  }) {
    if (templatePendaftaran.isNotEmpty) {
      return templatePendaftaran
          .replaceAll('{{nama}}', nama)
          .replaceAll('{{divisi}}', divisi)
          .replaceAll('{{tanggal}}', tanggal)
          .replaceAll('{{no_telp}}', (noTelp ?? '-'))
          .replaceAll('{{institusi}}', (institusi ?? '-'));
    }
    return 'Halo $nama,\n\n'
        'Pendaftaran magang Anda di PELINDO telah kami terima.\n\n'
        'Detail Pengajuan:\n'
        '- Nama: $nama\n'
        '- Divisi: $divisi\n'
        '- Tanggal: $tanggal\n\n'
        'Kami akan menghubungi Anda dalam 3-5 hari kerja.\n\n'
        'Terima kasih,\nTim SIMAPEL PELINDO';
  }

  static String pesanDiterima({
    required String nama,
    required String divisi,
    required String tanggalMulai,
    required String tanggalSelesai,
    String? noTelp,
    String? institusi,
  }) {
    if (templateDiterima.isNotEmpty) {
      return templateDiterima
          .replaceAll('{{nama}}', nama)
          .replaceAll('{{divisi}}', divisi)
          .replaceAll('{{tanggal_mulai}}', tanggalMulai)
          .replaceAll('{{tanggal_selesai}}', tanggalSelesai)
          .replaceAll('{{no_telp}}', (noTelp ?? '-'))
          .replaceAll('{{institusi}}', (institusi ?? '-'));
    }
    return 'Selamat $nama!\n\n'
        'Pengajuan magang Anda di PELINDO telah DITERIMA.\n\n'
        'Detail Magang:\n'
        '- Divisi: $divisi\n'
        '- Mulai: $tanggalMulai\n'
        '- Selesai: $tanggalSelesai\n\n'
        'Silakan hadir pada hari pertama.\n\n'
        'Salam,\nTim SIMAPEL PELINDO';
  }

  static String pesanDitolak({
    required String nama,
    required String divisi,
    String? noTelp,
    String? institusi,
  }) {
    if (templateDitolak.isNotEmpty) {
      return templateDitolak
          .replaceAll('{{nama}}', nama)
          .replaceAll('{{divisi}}', divisi)
          .replaceAll('{{no_telp}}', (noTelp ?? '-'))
          .replaceAll('{{institusi}}', (institusi ?? '-'));
    }
    return 'Halo $nama,\n\n'
        'Mohon maaf, pengajuan magang Anda untuk divisi $divisi '
        'belum dapat kami terima saat ini.\n\n'
        'Anda dapat mengajukan kembali pada periode berikutnya.\n\n'
        'Terima kasih,\nTim SIMAPEL PELINDO';
  }
}