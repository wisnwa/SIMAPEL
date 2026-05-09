// face_recognition_service_mobile.dart
//
// Implementasi verifikasi wajah TANPA TFLite.
// Menggunakan google_ml_kit FaceDetector yang sudah bundle model sendiri.
//
// Cara kerja:
//   Registrasi : foto → deteksi wajah → ekstrak 12 landmark ratios → simpan ke Firestore
//   Verifikasi : foto live → deteksi wajah → ekstrak landmark ratios → bandingkan
//
// "Embedding" = vektor 12 angka dari rasio geometri wajah:
//   jarak antar landmark dinormalisasi oleh jarak mata-mata.
//   Unik per orang, tidak terpengaruh ukuran/posisi wajah di foto.

import 'dart:typed_data';
import 'dart:convert';
import 'dart:math';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class FaceRecognitionService {
  static FaceDetector? _faceDetector;
  static bool _initialized = false;

  // ─────────────────────────────────────────────────────────────
  // INIT
  // ─────────────────────────────────────────────────────────────

  static Future<void> initMobile() async {
    if (_initialized) return;
    try {
      _faceDetector?.close();
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableLandmarks: true, // wajib aktif untuk geometri
          enableContours: false,
          enableClassification: true,
          performanceMode: FaceDetectorMode.accurate,
          minFaceSize: 0.1,
        ),
      );
      _initialized = true;
      debugPrint('[FaceService] Initialized (ML Kit only, no TFLite)');
    } catch (e) {
      debugPrint('[FaceService] Init error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // GET FACE EMBEDDING
  // Return: List<double> 12 dimensi, atau null jika wajah tidak terdeteksi
  // ─────────────────────────────────────────────────────────────

  static Future<List<double>?> getFaceEmbedding(String base64Image) async {
    if (!_initialized || _faceDetector == null) {
      await initMobile();
      if (!_initialized || _faceDetector == null) {
        debugPrint('[FaceService] Not initialized');
        return null;
      }
    }

    try {
      final Uint8List bytes = base64Decode(base64Image);

      final img.Image? decoded = img.decodeImage(bytes);
      if (decoded == null) {
        debugPrint('[FaceService] Cannot decode image');
        return null;
      }

      // Resize agar konsisten — ML Kit lebih akurat di 640px
      final img.Image resized = img.copyResize(
        decoded,
        width: 640,
        height: (640 * decoded.height / decoded.width).round(),
      );
      final Uint8List jpegBytes =
          Uint8List.fromList(img.encodeJpg(resized, quality: 90));

      // ML Kit butuh file path, simpan sementara
      final Directory tempDir = await getTemporaryDirectory();
      final String tempPath =
          '${tempDir.path}/face_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final File tempFile = File(tempPath);
      await tempFile.writeAsBytes(jpegBytes);

      final List<Face> faces =
          await _faceDetector!.processImage(InputImage.fromFilePath(tempPath));

      await tempFile.delete().catchError((_) => null);

      debugPrint('[FaceService] Detected ${faces.length} face(s)');

      if (faces.isEmpty) {
        debugPrint('[FaceService] No face detected');
        return null;
      }

      // Wajah terbesar = paling dekat kamera
      final Face face = faces.reduce((a, b) =>
          (a.boundingBox.width * a.boundingBox.height) >
                  (b.boundingBox.width * b.boundingBox.height)
              ? a
              : b);

      final List<double>? embedding = _extractGeometryVector(face);
      if (embedding == null) {
        debugPrint('[FaceService] Cannot extract geometry vector');
        return null;
      }

      debugPrint('[FaceService] Embedding OK (${embedding.length} dims): '
          '${embedding.take(4).map((e) => e.toStringAsFixed(3)).join(", ")}...');
      return embedding;
    } catch (e, stack) {
      debugPrint('[FaceService] getFaceEmbedding error: $e\n$stack');
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────────
  // EKSTRAK VEKTOR GEOMETRI
  //
  // Semua jarak dinormalisasi oleh eyeDist (jarak mata kiri-kanan)
  // sehingga hasil tidak terpengaruh zoom/posisi kamera.
  // ─────────────────────────────────────────────────────────────

  static List<double>? _extractGeometryVector(Face face) {
    final lm = face.landmarks;

    final leftEye = lm[FaceLandmarkType.leftEye];
    final rightEye = lm[FaceLandmarkType.rightEye];
    final nose = lm[FaceLandmarkType.noseBase];
    final leftMouth = lm[FaceLandmarkType.leftMouth];
    final rightMouth = lm[FaceLandmarkType.rightMouth];
    final leftEar = lm[FaceLandmarkType.leftEar];
    final rightEar = lm[FaceLandmarkType.rightEar];
    final leftCheek = lm[FaceLandmarkType.leftCheek];
    final rightCheek = lm[FaceLandmarkType.rightCheek];
    final bottomMouth = lm[FaceLandmarkType.bottomMouth];

    // Minimal harus ada: mata kiri, mata kanan, hidung
    if (leftEye == null || rightEye == null || nose == null) {
      debugPrint('[FaceService] Missing critical landmarks: '
          'L=${leftEye != null} R=${rightEye != null} N=${nose != null}');
      return null;
    }

    // Jarak Euclidean antara dua titik landmark
    double d(dynamic a, dynamic b) {
      final dx = (a.x - b.x).toDouble();
      final dy = (a.y - b.y).toDouble();
      return sqrt(dx * dx + dy * dy);
    }

    final double eyeDist = d(leftEye.position, rightEye.position);
    if (eyeDist < 1.0) {
      debugPrint('[FaceService] Eye distance too small: $eyeDist');
      return null;
    }

    // Titik tengah mata
    final double eyeMidX = (leftEye.position.x + rightEye.position.x) / 2.0;
    final double eyeMidY = (leftEye.position.y + rightEye.position.y) / 2.0;

    final List<double> v = [];

    // [0] Jarak titik tengah mata → hidung  /  eyeDist
    final double eyeMidNose = sqrt(
      pow(nose.position.x - eyeMidX, 2) + pow(nose.position.y - eyeMidY, 2),
    );
    v.add(eyeMidNose / eyeDist);

    // [1] Jarak hidung → mulut bawah  /  eyeDist
    if (bottomMouth != null) {
      v.add(d(nose.position, bottomMouth.position) / eyeDist);
    } else if (leftMouth != null && rightMouth != null) {
      final mouthMidX = (leftMouth.position.x + rightMouth.position.x) / 2;
      final mouthMidY = (leftMouth.position.y + rightMouth.position.y) / 2;
      final mouthDist = sqrt(
        pow(nose.position.x - mouthMidX, 2) +
            pow(nose.position.y - mouthMidY, 2),
      );
      v.add(mouthDist / eyeDist);
    } else {
      v.add(0.8);
    }

    // [2] Lebar mulut / eyeDist
    if (leftMouth != null && rightMouth != null) {
      v.add(d(leftMouth.position, rightMouth.position) / eyeDist);
    } else {
      v.add(0.9);
    }

    // [3] Jarak mata kiri → hidung / eyeDist
    v.add(d(leftEye.position, nose.position) / eyeDist);

    // [4] Jarak mata kanan → hidung / eyeDist
    v.add(d(rightEye.position, nose.position) / eyeDist);

    // [5] Lebar wajah (telinga ke telinga) / eyeDist
    if (leftEar != null && rightEar != null) {
      v.add(d(leftEar.position, rightEar.position) / eyeDist);
    } else {
      v.add(2.2);
    }

    // [6] Lebar pipi / eyeDist
    if (leftCheek != null && rightCheek != null) {
      v.add(d(leftCheek.position, rightCheek.position) / eyeDist);
    } else {
      v.add(1.8);
    }

    // [7] Tinggi wajah atas: eyeMid → hidung vertikal / eyeDist
    v.add((nose.position.y - eyeMidY).abs() / eyeDist);

    // [8] Asimetri horizontal wajah
    final double lNose = d(leftEye.position, nose.position);
    final double rNose = d(rightEye.position, nose.position);
    v.add((lNose - rNose).abs() / eyeDist);

    // [9] Sudut kemiringan kepala (dalam radian)
    final double angle = atan2(
      (rightEye.position.y - leftEye.position.y).toDouble(),
      (rightEye.position.x - leftEye.position.x).toDouble(),
    );
    v.add(angle.abs());

    // [10] Rasio lebar/tinggi bounding box wajah
    v.add(face.boundingBox.width / face.boundingBox.height);

    // [11] Jarak mata kiri → sudut mulut kiri / eyeDist
    if (leftMouth != null) {
      v.add(d(leftEye.position, leftMouth.position) / eyeDist);
    } else {
      v.add(1.2);
    }

    debugPrint('[FaceService] Vector (${v.length}): '
        '${v.map((e) => e.toStringAsFixed(3)).join(", ")}');

    return v;
  }

  // ─────────────────────────────────────────────────────────────
  // COMPARE
  // Return: 0.0 = wajah sama, makin besar makin berbeda
  // Threshold yang dipakai di absen_user_screen: 0.55 + (1 - sensitivity) * 0.2
  // → Untuk geometri wajah, threshold yang cocok sekitar 0.15–0.35
  // ─────────────────────────────────────────────────────────────

  static Future<double> compareFaceDescriptors(
    List<dynamic> dbEmbedding,
    List<double> liveEmbedding,
  ) async {
    try {
      if (dbEmbedding.isEmpty || liveEmbedding.isEmpty) return 1.0;

      final List<double> db = dbEmbedding.map<double>((e) {
        if (e is double) return e;
        if (e is num) return e.toDouble();
        return 0.0;
      }).toList();

      return compareEmbeddings(db, liveEmbedding);
    } catch (e) {
      debugPrint('[FaceService] compareFaceDescriptors error: $e');
      return 1.0;
    }
  }

  static double compareEmbeddings(List<double> e1, List<double> e2) {
    if (e1.isEmpty || e2.isEmpty) return 1.0;

    final int len = min(e1.length, e2.length);
    double sumSq = 0.0;
    for (int i = 0; i < len; i++) {
      final double diff = e1[i] - e2[i];
      sumSq += diff * diff;
    }

    // Euclidean distance dinormalisasi per dimensi
    final double distance = sqrt(sumSq / len);
    debugPrint('[FaceService] Distance: ${distance.toStringAsFixed(4)}');
    return distance;
  }

  // ─────────────────────────────────────────────────────────────
  // DISPOSE
  // ─────────────────────────────────────────────────────────────

  static void dispose() {
    _faceDetector?.close();
    _faceDetector = null;
    _initialized = false;
    debugPrint('[FaceService] Disposed');
  }
}
