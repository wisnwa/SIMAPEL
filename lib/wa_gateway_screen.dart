import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class WaGatewayScreen extends StatefulWidget {
  const WaGatewayScreen({Key? key}) : super(key: key);

  @override
  State<WaGatewayScreen> createState() => _WaGatewayScreenState();
}

class _WaGatewayScreenState extends State<WaGatewayScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _apiKeyController =
      TextEditingController(text: 'wa-api-key-xxxxxxxxxxxxxxxxxxxxxxxx');
  final _endpointController =
      TextEditingController(text: 'https://api.whatsapp-gateway.io/v2/send');
  final _phoneController = TextEditingController(text: '628xxxxxxxxxx');
  final _testPhoneController = TextEditingController(text: '628xxxxxxxxxx');

  final _msgPendaftaranController = TextEditingController(
      text:
          'Halo {{nama}}, pendaftaran magang Anda di PELINDO telah kami terima.\n\nDetail pengajuan:\n- Nama: {{nama}}\n- Divisi: {{divisi}}\n- Tanggal: {{tanggal}}\n\nKami akan menghubungi Anda dalam 3-5 hari kerja.\n\nTerima kasih,\nTim SIMAPEL PELINDO');
  final _msgDiterimaController = TextEditingController(
      text:
          'Selamat {{nama}}!\n\nPengajuan magang Anda di PELINDO DITERIMA.\n\n- Divisi: {{divisi}}\n- Periode: {{tanggal_mulai}} s/d {{tanggal_selesai}}\n\nSilakan hadir pada hari pertama.\n\nSalam,\nTim SIMAPEL PELINDO');
  final _msgDitolakController = TextEditingController(
      text:
          'Halo {{nama}},\n\nMohon maaf, pengajuan magang Anda untuk divisi {{divisi}} belum dapat kami terima saat ini.\n\nAnda dapat mengajukan kembali pada periode berikutnya.\n\nTerima kasih,\nTim SIMAPEL PELINDO');

  bool _isConnected = true;
  bool _obscureApiKey = true;
  bool _isSaving = false;
  bool _isTesting = false;
  String _selectedTemplate = 'pendaftaran';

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
  }

  @override
  void dispose() {
    _tabController.dispose();
    _apiKeyController.dispose();
    _endpointController.dispose();
    _phoneController.dispose();
    _testPhoneController.dispose();
    _msgPendaftaranController.dispose();
    _msgDiterimaController.dispose();
    _msgDitolakController.dispose();
    super.dispose();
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
      padding: EdgeInsets.fromLTRB(isMobile ? 16 : 28, 16, isMobile ? 16 : 28, 14),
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
                              style:
                                  TextStyle(fontSize: 11, color: textGrey)),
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
    final padding = isMobile ? 16.0 : 24.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: isMobile
          // Mobile: kolom vertikal
          ? Column(
              children: [
                _buildCard(
                  title: 'Konfigurasi Koneksi',
                  icon: Icons.settings_ethernet,
                  child: _buildKonfigurasiForm(),
                ),
                const SizedBox(height: 16),
                _buildCard(
                  title: 'Status Koneksi',
                  icon: Icons.monitor_heart,
                  child: _buildStatusKoneksi(),
                ),
                const SizedBox(height: 16),
                _buildCard(
                  title: 'Uji Koneksi',
                  icon: Icons.wifi_tethering,
                  child: _buildTestKoneksi(),
                ),
                const SizedBox(height: 16),
                _buildCard(
                  title: 'Panduan Integrasi',
                  icon: Icons.info_outline,
                  child: _buildPanduan(),
                ),
              ],
            )
          // Desktop: dua kolom
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      _buildCard(
                        title: 'Konfigurasi Koneksi',
                        icon: Icons.settings_ethernet,
                        child: _buildKonfigurasiForm(),
                      ),
                      const SizedBox(height: 20),
                      _buildCard(
                        title: 'Uji Koneksi',
                        icon: Icons.wifi_tethering,
                        child: _buildTestKoneksi(),
                      ),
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
                        child: _buildStatusKoneksi(),
                      ),
                      const SizedBox(height: 20),
                      _buildCard(
                        title: 'Panduan Integrasi',
                        icon: Icons.info_outline,
                        child: _buildPanduan(),
                      ),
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
        _buildLabel('API Key'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _apiKeyController,
          obscureText: _obscureApiKey,
          style: const TextStyle(
              fontSize: 13, color: textDark, fontFamily: 'monospace'),
          decoration: _inputDeco('Masukkan API Key').copyWith(
            prefixIcon:
                const Icon(Icons.key, size: 18, color: textGrey),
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
        _buildLabel('Endpoint URL'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _endpointController,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration: _inputDeco('https://api.example.com/send').copyWith(
            prefixIcon:
                const Icon(Icons.link, size: 18, color: textGrey),
          ),
        ),
        const SizedBox(height: 16),
        _buildLabel('Nomor WhatsApp Pengirim'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration: _inputDeco('628xxxxxxxxxx').copyWith(
            prefixIcon:
                const Icon(Icons.phone, size: 18, color: textGrey),
            helperText: 'Format: 628xxx (tanpa + atau 0 di depan)',
            helperStyle:
                const TextStyle(fontSize: 11, color: textGrey),
          ),
        ),
        const SizedBox(height: 24),
        // Tombol Simpan + Reset — wrap di mobile
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              height: 46,
              width: double.infinity,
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
            SizedBox(
              height: 46,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _apiKeyController.text =
                        'wa-api-key-xxxxxxxxxxxxxxxxxxxxxxxx';
                    _endpointController.text =
                        'https://api.whatsapp-gateway.io/v2/send';
                    _phoneController.text = '628xxxxxxxxxx';
                  });
                  _showSnack('Konfigurasi direset');
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: textGrey,
                  side: const BorderSide(color: borderColor),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('Reset',
                    style: TextStyle(fontWeight: FontWeight.w500)),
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
        const Text(
          'Kirim pesan uji coba untuk memverifikasi koneksi API Anda:',
          style: TextStyle(fontSize: 13, color: textGrey),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _testPhoneController,
          keyboardType: TextInputType.phone,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration:
              _inputDeco('Nomor tujuan uji coba').copyWith(
            prefixIcon: const Icon(Icons.send_to_mobile,
                size: 18, color: textGrey),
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
              Column(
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
                    _isConnected
                        ? 'Terakhir dicek: baru saja'
                        : 'Periksa API Key & Endpoint',
                    style:
                        const TextStyle(fontSize: 11, color: textGrey),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Aktifkan Gateway',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: textDark),
            ),
            Switch(
              value: _isConnected,
              activeColor: primaryBlue,
              onChanged: (val) => setState(() => _isConnected = val),
            ),
          ],
        ),
        const Divider(color: borderColor),
        const SizedBox(height: 8),
        _buildStatRow(Icons.send, 'Total Pesan Terkirim', '1.248'),
        const SizedBox(height: 10),
        _buildStatRow(
            Icons.check_circle_outline, 'Pesan Berhasil', '1.201'),
        const SizedBox(height: 10),
        _buildStatRow(Icons.error_outline, 'Pesan Gagal', '47',
            isError: true),
        const SizedBox(height: 10),
        _buildStatRow(Icons.speed, 'Avg. Response Time', '312ms'),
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
              style:
                  const TextStyle(fontSize: 12, color: textGrey)),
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
      'Daftarkan akun di provider WA Gateway',
      'Salin API Key dari dashboard provider',
      'Isi Endpoint URL sesuai dokumentasi provider',
      'Uji koneksi menggunakan tombol Kirim Uji Coba',
      'Aktifkan gateway jika uji berhasil',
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
    final padding = isMobile ? 16.0 : 24.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: isMobile
          // Mobile: template list di atas, editor di bawah
          ? Column(
              children: [
                _buildCard(
                  title: 'Template Pesan',
                  icon: Icons.list_alt,
                  child: _buildTemplateList(),
                ),
                const SizedBox(height: 16),
                _buildCard(
                  title: 'Edit Pesan',
                  icon: Icons.edit_note,
                  child: _buildMessageEditor(),
                ),
                const SizedBox(height: 16),
                _buildCard(
                  title: 'Variabel Tersedia (klik untuk salin)',
                  icon: Icons.data_object,
                  child: _buildVariableChips(),
                ),
              ],
            )
          // Desktop: dua kolom
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: _buildCard(
                    title: 'Template Pesan',
                    icon: Icons.list_alt,
                    child: _buildTemplateList(),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      _buildCard(
                        title: 'Edit Pesan',
                        icon: Icons.edit_note,
                        child: _buildMessageEditor(),
                      ),
                      const SizedBox(height: 20),
                      _buildCard(
                        title: 'Variabel Tersedia (klik untuk salin)',
                        icon: Icons.data_object,
                        child: _buildVariableChips(),
                      ),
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
      },
      {
        'key': 'diterima',
        'label': 'Pengajuan Diterima',
        'icon': Icons.check_circle,
        'color': green,
      },
      {
        'key': 'ditolak',
        'label': 'Pengajuan Ditolak',
        'icon': Icons.cancel,
        'color': red,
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
                  child: Text(
                    t['label'] as String,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected ? primaryBlue : textDark,
                    ),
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

    switch (_selectedTemplate) {
      case 'diterima':
        activeController = _msgDiterimaController;
        templateName = 'Pengajuan Diterima';
        templateColor = green;
        break;
      case 'ditolak':
        activeController = _msgDitolakController;
        templateName = 'Pengajuan Ditolak';
        templateColor = red;
        break;
      default:
        activeController = _msgPendaftaranController;
        templateName = 'Konfirmasi Pendaftaran';
        templateColor = primaryBlue;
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
                borderSide:
                    const BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:
                    const BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                    color: primaryBlue, width: 1.5)),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: activeController,
            builder: (_, value, __) => Text(
              '${value.text.length} karakter',
              style:
                  const TextStyle(fontSize: 11, color: textGrey),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Tombol simpan + preview — wrap agar aman di mobile
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              height: 44,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showSnack(
                    'Template berhasil disimpan!',
                    isSuccess: true),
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
            SizedBox(
              height: 44,
              width: double.infinity,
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

    return Wrap(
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
              Text(
                title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textDark),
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
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: textDark),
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
          borderSide:
              const BorderSide(color: primaryBlue, width: 1.5)),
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
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleSave() async {
    setState(() => _isSaving = true);
    await Future.delayed(const Duration(milliseconds: 1500));
    setState(() => _isSaving = false);
    _showSnack('Konfigurasi berhasil disimpan!', isSuccess: true);
  }

  void _handleTest() async {
    setState(() => _isTesting = true);
    await Future.delayed(const Duration(milliseconds: 2000));
    setState(() => _isTesting = false);
    _showSnack(
      _isConnected
          ? 'Pesan uji berhasil dikirim!'
          : 'Koneksi gagal. Periksa API Key.',
      isSuccess: _isConnected,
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
          width: isMobile ? double.infinity : 360,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.chat,
                      color: Color(0xFF25D366), size: 24),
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
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Text(
                  message
                      .replaceAll('{{nama}}', 'Budi Santoso')
                      .replaceAll('{{divisi}}', 'IT')
                      .replaceAll('{{tanggal}}', '09-02-2026')
                      .replaceAll('{{tanggal_mulai}}', '01-03-2026')
                      .replaceAll(
                          '{{tanggal_selesai}}', '31-05-2026')
                      .replaceAll(
                          '{{institusi}}', 'Universitas Indonesia'),
                  style: const TextStyle(
                      fontSize: 13, color: textDark, height: 1.6),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '* Variabel diganti dengan contoh data',
                style: TextStyle(fontSize: 11, color: textGrey),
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