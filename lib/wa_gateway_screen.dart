import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/wa_service.dart';

class WaGatewayScreen extends StatefulWidget {
  const WaGatewayScreen({Key? key}) : super(key: key);

  @override
  State<WaGatewayScreen> createState() => _WaGatewayScreenState();
}

class _WaGatewayScreenState extends State<WaGatewayScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Konfigurasi — default dari WaService
  final _apiKeyController = TextEditingController(text: WaService.apiKey);
  final _numberKeyController = TextEditingController(text: WaService.numberKey);
  final _endpointController = TextEditingController(text: WaService.endpointUrl);
  final _testPhoneController = TextEditingController(text: '628xxxxxxxxxx');

  // Template pesan
  final _msgPendaftaranController = TextEditingController(
      text:
          'Halo *{{nama}}*, pendaftaran magang Anda di *PELINDO* telah kami terima.\n\n'
          '📋 *Detail Pengajuan:*\n'
          '• Nama: {{nama}}\n'
          '• Divisi: {{divisi}}\n'
          '• Tanggal: {{tanggal}}\n\n'
          'Kami akan menghubungi Anda dalam *3-5 hari kerja*.\n\n'
          'Terima kasih,\n*Tim SIMAPEL PELINDO* ✅');

  final _msgDiterimaController = TextEditingController(
      text:
          'Selamat *{{nama}}*! 🎉\n\n'
          'Pengajuan magang Anda di *PELINDO* telah *DITERIMA*.\n\n'
          '📋 *Detail Magang:*\n'
          '• Divisi: {{divisi}}\n'
          '• Mulai: {{tanggal_mulai}}\n'
          '• Selesai: {{tanggal_selesai}}\n\n'
          'Silakan hadir pada hari pertama dengan membawa dokumen yang diperlukan.\n\n'
          'Salam,\n*Tim SIMAPEL PELINDO* ✅');

  final _msgDitolakController = TextEditingController(
      text:
          'Halo *{{nama}}*,\n\n'
          'Mohon maaf, pengajuan magang Anda untuk divisi *{{divisi}}* '
          'belum dapat kami terima saat ini.\n\n'
          'Anda dapat mengajukan kembali pada periode berikutnya.\n\n'
          'Terima kasih atas minat Anda,\n*Tim SIMAPEL PELINDO*');

  bool _isConnected = false;
  bool _obscureApiKey = true;
  bool _obscureNumberKey = true;
  bool _isSaving = false;
  bool _isTesting = false;
  bool _isCheckingStatus = false;
  String _selectedTemplate = 'pendaftaran';

  // Statistik (akan diupdate dari API)
  int _totalTerkirim = 0;
  int _totalBerhasil = 0;
  int _totalGagal = 0;
  String _lastChecked = '-';

  // History pengiriman
  List<Map<String, dynamic>> _historyList = [];
  bool _isLoadingHistory = false;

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
    _tabController = TabController(length: 3, vsync: this);
    _loadKonfigurasi();
    _loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _apiKeyController.dispose();
    _numberKeyController.dispose();
    _endpointController.dispose();
    _testPhoneController.dispose();
    _msgPendaftaranController.dispose();
    _msgDiterimaController.dispose();
    _msgDitolakController.dispose();
    super.dispose();
  }

  // ── Load konfigurasi tersimpan ───────────────────────────────────────────
  void _loadKonfigurasi() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      final savedApiKey = prefs.getString('wa_api_key') ?? WaService.apiKey;
      final savedNumberKey = prefs.getString('wa_number_key') ?? WaService.numberKey;
      final savedEndpoint = prefs.getString('wa_endpoint') ?? WaService.endpointUrl;
      final savedMsgPendaftaran = prefs.getString('wa_msg_pendaftaran');
      final savedMsgDiterima = prefs.getString('wa_msg_diterima');
      final savedMsgDitolak = prefs.getString('wa_msg_ditolak');

      _apiKeyController.text = savedApiKey;
      _numberKeyController.text = savedNumberKey;
      _endpointController.text = savedEndpoint;

      if (savedMsgPendaftaran != null) {
        _msgPendaftaranController.text = savedMsgPendaftaran;
      }
      if (savedMsgDiterima != null) {
        _msgDiterimaController.text = savedMsgDiterima;
      }
      if (savedMsgDitolak != null) {
        _msgDitolakController.text = savedMsgDitolak;
      }

      // Sync ke WaService
      WaService.apiKey = savedApiKey;
      WaService.numberKey = savedNumberKey;
      WaService.endpointUrl = savedEndpoint;

      // Load statistik
      _totalTerkirim = prefs.getInt('wa_stat_terkirim') ?? 0;
      _totalBerhasil = prefs.getInt('wa_stat_berhasil') ?? 0;
      _totalGagal = prefs.getInt('wa_stat_gagal') ?? 0;
      _lastChecked = prefs.getString('wa_last_checked') ?? '-';
      _isConnected = prefs.getBool('wa_is_connected') ?? false;
    });
  }

  // ── Simpan konfigurasi ───────────────────────────────────────────────────
  void _handleSave() async {
    if (_apiKeyController.text.trim().isEmpty) {
      _showSnack('API Key tidak boleh kosong!');
      return;
    }
    if (_numberKeyController.text.trim().isEmpty) {
      _showSnack('Number Key tidak boleh kosong!');
      return;
    }

    setState(() => _isSaving = true);

    // Update WaService
    WaService.apiKey = _apiKeyController.text.trim();
    WaService.numberKey = _numberKeyController.text.trim();
    WaService.endpointUrl = _endpointController.text.trim();

    // Simpan ke SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wa_api_key', WaService.apiKey);
    await prefs.setString('wa_number_key', WaService.numberKey);
    await prefs.setString('wa_endpoint', WaService.endpointUrl);

    setState(() => _isSaving = false);
    _showSnack('Konfigurasi berhasil disimpan!', isSuccess: true);
  }

  // ── Simpan template pesan ────────────────────────────────────────────────
  void _handleSaveTemplate(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wa_msg_$key', value);

    // Update WaService templates
    switch (key) {
      case 'pendaftaran':
        WaService.templatePendaftaran = value;
        break;
      case 'diterima':
        WaService.templateDiterima = value;
        break;
      case 'ditolak':
        WaService.templateDitolak = value;
        break;
    }

    _showSnack('Template berhasil disimpan!', isSuccess: true);
  }

  // ── Cek status koneksi ───────────────────────────────────────────────────
  void _handleCekStatus() async {
    setState(() => _isCheckingStatus = true);

    final berhasil = await WaService.testKoneksi();
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('wa_is_connected', berhasil);
    await prefs.setString('wa_last_checked', timeStr);

    setState(() {
      _isConnected = berhasil;
      _lastChecked = timeStr;
      _isCheckingStatus = false;
    });

    _showSnack(
      berhasil ? '✅ API aktif dan terhubung!' : '❌ Koneksi gagal. Periksa API Key & Number Key.',
      isSuccess: berhasil,
    );
  }

  // ── Kirim pesan uji coba ─────────────────────────────────────────────────
  void _handleTest() async {
    final nomor = _testPhoneController.text.trim();
    if (nomor.isEmpty || nomor == '628xxxxxxxxxx') {
      _showSnack('Masukkan nomor tujuan uji coba terlebih dahulu!');
      return;
    }
    if (WaService.apiKey.isEmpty || WaService.apiKey == 'V3ELWOCBWBWHDEMX' &&
        _apiKeyController.text == 'wa-api-key-xxxxxxxxxxxxxxxxxxxxxxxx') {
      _showSnack('Simpan konfigurasi API terlebih dahulu!');
      return;
    }

    setState(() => _isTesting = true);

    final hasil = await WaService.kirimPesan(
      nomorTujuan: nomor,
      pesan: WaService.pesanUjiCoba(),
    );

    // Update statistik
    final prefs = await SharedPreferences.getInstance();
    if (hasil['success']) {
      _totalTerkirim++;
      _totalBerhasil++;
    } else {
      _totalTerkirim++;
      _totalGagal++;
    }
    await prefs.setInt('wa_stat_terkirim', _totalTerkirim);
    await prefs.setInt('wa_stat_berhasil', _totalBerhasil);
    await prefs.setInt('wa_stat_gagal', _totalGagal);

    setState(() {
      _isTesting = false;
      _isConnected = hasil['success'];
    });

    _showSnack(
      hasil['success']
          ? '✅ Pesan uji berhasil dikirim ke $nomor!'
          : '❌ ${hasil['message']}',
      isSuccess: hasil['success'],
    );
  }

  void _loadHistory() async {
  setState(() => _isLoadingHistory = true);
  try {
    final data = await WaService.getHistory();
    setState(() {
      // Cast eksplisit agar Flutter Web tidak error
      _historyList = data
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      _isLoadingHistory = false;
    });
  } catch (e) {
    print('ERROR _loadHistory: $e');
    setState(() {
      _historyList = [];
      _isLoadingHistory = false;
    });
  }
}

  @override
  Widget build(BuildContext context) {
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
                _buildHistoryTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Page Header ──────────────────────────────────────────────────────────
  Widget _buildPageHeader() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
          isMobile ? 16 : 28, 16, isMobile ? 16 : 28, 14),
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.chat,
                          color: Color(0xFF25D366), size: 20),
                    ),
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
                              style: TextStyle(
                                  fontSize: 11, color: textGrey)),
                        ],
                      ),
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
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.chat,
                      color: Color(0xFF25D366), size: 24),
                ),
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
                  ],
                ),
                const Spacer(),
                // Tombol cek status
                if (_isCheckingStatus)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: primaryBlue),
                  )
                else
                  TextButton.icon(
                    onPressed: _handleCekStatus,
                    icon: const Icon(Icons.refresh,
                        size: 16, color: primaryBlue),
                    label: const Text('Cek Status',
                        style:
                            TextStyle(fontSize: 13, color: primaryBlue)),
                  ),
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
        color: _isConnected
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isConnected
              ? const Color(0xFF86EFAC)
              : const Color(0xFFFCA5A5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isConnected ? green : red,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _isConnected ? 'API Aktif' : 'API Tidak Aktif',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _isConnected ? green : red,
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab Bar ──────────────────────────────────────────────────────────────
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
            labelStyle: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 14),
            unselectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w400, fontSize: 14),
            tabs: const [
              Tab(text: 'Konfigurasi API'),
              Tab(text: 'Editor Pesan'),
              Tab(text: 'History Pengiriman'),
            ],
          ),
          const Divider(height: 1, thickness: 1, color: borderColor),
        ],
      ),
    );
  }

  // ── Tab 1: Konfigurasi ───────────────────────────────────────────────────
  Widget _buildKonfigurasiTab() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: isMobile
          ? Column(
              children: [
                _buildCard(
                    title: 'Konfigurasi Koneksi Watzap',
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
                  child: Column(
                    children: [
                      _buildCard(
                          title: 'Konfigurasi Koneksi Watzap',
                          icon: Icons.settings_ethernet,
                          child: _buildKonfigurasiForm()),
                      const SizedBox(height: 20),
                      _buildCard(
                          title: 'Uji Koneksi',
                          icon: Icons.wifi_tethering,
                          child: _buildTestKoneksi()),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      _buildCard(
                          title: 'Status Koneksi',
                          icon: Icons.monitor_heart,
                          child: _buildStatusKoneksi()),
                      const SizedBox(height: 20),
                      _buildCard(
                          title: 'Panduan Integrasi',
                          icon: Icons.info_outline,
                          child: _buildPanduan()),
                    ],
                  ),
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
          decoration: _inputDeco('Masukkan API Key dari Watzap').copyWith(
            prefixIcon: const Icon(Icons.key, size: 18, color: textGrey),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    _obscureApiKey
                        ? Icons.visibility_off
                        : Icons.visibility,
                    size: 18,
                    color: textGrey,
                  ),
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

        // Number Key
        _buildLabel('Number Key (Device Key Watzap)'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _numberKeyController,
          obscureText: _obscureNumberKey,
          style: const TextStyle(
              fontSize: 13, color: textDark, fontFamily: 'monospace'),
          decoration:
              _inputDeco('Masukkan Number Key dari Watzap').copyWith(
            prefixIcon:
                const Icon(Icons.phone_android, size: 18, color: textGrey),
            helperText:
                'Didapat dari menu "Device" di dashboard watzap.id',
            helperStyle: const TextStyle(fontSize: 11, color: textGrey),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    _obscureNumberKey
                        ? Icons.visibility_off
                        : Icons.visibility,
                    size: 18,
                    color: textGrey,
                  ),
                  onPressed: () => setState(
                      () => _obscureNumberKey = !_obscureNumberKey),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18, color: textGrey),
                  onPressed: () {
                    Clipboard.setData(
                        ClipboardData(text: _numberKeyController.text));
                    _showSnack('Number Key disalin!', isSuccess: true);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Endpoint URL
        _buildLabel('Endpoint URL'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _endpointController,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration:
              _inputDeco('https://api.watzap.id/v1').copyWith(
            prefixIcon:
                const Icon(Icons.link, size: 18, color: textGrey),
          ),
        ),
        const SizedBox(height: 24),

        // Tombol Simpan
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _handleSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save, size: 18),
            label: Text(
              _isSaving ? 'Menyimpan...' : 'Simpan Konfigurasi',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _apiKeyController.text = WaService.apiKey;
                _numberKeyController.text = WaService.numberKey;
                _endpointController.text = WaService.endpointUrl;
              });
              _showSnack('Konfigurasi direset ke default');
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: textGrey,
              side: const BorderSide(color: borderColor),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('Reset ke Default',
                style: TextStyle(fontWeight: FontWeight.w500)),
          ),
        ),
      ],
    );
  }

  Widget _buildTestKoneksi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kirim pesan uji coba untuk memverifikasi koneksi API Watzap Anda:',
          style: TextStyle(fontSize: 13, color: textGrey),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _testPhoneController,
          keyboardType: TextInputType.phone,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration: _inputDeco('Contoh: 628123456789').copyWith(
            prefixIcon: const Icon(Icons.send_to_mobile,
                size: 18, color: textGrey),
            helperText: 'Format: 628xxx (tanpa + atau 0)',
            helperStyle: const TextStyle(fontSize: 11, color: textGrey),
          ),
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
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: _isTesting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.chat, size: 18),
            label: Text(
              _isTesting ? 'Mengirim...' : 'Kirim Pesan Uji Coba',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 14),
            ),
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
                  : const Color(0xFFFCA5A5),
            ),
          ),
          child: Row(
            children: [
              Icon(
                _isConnected ? Icons.check_circle : Icons.cancel,
                color: _isConnected ? green : red,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isConnected ? 'API Aktif' : 'API Tidak Aktif',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _isConnected ? green : red,
                      ),
                    ),
                    Text(
                      _lastChecked == '-'
                          ? 'Belum pernah dicek'
                          : 'Terakhir dicek: $_lastChecked',
                      style:
                          const TextStyle(fontSize: 11, color: textGrey),
                    ),
                  ],
                ),
              ),
              // Tombol refresh kecil
              IconButton(
                icon: _isCheckingStatus
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: primaryBlue))
                    : const Icon(Icons.refresh,
                        color: primaryBlue, size: 20),
                onPressed: _isCheckingStatus ? null : _handleCekStatus,
                tooltip: 'Cek ulang status',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Divider(color: borderColor),
        const SizedBox(height: 8),

        // Statistik real
        _buildStatRow(
            Icons.send, 'Total Pesan Dikirim', '$_totalTerkirim'),
        const SizedBox(height: 10),
        _buildStatRow(Icons.check_circle_outline, 'Pesan Berhasil',
            '$_totalBerhasil'),
        const SizedBox(height: 10),
        _buildStatRow(Icons.error_outline, 'Pesan Gagal', '$_totalGagal',
            isError: _totalGagal > 0),
        const SizedBox(height: 14),

        // Reset statistik
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setInt('wa_stat_terkirim', 0);
              await prefs.setInt('wa_stat_berhasil', 0);
              await prefs.setInt('wa_stat_gagal', 0);
              setState(() {
                _totalTerkirim = 0;
                _totalBerhasil = 0;
                _totalGagal = 0;
              });
              _showSnack('Statistik direset');
            },
            icon: const Icon(Icons.delete_outline, size: 14, color: textGrey),
            label: const Text('Reset Statistik',
                style: TextStyle(fontSize: 12, color: textGrey)),
          ),
        ),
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
              style: const TextStyle(fontSize: 12, color: textGrey)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isError ? red : textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildPanduan() {
    final steps = [
      'Daftar akun di watzap.id',
      'Hubungkan nomor WA di menu "Device" (scan QR)',
      'Salin API Key dari menu "API Key"',
      'Salin Number Key dari menu "Device"',
      'Isi form konfigurasi lalu klik Simpan',
      'Klik "Cek Status" untuk verifikasi koneksi',
      'Uji coba kirim pesan ke nomor Anda sendiri',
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
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(steps[i],
                    style: const TextStyle(
                        fontSize: 12, color: textGrey, height: 1.5)),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ── Tab 2: Editor Pesan ──────────────────────────────────────────────────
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
                    title: 'Variabel Tersedia (klik untuk salin)',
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
                      child: _buildTemplateList()),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      _buildCard(
                          title: 'Edit Pesan',
                          icon: Icons.edit_note,
                          child: _buildMessageEditor()),
                      const SizedBox(height: 20),
                      _buildCard(
                          title: 'Variabel Tersedia (klik untuk salin)',
                          icon: Icons.data_object,
                          child: _buildVariableChips()),
                    ],
                  ),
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
        'color': primaryBlue,
        'desc': 'Dikirim saat pendaftaran diterima sistem',
      },
      {
        'key': 'diterima',
        'label': 'Pengajuan Diterima',
        'icon': Icons.check_circle,
        'color': green,
        'desc': 'Dikirim saat admin menerima pengajuan',
      },
      {
        'key': 'ditolak',
        'label': 'Pengajuan Ditolak',
        'icon': Icons.cancel,
        'color': red,
        'desc': 'Dikirim saat admin menolak pengajuan',
      },
    ];

    return Column(
      children: templates.map((t) {
        final isSelected = _selectedTemplate == t['key'];
        return GestureDetector(
          onTap: () =>
              setState(() => _selectedTemplate = t['key'] as String),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isSelected ? lightBlue : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? primaryBlue : borderColor,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (t['color'] as Color).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(t['icon'] as IconData,
                      color: t['color'] as Color, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t['label'] as String,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isSelected ? primaryBlue : textDark,
                        ),
                      ),
                      Text(
                        t['desc'] as String,
                        style: const TextStyle(
                            fontSize: 10, color: textGrey),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.chevron_right,
                      color: primaryBlue, size: 18),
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
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: templateColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: templateColor.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.edit, color: templateColor, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mengedit: $templateName',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: templateColor),
                ),
              ),
              // Info format WA
              Tooltip(
                message:
                    'Gunakan *teks* untuk bold, _teks_ untuk italic',
                child: Icon(Icons.help_outline,
                    color: templateColor, size: 16),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: activeController,
          maxLines: 12,
          style: const TextStyle(
              fontSize: 13.5, color: textDark, height: 1.6),
          decoration: InputDecoration(
            hintText: 'Tulis isi pesan di sini...',
            hintStyle:
                const TextStyle(color: textGrey, fontSize: 13),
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
                borderSide:
                    const BorderSide(color: primaryBlue, width: 1.5)),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: activeController,
            builder: (_, value, __) => Text(
              '${value.text.length} karakter',
              style: const TextStyle(fontSize: 11, color: textGrey),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () => _handleSaveTemplate(
                      templateKey, activeController.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.save, size: 16),
                  label: const Text('Simpan Template',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                onPressed: () =>
                    _showPreviewDialog(activeController.text),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryBlue,
                  side: const BorderSide(color: primaryBlue),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.preview, size: 16),
                label: const Text('Preview',
                    style: TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 13)),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gunakan variabel berikut di template pesan. Klik untuk salin:',
          style: TextStyle(fontSize: 12, color: textGrey),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: vars.map((v) {
            return Tooltip(
              message: v[1],
              child: ActionChip(
                label: Text(
                  v[0],
                  style: const TextStyle(
                      fontSize: 12,
                      color: primaryBlue,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600),
                ),
                backgroundColor: lightBlue,
                side: const BorderSide(color: Color(0xFFBFDBFE)),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: v[0]));
                  _showSnack('"${v[0]}" disalin!', isSuccess: true);
                },
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFCD34D)),
          ),
          child: Row(
            children: const [
              Icon(Icons.tips_and_updates,
                  color: Color(0xFFD97706), size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Format WA: *teks* = tebal, _teks_ = miring, ~teks~ = coret',
                  style: TextStyle(
                      fontSize: 11, color: Color(0xFF92400E)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

// ── Tab 3 : History Tab ───────────────────────────────────────────────────────
Widget _buildHistoryTab() {
  final isMobile = MediaQuery.of(context).size.width < 600;
  return Column(
    children: [
      // Header bar
      Container(
        color: Colors.white,
        padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16 : 24, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.history, color: primaryBlue, size: 18),
            const SizedBox(width: 8),
            Text(
              'Total: ${_historyList.length} pesan',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textDark),
            ),
            const Spacer(),
            // Tombol refresh
            IconButton(
              icon: _isLoadingHistory
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: primaryBlue))
                  : const Icon(Icons.refresh, color: primaryBlue, size: 20),
              onPressed: _isLoadingHistory ? null : _loadHistory,
              tooltip: 'Refresh',
            ),
            // Tombol hapus semua
            if (_historyList.isNotEmpty)
              TextButton.icon(
                onPressed: () => _konfirmasiHapusHistory(),
                icon: const Icon(Icons.delete_outline,
                    size: 16, color: Colors.red),
                label: const Text('Hapus Semua',
                    style: TextStyle(fontSize: 12, color: Colors.red)),
              ),
          ],
        ),
      ),
      const Divider(height: 1, color: borderColor),

      // List history
      Expanded(
        child: _isLoadingHistory
            ? const Center(
                child: CircularProgressIndicator(color: primaryBlue))
            : _historyList.isEmpty
                ? _buildHistoryEmpty()
                : ListView.separated(
                    padding: EdgeInsets.all(isMobile ? 12 : 20),
                    itemCount: _historyList.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 10),
                    itemBuilder: (_, i) =>
                        _buildHistoryItem(_historyList[i], i),
                  ),
      ),
    ],
  );
}

Widget _buildHistoryEmpty() {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.mark_chat_unread_outlined,
            size: 64, color: Colors.grey.shade300),
        const SizedBox(height: 16),
        const Text(
          'Belum ada history pengiriman pesan',
          style: TextStyle(fontSize: 14, color: textGrey),
        ),
        const SizedBox(height: 8),
        const Text(
          'History akan muncul setelah pesan dikirim',
          style: TextStyle(fontSize: 12, color: textGrey),
        ),
      ],
    ),
  );
}

Widget _buildHistoryItem(Map<String, dynamic> item, int index) {
  final berhasil = item['berhasil'] == true;
  final waktu = DateTime.tryParse(item['waktu'] ?? '');
  final waktuStr = waktu != null
      ? '${waktu.day.toString().padLeft(2, '0')}/'
        '${waktu.month.toString().padLeft(2, '0')}/'
        '${waktu.year}  '
        '${waktu.hour.toString().padLeft(2, '0')}:'
        '${waktu.minute.toString().padLeft(2, '0')}'
      : '-';

  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: berhasil
            ? const Color(0xFF86EFAC)
            : const Color(0xFFFCA5A5),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.03),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon status
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: berhasil
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFFEE2E2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            berhasil ? Icons.check : Icons.close,
            color: berhasil ? green : red,
            size: 16,
          ),
        ),
        const SizedBox(width: 12),

        // Info pesan
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Nomor tujuan
                  const Icon(Icons.phone, size: 13, color: textGrey),
                  const SizedBox(width: 4),
                  Text(
                    item['nomor'] ?? '-',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textDark),
                  ),
                  const Spacer(),
                  // Badge status
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: berhasil
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      berhasil ? 'Terkirim' : 'Gagal',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: berhasil ? green : red,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Preview isi pesan
              Text(
                item['pesan'] ?? '-',
                style: const TextStyle(
                    fontSize: 12, color: textGrey, height: 1.4),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  // Keterangan error jika gagal
                  if (!berhasil) ...[
                    const Icon(Icons.info_outline,
                        size: 12, color: Colors.red),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        item['keterangan'] ?? '',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.red),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ] else
                    const Spacer(),
                  // Waktu kirim
                  const Icon(Icons.access_time,
                      size: 12, color: textGrey),
                  const SizedBox(width: 4),
                  Text(
                    waktuStr,
                    style: const TextStyle(
                        fontSize: 11, color: textGrey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

void _konfirmasiHapusHistory() {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      title: const Text('Hapus Semua History?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: const Text(
          'Semua history pengiriman pesan akan dihapus permanen.',
          style: TextStyle(fontSize: 13, color: textGrey)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal',
              style: TextStyle(color: textGrey)),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            await WaService.clearHistory();
            _loadHistory();
            _showSnack('History berhasil dihapus');
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
}

  // ── Shared Helpers ───────────────────────────────────────────────────────
  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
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
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryBlue, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Divider(color: borderColor),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: textDark),
    );
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textGrey, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFFAFBFC),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
        backgroundColor: isSuccess
            ? const Color(0xFF16A34A)
            : const Color(0xFF0066B3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showPreviewDialog(String message) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: isMobile ? double.infinity : 380,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.chat, color: Color(0xFF25D366), size: 24),
                  SizedBox(width: 10),
                  Text(
                    'Preview Pesan WA',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textDark),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Tampilan dengan contoh data:',
                style: TextStyle(fontSize: 11, color: textGrey),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Text(
                  message
                      .replaceAll('{{nama}}', 'Budi Santoso')
                      .replaceAll('{{divisi}}', 'IT')
                      .replaceAll('{{tanggal}}', '09-02-2026')
                      .replaceAll('{{tanggal_mulai}}', '01-03-2026')
                      .replaceAll('{{tanggal_selesai}}', '31-05-2026')
                      .replaceAll(
                          '{{institusi}}', 'Universitas Indonesia')
                      .replaceAll('{{no_telp}}', '08123456789'),
                  style: const TextStyle(
                      fontSize: 13, color: textDark, height: 1.6),
                ),
              ),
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
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}