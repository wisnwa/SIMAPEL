import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String nama;
  final String email;
  final String noTelpWA;
  final String role;
  final String password;
  final String? idDivisi;
  final String? asalKampusSekolah;
  final DateTime? periodeMagangMulai;
  final DateTime? periodeMagangBerakhir;
  final String? status;

  UserModel({
    required this.id,
    required this.nama,
    required this.email,
    required this.noTelpWA,
    required this.role,
    required this.password,
    this.idDivisi,
    this.asalKampusSekolah,
    this.periodeMagangMulai,
    this.periodeMagangBerakhir,
    this.status,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      nama: data['nama'] ?? '',
      email: data['email'] ?? '',
      noTelpWA: data['noTelpWA'] ?? '',
      role: data['role'] ?? 'user',
      password: data['password'] ?? '',
      idDivisi: data['idDivisi'],
      asalKampusSekolah: data['asalKampusSekolah'],
      periodeMagangMulai: (data['periodeMagangMulai'] as Timestamp?)?.toDate(),
      periodeMagangBerakhir:
          (data['periodeMagangBerakhir'] as Timestamp?)?.toDate(),
      status: data['status'],
    );
  }
}
