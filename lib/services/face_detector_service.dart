import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceDetectorService {
  final FaceDetector _faceDetector;

  FaceDetectorService()
      : _faceDetector = FaceDetector(
          options: FaceDetectorOptions(
            enableContours: false, // تعطيل contours لتحسين الأداء
            enableLandmarks: true, // نحتاج landmarks للعينين فقط
            performanceMode:
                FaceDetectorMode.fast, // تغيير إلى fast بدلاً من accurate
          ),
        );

  Future<List<Face>> processImage(InputImage image) async {
    return await _faceDetector.processImage(image);
  }

  void dispose() {
    _faceDetector.close();
  }
}
