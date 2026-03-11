import 'package:flutter/material.dart';

/// Model data hasil tracking
class HasilTracking {
  final String nama;
  final String noTelp;
  final String tanggalPengajuan;
  final String divisi;
  final String status;

  const HasilTracking({
    required this.nama,
    required this.noTelp,
    required this.tanggalPengajuan,
    required this.divisi,
    required this.status,
  });
}

class HasilTrackingScreen extends StatelessWidget {
  final HasilTracking data;

  const HasilTrackingScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            const Divider(height: 1, color: Color(0xFFE4E7EC)),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: _buildTrackingCard(context),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              height: 52,
              color: const Color(0xFF0077B6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Image.asset(
            'assets/gambar/gambar_1.png',
            height: 36,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFF0077B6), width: 2.5),
                  ),
                  child: const Center(
                    child: Text('P',
                        style: TextStyle(
                            color: Color(0xFF0077B6),
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ),
                ),
                const SizedBox(width: 6),
                const Text('PELINDO',
                    style: TextStyle(
                        color: Color(0xFF0077B6),
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        letterSpacing: 1.5)),
              ],
            ),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'TRACKING PENGAJUAN MAGANG',
                style: TextStyle(
                  color: Color(0xFF1E2B3C),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0077B6),
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Menu Utama',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingCard(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 620),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF0077B6), width: 1.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pengajuan Magang',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E2B3C)),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 420;
            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Nama', data.nama),
                  const SizedBox(height: 6),
                  _buildInfoRow('No Telp/WA', data.noTelp),
                  const SizedBox(height: 6),
                  _buildInfoRow('Tanggal Pengajuan', data.tanggalPengajuan),
                  const SizedBox(height: 6),
                  _buildInfoRow('Divisi', data.divisi),
                  const SizedBox(height: 16),
                  _buildStatusBadge(data.status),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Nama', data.nama),
                      const SizedBox(height: 8),
                      _buildInfoRow('No Telp/WA', data.noTelp),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Tanggal Pengajuan', data.tanggalPengajuan),
                      const SizedBox(height: 8),
                      _buildInfoRow('Divisi', data.divisi),
                    ],
                  ),
                ),
                _buildStatusBadge(data.status),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E2B3C)),
        children: [
          TextSpan(
              text: '$label : ',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          TextSpan(text: value),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color badgeColor;
    switch (status.toLowerCase()) {
      case 'diterima':
        badgeColor = const Color(0xFF16A34A);
        break;
      case 'ditolak':
        badgeColor = const Color(0xFFDC2626);
        break;
      default:
        badgeColor = const Color(0xFFB5A000);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
      ),
    );
  }
}
