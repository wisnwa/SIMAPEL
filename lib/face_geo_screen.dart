import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FaceGeoScreen extends StatefulWidget {
  const FaceGeoScreen({Key? key}) : super(key: key);

  @override
  State<FaceGeoScreen> createState() => _FaceGeoScreenState();
}

class LokasiAbsen {
  final String id;
  String nama;
  double lat;
  double lng;
  int radius;
  bool aktif;

  LokasiAbsen({
    required this.id,
    required this.nama,
    required this.lat,
    required this.lng,
    required this.radius,
    this.aktif = true,
  });
}

class _FaceGeoScreenState extends State<FaceGeoScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ── Face ID ──────────────────────────────────────────────────────────────
  double _sensitivity = 0.6;
  bool _faceIdEnabled = true;
  bool _livenessCheck = true;
  bool _multiAngle = false;

  // ── Geo ──────────────────────────────────────────────────────────────────
  final _latController = TextEditingController(text: '-6.200000');
  final _lngController = TextEditingController(text: '106.816666');
  final _radiusController = TextEditingController(text: '100');
  bool _geoEnabled = true;
  final List<LokasiAbsen> _daftarLokasi = [
  LokasiAbsen(
    id: '1',
    nama: 'Kantor Pusat Jakarta',
    lat: -6.200000,
    lng: 106.816666,
    radius: 100,
    aktif: true,
  ),
  LokasiAbsen(
    id: '2',
    nama: 'Kantor Cabang Surabaya',
    lat: -7.250445,
    lng: 112.768845,
    radius: 150,
    aktif: true,
  ),
];
  // Map picker state (simulasi koordinat yang dipilih)
  double _pickedLat = -6.200000;
  double _pickedLng = 106.816666;
  bool _isSaving = false;

  static const Color primaryBlue = Color(0xFF0066B3);
  static const Color lightBlue = Color(0xFFE8F4FD);
  static const Color bgGrey = Color(0xFFF5F6FA);
  static const Color borderColor = Color(0xFFDDE3EE);
  static const Color textDark = Color(0xFF1E2B3C);
  static const Color textGrey = Color(0xFF6B7A8D);
  static const Color green = Color(0xFF16A34A);
  static const Color orange = Color(0xFFD97706);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _radiusController.dispose();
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
                _buildFaceIdTab(),
                _buildGeoTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Page Header ──────────────────────────────────────────────────────────
  Widget _buildPageHeader() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.face_retouching_natural,
                color: primaryBlue, size: 24),
          ),
          const SizedBox(width: 14),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Face ID & Geofencing',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: textDark),
              ),
              SizedBox(height: 2),
              Text(
                'Pengaturan > Face ID & Geo',
                style: TextStyle(fontSize: 12, color: textGrey),
              ),
            ],
          ),
          const Spacer(),
          // Status badges
          Row(
            children: [
              _buildBadge(
                  label: 'Face ID',
                  active: _faceIdEnabled,
                  icon: Icons.face),
              const SizedBox(width: 8),
              _buildBadge(
                  label: 'Geofencing',
                  active: _geoEnabled,
                  icon: Icons.location_on),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(
      {required String label,
      required bool active,
      required IconData icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFDCFCE7) : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active
              ? const Color(0xFF86EFAC)
              : const Color(0xFFD1D5DB),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: active ? green : textGrey),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: active ? green : textGrey,
            ),
          ),
          const SizedBox(width: 4),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? green : textGrey,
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
              Tab(text: 'Face ID Sensitivity'),
              Tab(text: 'Geofencing & Map'),
            ],
          ),
          const Divider(height: 1, thickness: 1, color: borderColor),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 1: Face ID
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildFaceIdTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kiri
          Expanded(
            flex: 3,
            child: Column(
              children: [
                _buildCard(
                  title: 'Pengaturan Sensitivitas Face ID',
                  icon: Icons.tune,
                  child: _buildSensitivityForm(),
                ),
                const SizedBox(height: 20),
                _buildCard(
                  title: 'Opsi Tambahan',
                  icon: Icons.settings,
                  child: _buildFaceOptions(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          // Kanan
          Expanded(
            flex: 2,
            child: Column(
              children: [
                _buildCard(
                  title: 'Preview Sensitivitas',
                  icon: Icons.preview,
                  child: _buildSensitivityPreview(),
                ),
                const SizedBox(height: 20),
                _buildCard(
                  title: 'Panduan Sensitivitas',
                  icon: Icons.info_outline,
                  child: _buildFaceGuidance(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensitivityForm() {
    String level;
    Color levelColor;
    IconData levelIcon;

    if (_sensitivity < 0.5) {
      level = 'Sangat Longgar';
      levelColor = const Color(0xFF16A34A);
      levelIcon = Icons.lock_open;
    } else if (_sensitivity < 0.65) {
      level = 'Standar';
      levelColor = primaryBlue;
      levelIcon = Icons.lock_outline;
    } else if (_sensitivity < 0.8) {
      level = 'Ketat';
      levelColor = orange;
      levelIcon = Icons.lock;
    } else {
      level = 'Sangat Ketat';
      levelColor = const Color(0xFFDC2626);
      levelIcon = Icons.enhanced_encryption;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Toggle aktif
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Aktifkan Face ID',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textDark),
            ),
            Switch(
              value: _faceIdEnabled,
              activeColor: primaryBlue,
              onChanged: (val) => setState(() => _faceIdEnabled = val),
            ),
          ],
        ),
        const Divider(color: borderColor),
        const SizedBox(height: 16),

        // Label slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Tingkat Kemiripan Wajah',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textDark),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: levelColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: levelColor.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(levelIcon, size: 14, color: levelColor),
                  const SizedBox(width: 4),
                  Text(
                    level,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: levelColor),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Nilai saat ini
        Center(
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: levelColor.withOpacity(0.1),
              border: Border.all(color: levelColor, width: 3),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _sensitivity.toStringAsFixed(2),
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: levelColor),
                ),
                Text(
                  'threshold',
                  style: TextStyle(fontSize: 10, color: levelColor),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Slider
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: levelColor,
            inactiveTrackColor: levelColor.withOpacity(0.2),
            thumbColor: levelColor,
            overlayColor: levelColor.withOpacity(0.1),
            valueIndicatorColor: levelColor,
            trackHeight: 6,
          ),
          child: Slider(
            value: _sensitivity,
            min: 0.3,
            max: 1.0,
            divisions: 14,
            label: _sensitivity.toStringAsFixed(2),
            onChanged: _faceIdEnabled
                ? (val) => setState(() => _sensitivity = val)
                : null,
          ),
        ),

        // Min Max label
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0.3\n(Longgar)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: textGrey)),
              Text('0.6\n(Standar)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: textGrey)),
              Text('1.0\n(Sangat Ketat)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: textGrey)),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Tombol preset
        const Text(
          'Preset Cepat',
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: textDark),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildPresetButton('Longgar', 0.4, const Color(0xFF16A34A)),
            const SizedBox(width: 8),
            _buildPresetButton('Standar', 0.6, primaryBlue),
            const SizedBox(width: 8),
            _buildPresetButton('Ketat', 0.75, orange),
            const SizedBox(width: 8),
            _buildPresetButton('Sangat Ketat', 0.9, const Color(0xFFDC2626)),
          ],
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
              _isSaving ? 'Menyimpan...' : 'Simpan Pengaturan Face ID',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPresetButton(String label, double value, Color color) {
    final isActive = (_sensitivity - value).abs() < 0.01;
    return Expanded(
      child: GestureDetector(
        onTap: _faceIdEnabled
            ? () => setState(() => _sensitivity = value)
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? color : color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: isActive ? color : color.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Text(
                value.toStringAsFixed(1),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isActive ? Colors.white : color),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 9,
                    color: isActive ? Colors.white70 : color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaceOptions() {
    return Column(
      children: [
        _buildToggleRow(
          icon: Icons.visibility,
          title: 'Liveness Detection',
          subtitle: 'Deteksi apakah wajah adalah orang nyata (anti foto)',
          value: _livenessCheck,
          onChanged: (val) => setState(() => _livenessCheck = val),
        ),
        const Divider(color: borderColor),
        _buildToggleRow(
          icon: Icons.rotate_90_degrees_ccw,
          title: 'Multi-Angle Detection',
          subtitle: 'Kenali wajah dari berbagai sudut pandang',
          value: _multiAngle,
          onChanged: (val) => setState(() => _multiAngle = val),
        ),
      ],
    );
  }

  Widget _buildToggleRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: primaryBlue, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textDark)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(fontSize: 11, color: textGrey)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: primaryBlue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSensitivityPreview() {
    return Column(
      children: [
        // Visual wajah simulasi
        Container(
          width: double.infinity,
          height: 180,
          decoration: BoxDecoration(
            color: const Color(0xFF1E2B3C),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Simulasi kamera
              Icon(Icons.person, size: 80, color: Colors.white.withOpacity(0.2)),
              // Frame deteksi
              Container(
                width: 100,
                height: 120,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _sensitivity >= 0.8
                        ? const Color(0xFFDC2626)
                        : _sensitivity >= 0.65
                            ? orange
                            : green,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              // Corner markers
              ..._buildCornerMarkers(),
              // Score badge
              Positioned(
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Threshold: ${_sensitivity.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Meter sensitivitas
        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Tingkat Keamanan',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textDark)),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: _sensitivity,
            backgroundColor: const Color(0xFFE5E7EB),
            valueColor: AlwaysStoppedAnimation<Color>(
              _sensitivity >= 0.8
                  ? const Color(0xFFDC2626)
                  : _sensitivity >= 0.65
                      ? orange
                      : green,
            ),
            minHeight: 10,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Mudah Lolos',
                style: TextStyle(fontSize: 10, color: textGrey)),
            const Text('Sangat Aman',
                style: TextStyle(fontSize: 10, color: textGrey)),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildCornerMarkers() {
    Color markerColor = _sensitivity >= 0.8
        ? const Color(0xFFDC2626)
        : _sensitivity >= 0.65
            ? orange
            : green;

    return [
      Positioned(
          top: 30, left: 85,
          child: _cornerMark(markerColor, true, true)),
      Positioned(
          top: 30, right: 85,
          child: _cornerMark(markerColor, true, false)),
      Positioned(
          bottom: 30, left: 85,
          child: _cornerMark(markerColor, false, true)),
      Positioned(
          bottom: 30, right: 85,
          child: _cornerMark(markerColor, false, false)),
    ];
  }

  Widget _cornerMark(Color color, bool top, bool left) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        border: Border(
          top: top ? BorderSide(color: color, width: 3) : BorderSide.none,
          bottom:
              !top ? BorderSide(color: color, width: 3) : BorderSide.none,
          left: left ? BorderSide(color: color, width: 3) : BorderSide.none,
          right:
              !left ? BorderSide(color: color, width: 3) : BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildFaceGuidance() {
    final items = [
      [0.3, 0.5, 'Longgar', 'Cocok untuk lingkungan informal', const Color(0xFF16A34A)],
      [0.5, 0.65, 'Standar', 'Direkomendasikan untuk kebanyakan kantor', primaryBlue],
      [0.65, 0.8, 'Ketat', 'Untuk area dengan keamanan tinggi', orange],
      [0.8, 1.0, 'Sangat Ketat', 'Hanya untuk area sangat sensitif', const Color(0xFFDC2626)],
    ];

    return Column(
      children: items.map((item) {
        final isActive = _sensitivity >= (item[0] as double) &&
            _sensitivity < (item[1] as double);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isActive
                ? (item[4] as Color).withOpacity(0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive
                  ? (item[4] as Color).withOpacity(0.4)
                  : borderColor,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: (item[4] as Color).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    item[0].toString(),
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: item[4] as Color),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item[2] as String,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: item[4] as Color)),
                    Text(item[3] as String,
                        style: const TextStyle(
                            fontSize: 10, color: textGrey)),
                  ],
                ),
              ),
              if (isActive)
                Icon(Icons.check_circle,
                    color: item[4] as Color, size: 16),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 2: Geofencing & Map
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildGeoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Baris atas: form koordinat + map
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    _buildCard(
                      title: 'Koordinat Kantor Pusat',
                      icon: Icons.location_on,
                      child: _buildGeoForm(),
                    ),
                    const SizedBox(height: 20),
                    _buildCard(
                      title: 'Radius Toleransi',
                      icon: Icons.radar,
                      child: _buildRadiusForm(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 3,
                child: _buildCard(
                  title: 'Map Picker — Pilih Lokasi Kantor',
                  icon: Icons.map,
                  child: _buildMapPicker(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Baris bawah: daftar titik absen
          _buildCard(
            title: 'Daftar Titik Lokasi Absen',
            icon: Icons.place,
            child: _buildDaftarLokasi(),
          ),
        ],
      ),
    );
  }

Widget _buildDaftarLokasi() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Header info + tombol tambah
      Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.place, color: primaryBlue, size: 14),
                const SizedBox(width: 6),
                Text(
                  '${_daftarLokasi.length} Titik Terdaftar',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: primaryBlue),
                ),
              ],
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => _showFormTambahLokasi(),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.add_location_alt, size: 16),
            label: const Text('Tambah Titik',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ],
      ),
      const SizedBox(height: 16),

      // List titik lokasi
      if (_daftarLokasi.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 40),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: const Column(
            children: [
              Icon(Icons.location_off, color: textGrey, size: 40),
              SizedBox(height: 10),
              Text('Belum ada titik lokasi absen',
                  style: TextStyle(color: textGrey, fontSize: 13)),
              SizedBox(height: 4),
              Text('Klik "Tambah Titik" untuk menambahkan',
                  style: TextStyle(color: textGrey, fontSize: 11)),
            ],
          ),
        )
      else
        // Tabel header
        Column(
          children: [
            // Header tabel
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  SizedBox(width: 40, child: Text('No.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textGrey))),
                  Expanded(flex: 3, child: Text('Nama Lokasi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textGrey))),
                  Expanded(flex: 3, child: Text('Koordinat', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textGrey))),
                  Expanded(flex: 1, child: Text('Radius', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textGrey))),
                  SizedBox(width: 60, child: Text('Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textGrey))),
                  SizedBox(width: 80, child: Text('Aksi', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textGrey))),
                ],
              ),
            ),
            const SizedBox(height: 6),

            // Rows
            ...List.generate(_daftarLokasi.length, (i) {
              final lokasi = _daftarLokasi[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: lokasi.aktif ? borderColor : const Color(0xFFE5E7EB),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // No
                    SizedBox(
                      width: 40,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: lokasi.aktif ? primaryBlue : const Color(0xFFE5E7EB),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: lokasi.aktif ? Colors.white : textGrey),
                          ),
                        ),
                      ),
                    ),

                    // Nama Lokasi
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lokasi.nama,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: lokasi.aktif ? textDark : textGrey,
                            ),
                          ),
                          Text(
                            'ID: ${lokasi.id}',
                            style: const TextStyle(fontSize: 10, color: textGrey),
                          ),
                        ],
                      ),
                    ),

                    // Koordinat
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${lokasi.lat.toStringAsFixed(5)},',
                            style: const TextStyle(
                                fontSize: 11, color: textDark, fontFamily: 'monospace'),
                          ),
                          Text(
                            '${lokasi.lng.toStringAsFixed(5)}',
                            style: const TextStyle(
                                fontSize: 11, color: textDark, fontFamily: 'monospace'),
                          ),
                        ],
                      ),
                    ),

                    // Radius
                    Expanded(
                      flex: 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: primaryBlue.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${lokasi.radius}m',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: primaryBlue),
                        ),
                      ),
                    ),

                    // Status toggle
                    SizedBox(
                      width: 60,
                      child: Transform.scale(
                        scale: 0.8,
                        child: Switch(
                          value: lokasi.aktif,
                          activeColor: green,
                          onChanged: (val) {
                            setState(() => lokasi.aktif = val);
                          },
                        ),
                      ),
                    ),

                    // Aksi
                    SizedBox(
                      width: 80,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Edit
                          InkWell(
                            onTap: () => _showFormEditLokasi(lokasi),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: lightBlue,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.edit,
                                  size: 14, color: primaryBlue),
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Hapus
                          InkWell(
                            onTap: () => _konfirmasiHapusLokasi(lokasi),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.delete_outline,
                                  size: 14, color: Color(0xFFDC2626)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),

      const SizedBox(height: 16),
      // Tombol simpan semua
      SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton.icon(
          onPressed: () => _handleSave(),
          style: ElevatedButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.save, size: 18),
          label: Text(
            'Simpan Semua Titik (${_daftarLokasi.length} Lokasi)',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
      ),
    ],
  );
}

  Widget _buildGeoForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Toggle aktif
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Aktifkan Geofencing',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textDark),
            ),
            Switch(
              value: _geoEnabled,
              activeColor: primaryBlue,
              onChanged: (val) => setState(() => _geoEnabled = val),
            ),
          ],
        ),
        const Divider(color: borderColor),
        const SizedBox(height: 14),

        // Latitude
        const Text('Latitude',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textDark)),
        const SizedBox(height: 6),
        TextFormField(
          controller: _latController,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true, signed: true),
          enabled: _geoEnabled,
          style: const TextStyle(
              fontSize: 13, color: textDark, fontFamily: 'monospace'),
          decoration: _inputDeco('-6.200000').copyWith(
            prefixIcon:
                const Icon(Icons.south, size: 18, color: textGrey),
            suffixText: '°N/S',
            suffixStyle:
                const TextStyle(fontSize: 12, color: textGrey),
          ),
          onChanged: (val) {
            final parsed = double.tryParse(val);
            if (parsed != null) {
              setState(() => _pickedLat = parsed);
            }
          },
        ),
        const SizedBox(height: 14),

        // Longitude
        const Text('Longitude',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textDark)),
        const SizedBox(height: 6),
        TextFormField(
          controller: _lngController,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true, signed: true),
          enabled: _geoEnabled,
          style: const TextStyle(
              fontSize: 13, color: textDark, fontFamily: 'monospace'),
          decoration: _inputDeco('106.816666').copyWith(
            prefixIcon:
                const Icon(Icons.east, size: 18, color: textGrey),
            suffixText: '°E/W',
            suffixStyle:
                const TextStyle(fontSize: 12, color: textGrey),
          ),
          onChanged: (val) {
            final parsed = double.tryParse(val);
            if (parsed != null) {
              setState(() => _pickedLng = parsed);
            }
          },
        ),
        const SizedBox(height: 16),

        // Koordinat aktif
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: lightBlue,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: [
              const Icon(Icons.my_location, color: primaryBlue, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Koordinat Aktif',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: primaryBlue)),
                    const SizedBox(height: 2),
                    Text(
                      '${_pickedLat.toStringAsFixed(6)}, ${_pickedLng.toStringAsFixed(6)}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: textDark,
                          fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy, size: 16, color: primaryBlue),
                onPressed: () {
                  Clipboard.setData(ClipboardData(
                      text:
                          '${_pickedLat.toStringAsFixed(6)}, ${_pickedLng.toStringAsFixed(6)}'));
                  _showSnack('Koordinat disalin!', isSuccess: true);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _handleSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.save, size: 18),
            label: const Text('Simpan Koordinat',
                style: TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildRadiusForm() {
    int radius = int.tryParse(_radiusController.text) ?? 100;

    String radiusLabel;
    Color radiusColor;
    if (radius <= 50) {
      radiusLabel = 'Sangat Ketat';
      radiusColor = const Color(0xFFDC2626);
    } else if (radius <= 100) {
      radiusLabel = 'Ketat';
      radiusColor = orange;
    } else if (radius <= 200) {
      radiusLabel = 'Standar';
      radiusColor = primaryBlue;
    } else {
      radiusLabel = 'Longgar';
      radiusColor = green;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Radius Toleransi',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textDark)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _radiusController,
                    keyboardType: TextInputType.number,
                    enabled: _geoEnabled,
                    style: const TextStyle(fontSize: 13, color: textDark),
                    decoration: _inputDeco('100').copyWith(
                      prefixIcon: const Icon(Icons.radar,
                          size: 18, color: textGrey),
                      suffixText: 'meter',
                      suffixStyle:
                          const TextStyle(fontSize: 12, color: textGrey),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: radiusColor.withOpacity(0.1),
                border: Border.all(color: radiusColor, width: 2.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    radiusLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: radiusColor),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Preset radius
        const Text('Preset Radius',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textDark)),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildRadiusPreset('50m', 50),
            const SizedBox(width: 6),
            _buildRadiusPreset('100m', 100),
            const SizedBox(width: 6),
            _buildRadiusPreset('200m', 200),
            const SizedBox(width: 6),
            _buildRadiusPreset('500m', 500),
          ],
        ),
        const SizedBox(height: 14),

        // Info
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFCD34D)),
          ),
          child: Row(
            children: const [
              Icon(Icons.info_outline, color: Color(0xFFD97706), size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Radius terlalu kecil dapat menyebabkan gagal presensi meski berada di kantor. Rekomendasi: 100-200 meter.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRadiusPreset(String label, int value) {
    final current = int.tryParse(_radiusController.text) ?? 100;
    final isActive = current == value;
    return Expanded(
      child: GestureDetector(
        onTap: _geoEnabled
            ? () {
                setState(() {
                  _radiusController.text = value.toString();
                });
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? primaryBlue : lightBlue,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: isActive ? primaryBlue : borderColor),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isActive ? Colors.white : primaryBlue),
          ),
        ),
      ),
    );
  }

  Widget _buildMapPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Info banner
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: lightBlue,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: const [
              Icon(Icons.info_outline, color: primaryBlue, size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Klik tombol di bawah untuk membuka Google Maps dan menentukan lokasi kantor secara visual. Salin koordinat lalu masukkan ke form di kiri.',
                  style: TextStyle(fontSize: 11, color: primaryBlue),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Simulasi peta (karena flutter web perlu plugin tambahan)
        Container(
          width: double.infinity,
          height: 320,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                // Background peta simulasi
                Container(
                  color: const Color(0xFFE8EEF4),
                  child: CustomPaint(
                    painter: _MapPainter(),
                    size: Size.infinite,
                  ),
                ),

                // Grid simulasi peta
                Positioned.fill(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      6,
                      (i) => Container(
                        height: 1,
                        color: Colors.white.withOpacity(0.4),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      8,
                      (i) => Container(
                        width: 1,
                        color: Colors.white.withOpacity(0.4),
                      ),
                    ),
                  ),
                ),

                // Jalan simulasi
                Positioned(
                  top: 100,
                  left: 0,
                  right: 0,
                  child: Container(height: 12, color: Colors.white.withOpacity(0.7)),
                ),
                Positioned(
                  top: 200,
                  left: 0,
                  right: 0,
                  child: Container(height: 8, color: Colors.white.withOpacity(0.5)),
                ),
                Positioned(
                  left: 120,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 10, color: Colors.white.withOpacity(0.6)),
                ),
                Positioned(
                  left: 250,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 7, color: Colors.white.withOpacity(0.5)),
                ),

                // Blok bangunan simulasi
                ..._buildMapBlocks(),

                // Lingkaran radius
                Center(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primaryBlue.withOpacity(0.12),
                      border: Border.all(
                          color: primaryBlue.withOpacity(0.5), width: 1.5),
                    ),
                  ),
                ),

                // Marker lokasi
                const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_pin,
                          color: Color(0xFFDC2626), size: 36),
                      SizedBox(height: 2),
                    ],
                  ),
                ),

                // Label koordinat di peta
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Text(
                      '${_pickedLat.toStringAsFixed(4)}, ${_pickedLng.toStringAsFixed(4)}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: textDark,
                          fontFamily: 'monospace'),
                    ),
                  ),
                ),

                // Zoom controls simulasi
                Positioned(
                  right: 12,
                  top: 12,
                  child: Column(
                    children: [
                      _mapControlBtn(Icons.add),
                      const SizedBox(height: 4),
                      _mapControlBtn(Icons.remove),
                    ],
                  ),
                ),

                // Compass simulasi
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.navigation,
                        color: Color(0xFFDC2626), size: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Tombol-tombol map
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () => _showCoordInputDialog(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.edit_location_alt, size: 18),
                  label: const Text('Input Koordinat Manual',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                onPressed: () {
                  // Simulasi: set ke koordinat PELINDO Jakarta
                  setState(() {
                    _pickedLat = -6.200000;
                    _pickedLng = 106.816666;
                    _latController.text = '-6.200000';
                    _lngController.text = '106.816666';
                  });
                  _showSnack('Lokasi direset ke Jakarta Pusat');
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: textGrey,
                  side: const BorderSide(color: borderColor),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reset',
                    style: TextStyle(fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: () {
              final url =
                  'https://www.google.com/maps/search/?api=1&query=${_pickedLat},${_pickedLng}';
              _showSnack('Buka Google Maps: $url');
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryBlue,
              side: const BorderSide(color: primaryBlue),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Buka di Google Maps (Browser)',
                style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildMapBlocks() {
    final blocks = [
      const Rect.fromLTWH(20, 30, 60, 50),
      const Rect.fromLTWH(30, 130, 70, 40),
      const Rect.fromLTWH(160, 20, 50, 60),
      const Rect.fromLTWH(170, 130, 60, 50),
      const Rect.fromLTWH(170, 220, 55, 45),
      const Rect.fromLTWH(280, 30, 80, 55),
      const Rect.fromLTWH(290, 130, 65, 40),
      const Rect.fromLTWH(20, 230, 75, 55),
      const Rect.fromLTWH(290, 230, 70, 50),
    ];

    return blocks.map((r) {
      return Positioned(
        left: r.left,
        top: r.top,
        child: Container(
          width: r.width,
          height: r.height,
          decoration: BoxDecoration(
            color: const Color(0xFFCDD8E3),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      );
    }).toList();
  }

  Widget _mapControlBtn(IconData icon) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
          ),
        ],
      ),
      child: Icon(icon, size: 18, color: textDark),
    );
  }

  // ── Dialog Input Koordinat ───────────────────────────────────────────────
  void _showCoordInputDialog() {
    final latCtrl =
        TextEditingController(text: _pickedLat.toStringAsFixed(6));
    final lngCtrl =
        TextEditingController(text: _pickedLng.toStringAsFixed(6));

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 340,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.edit_location_alt, color: primaryBlue, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Input Koordinat Manual',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textDark),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Latitude',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textDark)),
              const SizedBox(height: 6),
              TextFormField(
                controller: latCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                style: const TextStyle(
                    fontSize: 13, fontFamily: 'monospace', color: textDark),
                decoration: _inputDeco('-6.200000'),
              ),
              const SizedBox(height: 14),
              const Text('Longitude',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textDark)),
              const SizedBox(height: 6),
              TextFormField(
                controller: lngCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                style: const TextStyle(
                    fontSize: 13, fontFamily: 'monospace', color: textDark),
                decoration: _inputDeco('106.816666'),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textGrey,
                        side: const BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final lat = double.tryParse(latCtrl.text);
                        final lng = double.tryParse(lngCtrl.text);
                        if (lat != null && lng != null) {
                          setState(() {
                            _pickedLat = lat;
                            _pickedLng = lng;
                            _latController.text =
                                lat.toStringAsFixed(6);
                            _lngController.text =
                                lng.toStringAsFixed(6);
                          });
                          Navigator.pop(context);
                          _showSnack('Koordinat diperbarui!',
                              isSuccess: true);
                        } else {
                          _showSnack(
                              'Format koordinat tidak valid!');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
      disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFEEF0F4))),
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
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleSave() async {
    setState(() => _isSaving = true);
    await Future.delayed(const Duration(milliseconds: 1500));
    setState(() => _isSaving = false);
    _showSnack('Pengaturan berhasil disimpan!', isSuccess: true);
  }

// ── Form Tambah/ Edit Lokasi ─────────────────────────────────────────────
void _showFormTambahLokasi() {
  _showFormLokasi(null);
}

void _showFormEditLokasi(LokasiAbsen lokasi) {
  _showFormLokasi(lokasi);
}

void _showFormLokasi(LokasiAbsen? existing) {
  final namaCtrl = TextEditingController(text: existing?.nama ?? '');
  final latCtrl = TextEditingController(
      text: existing?.lat.toStringAsFixed(6) ?? _pickedLat.toStringAsFixed(6));
  final lngCtrl = TextEditingController(
      text: existing?.lng.toStringAsFixed(6) ?? _pickedLng.toStringAsFixed(6));
  final radiusCtrl =
      TextEditingController(text: existing?.radius.toString() ?? '100');
  final isEdit = existing != null;

  showDialog(
    context: context,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: lightBlue,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isEdit ? Icons.edit_location_alt : Icons.add_location_alt,
                    color: primaryBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  isEdit ? 'Edit Titik Lokasi' : 'Tambah Titik Lokasi Absen',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textDark),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Isi data koordinat titik lokasi absen',
              style: TextStyle(fontSize: 12, color: textGrey),
            ),
            const Divider(height: 24, color: borderColor),

            // Nama lokasi
            const Text('Nama Lokasi',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
            const SizedBox(height: 6),
            TextFormField(
              controller: namaCtrl,
              style: const TextStyle(fontSize: 13, color: textDark),
              decoration: _inputDeco('contoh: Kantor Pusat Jakarta').copyWith(
                prefixIcon: const Icon(Icons.business, size: 18, color: textGrey),
              ),
            ),
            const SizedBox(height: 14),

            // Lat & Lng sejajar
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Latitude',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textDark)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                        style: const TextStyle(
                            fontSize: 13,
                            color: textDark,
                            fontFamily: 'monospace'),
                        decoration: _inputDeco('-6.200000'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Longitude',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textDark)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: lngCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                        style: const TextStyle(
                            fontSize: 13,
                            color: textDark,
                            fontFamily: 'monospace'),
                        decoration: _inputDeco('106.816666'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Radius
            const Text('Radius Toleransi (meter)',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: textDark)),
            const SizedBox(height: 6),
            TextFormField(
              controller: radiusCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 13, color: textDark),
              decoration: _inputDeco('100').copyWith(
                prefixIcon: const Icon(Icons.radar, size: 18, color: textGrey),
                suffixText: 'meter',
                suffixStyle: const TextStyle(fontSize: 12, color: textGrey),
              ),
            ),
            const SizedBox(height: 8),

            // Pakai koordinat dari map picker
            GestureDetector(
              onTap: () {
                latCtrl.text = _pickedLat.toStringAsFixed(6);
                lngCtrl.text = _pickedLng.toStringAsFixed(6);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: lightBlue,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.my_location, color: primaryBlue, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Pakai koordinat dari Map Picker: ${_pickedLat.toStringAsFixed(4)}, ${_pickedLng.toStringAsFixed(4)}',
                      style: const TextStyle(fontSize: 11, color: primaryBlue),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Tombol
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textGrey,
                      side: const BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (namaCtrl.text.trim().isEmpty) {
                        _showSnack('Nama lokasi tidak boleh kosong!');
                        return;
                      }
                      final lat = double.tryParse(latCtrl.text);
                      final lng = double.tryParse(lngCtrl.text);
                      final radius = int.tryParse(radiusCtrl.text);
                      if (lat == null || lng == null || radius == null) {
                        _showSnack('Format koordinat/radius tidak valid!');
                        return;
                      }

                      setState(() {
                        if (isEdit) {
                          existing!.nama = namaCtrl.text.trim();
                          existing.lat = lat;
                          existing.lng = lng;
                          existing.radius = radius;
                        } else {
                          _daftarLokasi.add(LokasiAbsen(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            nama: namaCtrl.text.trim(),
                            lat: lat,
                            lng: lng,
                            radius: radius,
                          ));
                        }
                      });
                      Navigator.pop(context);
                      _showSnack(
                        isEdit ? 'Lokasi berhasil diperbarui!' : 'Titik lokasi berhasil ditambahkan!',
                        isSuccess: true,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      isEdit ? 'Simpan Perubahan' : 'Tambah Lokasi',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

void _konfirmasiHapusLokasi(LokasiAbsen lokasi) {
  showDialog(
    context: context,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_forever,
                  color: Color(0xFFDC2626), size: 28),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hapus Titik Lokasi?',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: textDark),
            ),
            const SizedBox(height: 8),
            Text(
              'Lokasi "${lokasi.nama}" akan dihapus secara permanen dari daftar titik absen.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: textGrey),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textGrey,
                      side: const BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _daftarLokasi.remove(lokasi));
                      Navigator.pop(context);
                      _showSnack('Lokasi berhasil dihapus!', isSuccess: true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Hapus',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

}

// ── Custom Painter untuk background peta ─────────────────────────────────
class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFDDE8F0);
    // Area hijau (taman simulasi)
    paint.color = const Color(0xFFD4E8C2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.35, size.height * 0.3,
            size.width * 0.3, size.height * 0.3),
        const Radius.circular(8),
      ),
      paint,
    );
    // Area air simulasi
    paint.color = const Color(0xFFB8D8E8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.6, size.height * 0.6,
            size.width * 0.25, size.height * 0.2),
        const Radius.circular(6),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}