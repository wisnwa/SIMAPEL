import 'package:flutter/foundation.dart' show debugPrint;
import 'js_face_api.dart';

class FaceRecognitionService {
  static Future<void> initMobile() async {
    debugPrint('FaceRecognitionService web: initMobile no-op');
  }

  static Future<List<double>?> getFaceEmbedding(String base64Image) async {
    return await getFaceDescriptorJS(base64Image);
  }

  static Future<double> compareFaceDescriptors(
    List<dynamic> dbEmbedding,
    List<double> liveEmbedding,
  ) async {
    return compareFacesJS(dbEmbedding.cast<double>(), liveEmbedding);
  }

  static void dispose() {}
}
