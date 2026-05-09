import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class WaGatewayScreen extends StatefulWidget {
  const WaGatewayScreen({Key? key}) : super(key: key);

  @override
  State<WaGatewayScreen> createState() => _WaGatewayScreenState();
}

class _WaGatewayScreenState extends State<WaGatewayScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Controllers
  final _apiKeyController = TextEditingController();
  final _endpointController = TextEditingController();
  final _phoneController = TextEditingController();
  final _testPhoneController = TextEditingController();

  final _msgPendaftaranController = TextEditingController();
  final _msgDiterimaController = TextEditingController();
  final _msgDitolakController = TextEditingController();

  // State Variables
  bool _isConnected = false;
  bool _obscureApiKey = true;
  bool _obscureNumberKey = true;
  bool _isSaving = false;
  bool _isSavingTemplate = false;
  bool _isTesting = false;
  bool _isLoadingData = true;
  String _selectedTemplate = 'pendaftaran';

  // State Statistik (Realtime)
  int _totalTerkirim = 0;
  int _pesanBerhasil = 0;
  int _pesanGagal = 0;
  int _avgResponseTime = 0;

  // Colors
  static const Color primaryBlue = Color(0xFF0066B3);
  static const Color lightBlue = Color(0xFFE8F4FD);
  static const Color bgGrey = Color(0xFFF5F6FA);
  static const Color borderColor = Color(0xFFDDE3EE);
  static const Color textDark = Color(0xFF1E2B3C);
  static const Color textGrey = Color(0xFF6B7A8D);
  static const Color green = Color(0xFF16A34A);
  static const Color red = Color(0xFFDC2626);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadInitialData();
    _listenToStats(); // Menjalankan stream listener untuk statistik
  }

  @override
  void dispose() {
    _tabController.dispose();
    _apiKeyController.dispose();
    _phoneController.dispose();
    _endpointController.dispose();
    _testPhoneController.dispose();
    _msgPendaftaranController.dispose();
    _msgDiterimaController.dispose();
    _msgDitolakController.dispose();
    super.dispose();
  }

  // ===========================================================================
  // 1. BACKEND LOGIC: LOAD & STREAM DATA
  // ===========================================================================

  Future<void> _loadInitialData() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('wa_gateway')
          .get();
      if (doc.exists && doc.data() != null) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        setState(() {
          _apiKeyController.text = data['apiKey'] ?? '';
          _endpointController.text = data['endpointUrl'] ?? '';
          _phoneController.text = data['nomorPengirim'] ?? '';
          _testPhoneController.text = data['nomorUjicoba'] ?? '';

          if (data['templates'] != null) {
            _msgPendaftaranController.text =
                data['templates']['pendaftaran'] ?? '';
            _msgDiterimaController.text = data['templates']['diterima'] ?? '';
            _msgDitolakController.text = data['templates']['ditolak'] ?? '';
          }
          _isLoadingData = false;
        });
      }
    } catch (e) {
      debugPrint("Gagal load config: $e");
      setState(() => _isLoadingData = false);
    }
  }

  void _listenToStats() {
    FirebaseFirestore.instance
        .collection('pengaturan')
        .doc('wa_gateway')
        .snapshots()
        .listen((doc) {
      if (doc.exists && doc.data() != null && mounted) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        setState(() {
          _isConnected = data['isActive'] ?? false;
          if (data['statistik'] != null) {
            _totalTerkirim = data['statistik']['totalTerkirim'] ?? 0;
            _pesanBerhasil = data['statistik']['pesanBerhasil'] ?? 0;
            _pesanGagal = data['statistik']['pesanGagal'] ?? 0;
            _avgResponseTime = data['statistik']['avgResponseTime'] ?? 0;
          }
        });
      }
    });
  }

  // ===========================================================================
  // 2. BACKEND LOGIC: CRUD OPERATION
  // ===========================================================================

  Future<void> _handleSaveConfig() async {
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('wa_gateway')
          .set({
        'apiKey': _apiKeyController.text,
        'endpointUrl': _endpointController.text,
        'nomorPengirim': _phoneController.text,
      }, SetOptions(merge: true)); // Merge agar statistik tidak hilang

      if (mounted)
        _showSnack('Konfigurasi koneksi berhasil disimpan!', isSuccess: true);
    } catch (e) {
      if (mounted) _showSnack('Gagal menyimpan: $e', isSuccess: false);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleSaveTemplate() async {
    setState(() => _isSavingTemplate = true);
    try {
      await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('wa_gateway')
          .set({
        'templates': {
          'pendaftaran': _msgPendaftaranController.text,
          'diterima': _msgDiterimaController.text,
          'ditolak': _msgDitolakController.text,
        }
      }, SetOptions(merge: true));

      if (mounted)
        _showSnack('Semua template berhasil disimpan!', isSuccess: true);
    } catch (e) {
      if (mounted) _showSnack('Gagal menyimpan template: $e', isSuccess: false);
    } finally {
      if (mounted) setState(() => _isSavingTemplate = false);
    }
  }

  void _toggleGateway(bool val) async {
    // UI update instan agar tidak lag
    setState(() => _isConnected = val);
    try {
      await FirebaseFirestore.instance
          .collection('pengaturan')
          .doc('wa_gateway')
          .update({'isActive': val});
    } catch (e) {
      // Revert jika gagal
      setState(() => _isConnected = !val);
      _showSnack('Gagal mengubah status: $e');
    }
  }

  // ===========================================================================
  // 3. BACKEND LOGIC: SIMULASI UJI COBA (WATZAP API)
  // ===========================================================================

  Future<void> _handleTest() async {
    if (_testPhoneController.text.isEmpty || _endpointController.text.isEmpty) {
      _showSnack('Harap isi Endpoint URL dan Nomor Tujuan Uji Coba!');
      return;
    }

    setState(() => _isTesting = true);

    int startTime = DateTime.now().millisecondsSinceEpoch;
    bool success = false;
    String errorMsg = "-";

    try {
      // Pastikan user menyimpan endpoint URL: https://api.watzap.id/v1/send_message
      final endpoint = _endpointController.text;
      final apiKey = _apiKeyController.text;
      final numberKey = _phoneController.text;
      final targetPhone = _testPhoneController.text;

      // Ambil contoh pesan dari template pendaftaran untuk diuji coba
      String pesanUjiCoba = _msgPendaftaranController.text
          .replaceAll('{{nama}}', 'Admin (Test API)')
          .replaceAll('{{divisi}}', 'IT')
          .replaceAll('{{tanggal}}', 'Hari Ini');

      // =====================================================================
      // 🚀 TEMBAK KE API WATZAP SUNGGUHAN
      // =====================================================================
      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'api_key': apiKey,
          'number_key': numberKey,
          'phone_no': targetPhone, // Watzap WAJIB menggunakan key 'phone_no'
          'message': pesanUjiCoba,
        }),
      );

      int endTime = DateTime.now().millisecondsSinceEpoch;
      int responseTimeMs = endTime - startTime;

      // Evaluasi respon dari server Watzap
      if (response.statusCode == 200) {
        final resBody = jsonDecode(response.body);

        // Watzap membalas sukses dengan nilai "status" = "200" (String) atau 200 (int)
        if (resBody['status'] == '200' || resBody['status'] == 200) {
          success = true;
        } else {
          success = false;
          errorMsg = resBody['message'] ?? "Ditolak oleh server Watzap";
        }
      } else {
        success = false;
        errorMsg = "Error HTTP ${response.statusCode}: ${response.body}";
      }

      // =====================================================================
      // 💾 UPDATE STATISTIK & LOG KE FIREBASE
      // =====================================================================
      WriteBatch batch = FirebaseFirestore.instance.batch();

      // Buat log bukti pengiriman (Dokumen Baru di Koleksi wa_log)
      DocumentReference logRef =
          FirebaseFirestore.instance.collection('wa_log').doc();
      batch.set(logRef, {
        'dikirimPada': FieldValue.serverTimestamp(),
        'errorMessage': errorMsg,
        'jenisPesan': 'ujicoba',
        'penerimaNama': "Uji Coba Admin",
        'penerimaNomor': targetPhone,
        'responseTime': responseTimeMs,
        'status': success ? "berhasil" : "gagal"
      });

      // Update statistik dashboard
      DocumentReference gatewayRef =
          FirebaseFirestore.instance.collection('pengaturan').doc('wa_gateway');
      batch.update(gatewayRef, {
        'nomorUjicoba': targetPhone,
        'statistik.totalTerkirim': FieldValue.increment(1),
        'statistik.pesanBerhasil': FieldValue.increment(success ? 1 : 0),
        'statistik.pesanGagal': FieldValue.increment(success ? 0 : 1),
        'statistik.avgResponseTime': responseTimeMs,
      });

      await batch.commit();

      if (mounted) {
        _showSnack(
          success
              ? 'Uji Coba Berhasil! Cek WhatsApp Anda.'
              : 'Gagal mengirim: $errorMsg',
          isSuccess: success,
        );
      }
    } catch (e) {
      if (mounted) _showSnack('Terjadi kesalahan koneksi API Watzap: $e');
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  // ===========================================================================
  // 4. UI BUILDING
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return const Scaffold(
          backgroundColor: bgGrey,
          body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: bgGrey,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(),
          _buildTabBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildKonfigurasiTab(),
                _buildEditorPesanTab(),
                // _buildHistoryTab(), // REMOVE: _buildHistoryTab is not implemented
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageHeader() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding:
          EdgeInsets.fromLTRB(isMobile ? 16 : 28, 16, isMobile ? 16 : 28, 14),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: lightBlue,
                            borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.chat,
                            color: Color(0xFF25D366), size: 20)),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('WA Gateway API',
                                style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: textDark)),
                            Text('Pengaturan > WA Gateway API',
                                style:
                                    TextStyle(fontSize: 11, color: textGrey)),
                          ]),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildStatusBadge(),
              ],
            )
          : Row(
              children: [
                Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: lightBlue,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.chat,
                        color: Color(0xFF25D366), size: 24)),
                const SizedBox(width: 14),
                const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('WA Gateway API',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: textDark)),
                      SizedBox(height: 2),
                      Text('Pengaturan > WA Gateway API',
                          style: TextStyle(fontSize: 12, color: textGrey)),
                    ]),
                const Spacer(),
                // Tombol cek status
                // REMOVE: _isCheckingStatus and _handleCekStatus (not implemented)
                const SizedBox(width: 12),
                _buildStatusBadge(),
              ],
            ),
    );
  }

  Widget _buildStatusBadge() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: _isConnected ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: _isConnected
                ? const Color(0xFF86EFAC)
                : const Color(0xFFFCA5A5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: _isConnected ? green : red)),
          const SizedBox(width: 8),
          Text(_isConnected ? 'API Aktif' : 'API Tidak Aktif',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _isConnected ? green : red)),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            labelColor: primaryBlue,
            unselectedLabelColor: textGrey,
            indicatorColor: primaryBlue,
            indicatorWeight: 3,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            unselectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w400, fontSize: 14),
            tabs: const [
              Tab(text: 'Konfigurasi API'),
              Tab(text: 'Editor Pesan')
            ],
          ),
          const Divider(height: 1, thickness: 1, color: borderColor),
        ],
      ),
    );
  }

  Widget _buildKonfigurasiTab() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: isMobile
          ? Column(
              children: [
                _buildCard(
                    title: 'Konfigurasi Koneksi',
                    icon: Icons.settings_ethernet,
                    child: _buildKonfigurasiForm()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Status Koneksi',
                    icon: Icons.monitor_heart,
                    child: _buildStatusKoneksi()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Uji Koneksi',
                    icon: Icons.wifi_tethering,
                    child: _buildTestKoneksi()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Panduan Integrasi',
                    icon: Icons.info_outline,
                    child: _buildPanduan()),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(children: [
                    _buildCard(
                        title: 'Konfigurasi Koneksi',
                        icon: Icons.settings_ethernet,
                        child: _buildKonfigurasiForm()),
                    const SizedBox(height: 20),
                    _buildCard(
                        title: 'Uji Koneksi',
                        icon: Icons.wifi_tethering,
                        child: _buildTestKoneksi()),
                  ]),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: Column(children: [
                    _buildCard(
                        title: 'Status Koneksi',
                        icon: Icons.monitor_heart,
                        child: _buildStatusKoneksi()),
                    const SizedBox(height: 20),
                    _buildCard(
                        title: 'Panduan Integrasi',
                        icon: Icons.info_outline,
                        child: _buildPanduan()),
                  ]),
                ),
              ],
            ),
    );
  }

  Widget _buildKonfigurasiForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Info Watzap
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF86EFAC)),
          ),
          child: Row(
            children: const [
              Icon(Icons.info_outline, color: green, size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Menggunakan Watzap API. Pastikan nomor WA sudah aktif di dashboard watzap.id',
                  style: TextStyle(fontSize: 11, color: green),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // API Key
        _buildLabel('API Key (Watzap)'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _apiKeyController,
          obscureText: _obscureApiKey,
          style: const TextStyle(
              fontSize: 13, color: textDark, fontFamily: 'monospace'),
          decoration: _inputDeco('Masukkan API Key').copyWith(
            prefixIcon: const Icon(Icons.key, size: 18, color: textGrey),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                      _obscureApiKey ? Icons.visibility_off : Icons.visibility,
                      size: 18,
                      color: textGrey),
                  onPressed: () =>
                      setState(() => _obscureApiKey = !_obscureApiKey),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18, color: textGrey),
                  onPressed: () {
                    Clipboard.setData(
                        ClipboardData(text: _apiKeyController.text));
                    _showSnack('API Key disalin!', isSuccess: true);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Number Key (REMOVED: _numberKeyController, already handled by _phoneController below)

        // Endpoint URL
        _buildLabel('Endpoint URL'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _endpointController,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration: _inputDeco('https://api.watzap.id/v1/send_message')
              .copyWith(
                  prefixIcon:
                      const Icon(Icons.link, size: 18, color: textGrey)),
        ),
        const SizedBox(height: 16),
        _buildLabel('Nomor WhatsApp Pengirim / Number Key'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _phoneController,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration: _inputDeco('Masukkan Number Key Anda').copyWith(
            prefixIcon: const Icon(Icons.phone, size: 18, color: textGrey),
            helperText: 'Masukkan Number Key dari dashboard Watzap',
            helperStyle: const TextStyle(fontSize: 11, color: textGrey),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              height: 46,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _handleSaveConfig,
                style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save, size: 18),
                label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Konfigurasi',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTestKoneksi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Kirim pesan uji coba untuk memverifikasi koneksi API Anda:',
            style: TextStyle(fontSize: 13, color: textGrey)),
        const SizedBox(height: 14),
        TextFormField(
          controller: _testPhoneController,
          keyboardType: TextInputType.phone,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration:
              _inputDeco('Nomor tujuan uji coba (cth: 0812xxx atau 6281xxx)')
                  .copyWith(
                      prefixIcon: const Icon(Icons.send_to_mobile,
                          size: 18, color: textGrey)),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton.icon(
            onPressed: _isTesting ? null : _handleTest,
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            icon: _isTesting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.chat, size: 18),
            label: Text(_isTesting ? 'Mengirim...' : 'Kirim Pesan Uji Coba',
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusKoneksi() {
    return Column(
      children: [
        // Status utama
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _isConnected
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: _isConnected
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFFFCA5A5)),
          ),
          child: Row(
            children: [
              Icon(_isConnected ? Icons.check_circle : Icons.cancel,
                  color: _isConnected ? green : red, size: 32),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_isConnected ? 'API Aktif' : 'API Tidak Aktif',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _isConnected ? green : red)),
                  const Text('Terhubung secara Live dengan Database',
                      style: TextStyle(fontSize: 11, color: textGrey)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Aktifkan Gateway',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: textDark)),
            Switch(
                value: _isConnected,
                activeColor: primaryBlue,
                onChanged: _toggleGateway),
          ],
        ),
        const Divider(color: borderColor),
        const SizedBox(height: 8),
        _buildStatRow(
            Icons.send, 'Total Pesan Terkirim', _totalTerkirim.toString()),
        const SizedBox(height: 10),
        _buildStatRow(Icons.check_circle_outline, 'Pesan Berhasil',
            _pesanBerhasil.toString()),
        const SizedBox(height: 10),
        _buildStatRow(
            Icons.error_outline, 'Pesan Gagal', _pesanGagal.toString(),
            isError: true),
        const SizedBox(height: 10),
        _buildStatRow(
            Icons.speed, 'Avg. Response Time', '${_avgResponseTime}ms'),
      ],
    );
  }

  Widget _buildStatRow(IconData icon, String label, String value,
      {bool isError = false}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: isError ? red : primaryBlue),
        const SizedBox(width: 8),
        Expanded(
            child: Text(label,
                style: const TextStyle(fontSize: 12, color: textGrey))),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isError ? red : textDark)),
      ],
    );
  }

  Widget _buildPanduan() {
    final steps = [
      'Daftarkan akun di provider WA Gateway',
      'Salin API Key dari dashboard provider',
      'Isi Endpoint URL sesuai dokumentasi',
      'Uji koneksi menggunakan tombol Kirim Uji Coba',
      'Aktifkan gateway untuk mulai broadcast',
    ];
    return Column(
      children: List.generate(steps.length, (i) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                      color: primaryBlue, shape: BoxShape.circle),
                  child: Center(
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)))),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(steps[i],
                      style: const TextStyle(
                          fontSize: 12, color: textGrey, height: 1.5))),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildEditorPesanTab() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: isMobile
          ? Column(
              children: [
                _buildCard(
                    title: 'Template Pesan',
                    icon: Icons.list_alt,
                    child: _buildTemplateList()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Edit Pesan',
                    icon: Icons.edit_note,
                    child: _buildMessageEditor()),
                const SizedBox(height: 16),
                _buildCard(
                    title: 'Variabel Tersedia',
                    icon: Icons.data_object,
                    child: _buildVariableChips()),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    flex: 2,
                    child: _buildCard(
                        title: 'Template Pesan',
                        icon: Icons.list_alt,
                        child: _buildTemplateList())),
                const SizedBox(width: 20),
                Expanded(
                  flex: 4,
                  child: Column(children: [
                    _buildCard(
                        title: 'Edit Pesan',
                        icon: Icons.edit_note,
                        child: _buildMessageEditor()),
                    const SizedBox(height: 20),
                    _buildCard(
                        title: 'Variabel Tersedia (klik untuk salin)',
                        icon: Icons.data_object,
                        child: _buildVariableChips()),
                  ]),
                ),
              ],
            ),
    );
  }

  Widget _buildTemplateList() {
    final templates = [
      {
        'key': 'pendaftaran',
        'label': 'Konfirmasi Pendaftaran',
        'icon': Icons.assignment,
        'color': primaryBlue
      },
      {
        'key': 'diterima',
        'label': 'Pengajuan Diterima',
        'icon': Icons.check_circle,
        'color': green
      },
      {
        'key': 'ditolak',
        'label': 'Pengajuan Ditolak',
        'icon': Icons.cancel,
        'color': red
      },
    ];

    return Column(
      children: templates.map((t) {
        final isSelected = _selectedTemplate == t['key'];
        return GestureDetector(
          onTap: () => setState(() => _selectedTemplate = t['key'] as String),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: isSelected ? lightBlue : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: isSelected ? primaryBlue : borderColor,
                    width: isSelected ? 2 : 1)),
            child: Row(
              children: [
                Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: (t['color'] as Color).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8)),
                    child: Icon(t['icon'] as IconData,
                        color: t['color'] as Color, size: 18)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(t['label'] as String,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? primaryBlue : textDark))),
                if (isSelected)
                  const Icon(Icons.chevron_right, color: primaryBlue, size: 18),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMessageEditor() {
    TextEditingController activeController;
    String templateName;
    Color templateColor;
    String templateKey;

    switch (_selectedTemplate) {
      case 'diterima':
        activeController = _msgDiterimaController;
        templateName = 'Pengajuan Diterima';
        templateColor = green;
        templateKey = 'diterima';
        break;
      case 'ditolak':
        activeController = _msgDitolakController;
        templateName = 'Pengajuan Ditolak';
        templateColor = red;
        templateKey = 'ditolak';
        break;
      default:
        activeController = _msgPendaftaranController;
        templateName = 'Konfirmasi Pendaftaran';
        templateColor = primaryBlue;
        templateKey = 'pendaftaran';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: templateColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: templateColor.withOpacity(0.3))),
          child: Row(
            children: [
              Icon(Icons.edit, color: templateColor, size: 16),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Mengedit: $templateName',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: templateColor))),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: activeController,
          maxLines: 12,
          style: const TextStyle(fontSize: 13.5, color: textDark, height: 1.6),
          decoration: InputDecoration(
            hintText: 'Tulis isi pesan di sini...',
            hintStyle: const TextStyle(color: textGrey, fontSize: 13),
            filled: true,
            fillColor: const Color(0xFFFAFBFC),
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: activeController,
            builder: (_, value, __) => Text('${value.text.length} karakter',
                style: const TextStyle(fontSize: 11, color: textGrey)),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              height: 44,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSavingTemplate ? null : _handleSaveTemplate,
                style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                icon: _isSavingTemplate
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save, size: 16),
                label: Text(
                    _isSavingTemplate
                        ? 'Menyimpan...'
                        : 'Simpan Semua Template',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                onPressed: () => _showPreviewDialog(activeController.text),
                style: OutlinedButton.styleFrom(
                    foregroundColor: primaryBlue,
                    side: const BorderSide(color: primaryBlue),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                icon: const Icon(Icons.preview, size: 16),
                label: const Text('Preview Pesan',
                    style:
                        TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVariableChips() {
    final vars = [
      ['{{nama}}', 'Nama peserta magang'],
      ['{{divisi}}', 'Divisi magang'],
      ['{{tanggal}}', 'Tanggal pengajuan'],
      ['{{tanggal_mulai}}', 'Tanggal mulai magang'],
      ['{{tanggal_selesai}}', 'Tanggal selesai magang'],
      ['{{no_telp}}', 'Nomor telepon'],
      ['{{institusi}}', 'Institusi pendidikan'],
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: vars.map((v) {
        return Tooltip(
          message: v[1],
          child: ActionChip(
            label: Text(v[0],
                style: const TextStyle(
                    fontSize: 12,
                    color: primaryBlue,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600)),
            backgroundColor: lightBlue,
            side: const BorderSide(color: Color(0xFFBFDBFE)),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: v[0]));
              _showSnack('"${v[0]}" disalin!', isSuccess: true);
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCard(
      {required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2))
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: primaryBlue, size: 18),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: textDark))
          ]),
          const SizedBox(height: 4),
          const Divider(color: borderColor),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text,
        style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: textDark));
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textGrey, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFFAFBFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
    );
  }

  void _showSnack(String msg, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isSuccess ? const Color(0xFF16A34A) : const Color(0xFF0066B3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showPreviewDialog(String message) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: isMobile ? double.infinity : 380,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [
                Icon(Icons.chat, color: Color(0xFF25D366), size: 24),
                SizedBox(width: 10),
                Text('Preview Pesan WA',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textDark))
              ]),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16))),
                child: Text(
                  message
                      .replaceAll('{{nama}}', 'Budi Santoso')
                      .replaceAll('{{divisi}}', 'IT')
                      .replaceAll('{{tanggal}}', '09-02-2026')
                      .replaceAll('{{tanggal_mulai}}', '01-03-2026')
                      .replaceAll('{{tanggal_selesai}}', '31-05-2026')
                      .replaceAll('{{institusi}}', 'Universitas Indonesia')
                      .replaceAll('{{no_telp}}', '08123456789'),
                  style: const TextStyle(
                      fontSize: 13, color: textDark, height: 1.6),
                ),
              ),
              const SizedBox(height: 8),
              const Text('* Variabel diganti dengan contoh data',
                  style: TextStyle(fontSize: 11, color: textGrey)),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8))),
                    child: const Text('Tutup')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
