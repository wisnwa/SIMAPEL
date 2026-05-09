import 'package:flutter/foundation.dart' show debugPrint;
import 'js_face_api.dart';

class FaceRecognitionService {
  static Future<void> initMobile() async {
    debugPrint('FaceRecognitionService web: initMobile no-op');
  }

  static Future<List<double>?> getFaceEmbedding(String base64Image) async {
    try {
      final result = await getFaceDescriptorJS(base64Image);
      if (result == null || result.isEmpty) {
        debugPrint('[FaceService-Web] Face descriptor is null or empty');
        return null;
      }
      debugPrint('[FaceService-Web] Face descriptor obtained, length: ${result.length}');
      return result;
    } catch (e) {
      debugPrint('[FaceService-Web] Error getting face descriptor: $e');
      return null;
    }
  }

  static Future<double> compareFaceDescriptors(
    List<dynamic> dbEmbedding,
    List<double> liveEmbedding,
  ) async {
    try {
      if (dbEmbedding.isEmpty || liveEmbedding.isEmpty) {
        debugPrint('[FaceService-Web] Empty embedding in comparison');
        return 1.0; // Max distance (completely different)
      }
      final distance = compareFacesJS(dbEmbedding.cast<double>(), liveEmbedding);
      debugPrint('[FaceService-Web] Comparison result: $distance');
      return distance;
    } catch (e) {
      debugPrint('[FaceService-Web] Error comparing faces: $e');
      return 1.0; // Return max distance on error
    }
  }

  static void dispose() {
    debugPrint('[FaceService-Web] Disposed');
  }
}
