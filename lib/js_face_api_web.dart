import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('getFaceDescriptor')
external JSPromise _getFaceDescriptorJS(JSString base64Image);

@JS('compareFaces')
external JSNumber _compareFacesJS(JSArray desc1, JSArray desc2);

@JS('fixIOSCameraPreview')
external void fixIOSCameraPreviewJS();

@JS('hideCameraPreview')
external void hideCameraPreviewJS();

Future<List<double>?> getFaceDescriptorJS(String base64Image) async {
  final result = await _getFaceDescriptorJS(base64Image.toJS).toDart;
  if (result == null || result.isUndefinedOrNull) return null;
  final jsArray = result as JSArray;
  final emb = <double>[];
  for (int i = 0; i < jsArray.length; i++) {
    emb.add((jsArray.getProperty(i.toJS) as JSNumber).toDartDouble);
  }
  return emb;
}

double compareFacesJS(List<double> desc1, List<double> desc2) {
  final jsDesc1 = JSArray.withLength(desc1.length);
  for (int i = 0; i < desc1.length; i++) {
    jsDesc1.setProperty(i.toJS, desc1[i].toJS);
  }
  final jsDesc2 = JSArray.withLength(desc2.length);
  for (int i = 0; i < desc2.length; i++) {
    jsDesc2.setProperty(i.toJS, desc2[i].toJS);
  }
  return _compareFacesJS(jsDesc1, jsDesc2).toDartDouble;
}
