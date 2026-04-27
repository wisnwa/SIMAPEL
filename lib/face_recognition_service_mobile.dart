import 'dart:typed_data';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

Future<Uint8List> _loadAssetBinary(String assetPath) async {
  final byteData = await rootBundle.load(assetPath);
  return byteData.buffer.asUint8List();
}

class FaceRecognitionService {
  static FaceDetector? _faceDetector;
  static Interpreter? _interpreter;
  static bool _modelLoaded = false;

  static Future<void> initMobile() async {
    if (!_modelLoaded) {
      try {
        _faceDetector = FaceDetector(
          options: FaceDetectorOptions(
            enableLandmarks: false,
            enableContours: false,
            enableClassification: false,
            performanceMode: FaceDetectorMode.accurate,
          ),
        );
        try {
          final modelData =
              await _loadAssetBinary('assets/mobilefacenet.tflite');
          _interpreter = Interpreter.fromBuffer(modelData);
          _modelLoaded = true;
          debugPrint('FaceRecognitionService: model loaded');
        } catch (e) {
          debugPrint('FaceRecognitionService: model not found, skipping: $e');
          _modelLoaded = false;
        }
      } catch (e) {
        debugPrint('FaceRecognitionService init error: $e');
      }
    }
  }

  static Future<List<double>?> getFaceEmbedding(String base64Image) async {
    if (!_modelLoaded) return null;
    try {
      final bytes = base64Decode(base64Image);
      final img.Image? original = img.decodeImage(bytes);
      if (original == null) return null;

      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
          '${tempDir.path}/temp_face_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await tempFile.writeAsBytes(bytes);
      final inputImage = InputImage.fromFile(tempFile);
      final faces = await _faceDetector!.processImage(inputImage);
      await tempFile.delete();

      if (faces.isEmpty) return null;
      final face = faces.first;
      final cropped = await _cropFace(bytes, face.boundingBox);
      if (cropped == null) return null;
      final inputTensor = _resizeAndNormalize(cropped, 112, 112);
      final embedding = await _runModel(inputTensor);
      return embedding;
    } catch (e) {
      debugPrint('Mobile embedding error: $e');
      return null;
    }
  }

  static Future<Uint8List?> _cropFace(
      Uint8List originalBytes, ui.Rect boundingBox) async {
    final img.Image? original = img.decodeImage(originalBytes);
    if (original == null) return null;
    int x = boundingBox.left.toInt().clamp(0, original.width - 1);
    int y = boundingBox.top.toInt().clamp(0, original.height - 1);
    int w = boundingBox.width.toInt().clamp(1, original.width - x);
    int h = boundingBox.height.toInt().clamp(1, original.height - y);
    final cropped = img.copyCrop(original, x: x, y: y, width: w, height: h);
    final jpgData = img.encodeJpg(cropped, quality: 90);
    return Uint8List.fromList(jpgData);
  }

  static Float32List _resizeAndNormalize(
      Uint8List imageBytes, int targetW, int targetH) {
    img.Image? image = img.decodeImage(imageBytes);
    if (image == null) throw Exception('Gagal decode gambar');
    final resized = img.copyResize(image, width: targetW, height: targetH);
    final input = Float32List(targetW * targetH * 3);
    int idx = 0;
    for (int y = 0; y < targetH; y++) {
      for (int x = 0; x < targetW; x++) {
        final pixel = resized.getPixel(x, y);
        input[idx++] = pixel.r / 255.0;
        input[idx++] = pixel.g / 255.0;
        input[idx++] = pixel.b / 255.0;
      }
    }
    return input;
  }

  static Future<List<double>> _runModel(Float32List inputData) async {
    final input = List.generate(
        1,
        (_) => List.generate(112,
            (_) => List.generate(112, (_) => List<double>.filled(3, 0.0))));
    int idx = 0;
    for (int i = 0; i < 112; i++) {
      for (int j = 0; j < 112; j++) {
        for (int k = 0; k < 3; k++) {
          input[0][i][j][k] = inputData[idx++];
        }
      }
    }
    final output = List.filled(1 * 128, 0.0).reshape([1, 128]);
    _interpreter!.run(input, output);
    return output[0].cast<double>().toList();
  }

  static double compareEmbeddings(List<double> e1, List<double> e2) {
    double dot = 0, n1 = 0, n2 = 0;
    for (int i = 0; i < e1.length; i++) {
      dot += e1[i] * e2[i];
      n1 += e1[i] * e1[i];
      n2 += e2[i] * e2[i];
    }
    final sim = dot / (sqrt(n1) * sqrt(n2));
    return 1 - sim;
  }

  static Future<double> compareFaceDescriptors(
    List<dynamic> dbEmbedding,
    List<double> liveEmbedding,
  ) async {
    return compareEmbeddings(dbEmbedding.cast<double>(), liveEmbedding);
  }

  static void dispose() {
    _faceDetector?.close();
    _interpreter?.close();
  }
}

extension ListReshape<T> on List<T> {
  List<List<T>> reshape(List<int> dims) {
    final reshaped = <List<T>>[];
    for (int i = 0; i < dims[0]; i++) {
      reshaped.add(sublist(i * dims[1], (i + 1) * dims[1]));
    }
    return reshaped;
  }
}
