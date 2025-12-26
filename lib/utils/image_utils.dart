import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:camerawesome/camerawesome_plugin.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// مجموعة من الدوال المساعدة لمعالجة الصور في تطبيق AR Filters
class ImageUtils {
  /// تحويل AnalysisImage (من camerawesome) إلى InputImage لـ ML Kit
  static InputImage? analysisImageToInputImage(AnalysisImage image) {
    try {
      Uint8List? bytes;
      int? bytesPerRow;
      InputImageFormat? format;

      image.when(
        nv21: (img) {
          bytes = img.bytes;
          bytesPerRow = img.planes.first.bytesPerRow;
          format = InputImageFormat.nv21;
        },
        bgra8888: (img) {
          final buffer = BytesBuilder();
          for (final p in img.planes) {
            buffer.add(p.bytes);
          }
          bytes = buffer.toBytes();
          bytesPerRow = img.planes.first.bytesPerRow;
          format = InputImageFormat.bgra8888;
        },
        jpeg: (img) {
          bytes = img.bytes;
          bytesPerRow = img.width;
          format = InputImageFormat.nv21;
        },
        yuv420: (img) {
          bytes = img.planes.first.bytes;
          bytesPerRow = img.planes.first.bytesPerRow;
          format = InputImageFormat.yuv420;
        },
      );

      if (bytes == null || bytesPerRow == null || format == null) {
        return null;
      }

      return InputImage.fromBytes(
        bytes: bytes!,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: _mapRotation(image.rotation),
          format: format!,
          bytesPerRow: bytesPerRow!,
        ),
      );
    } catch (e) {
      debugPrint('Error converting AnalysisImage: $e');
      return null;
    }
  }

  static InputImageRotation _mapRotation(InputAnalysisImageRotation rotation) {
    switch (rotation) {
      case InputAnalysisImageRotation.rotation90deg:
        return InputImageRotation.rotation90deg;
      case InputAnalysisImageRotation.rotation180deg:
        return InputImageRotation.rotation180deg;
      case InputAnalysisImageRotation.rotation270deg:
        return InputImageRotation.rotation270deg;
      case InputAnalysisImageRotation.rotation0deg:
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  /// حساب مقياس الإحداثيات من حجم الصورة إلى حجم الويدجت
  static Rect scaleRect(Rect rect, Size imageSize, Size widgetSize) {
    final scaleX = widgetSize.width / imageSize.width;
    final scaleY = widgetSize.height / imageSize.height;

    return Rect.fromLTRB(
      rect.left * scaleX,
      rect.top * scaleY,
      rect.right * scaleX,
      rect.bottom * scaleY,
    );
  }

  /// حساب مقياس نقطة من حجم الصورة إلى حجم الويدجت
  static Offset scalePoint(Offset point, Size imageSize, Size widgetSize) {
    final scaleX = widgetSize.width / imageSize.width;
    final scaleY = widgetSize.height / imageSize.height;

    return Offset(
      point.dx * scaleX,
      point.dy * scaleY,
    );
  }

  /// حساب المسافة بين نقطتين
  static double distanceBetween(Offset p1, Offset p2) {
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// الحصول على مستطيل الفلتر بناءً على العينين (أكثر دقة)
  static Rect? getFilterRectFromEyes(
    Face face,
    Size imageSize,
    Size widgetSize, {
    double widthMultiplier = 2.5,
    double heightRatio = 0.5,
    bool isFrontCamera = true,
  }) {
    final leftEye = face.landmarks[FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[FaceLandmarkType.rightEye];

    if (leftEye == null || rightEye == null) return null;
    final eyeDistance = distanceBetween(
      Offset(leftEye.position.x.toDouble(), leftEye.position.y.toDouble()),
      Offset(rightEye.position.x.toDouble(), rightEye.position.y.toDouble()),
    );
    final centerX = (leftEye.position.x + rightEye.position.x) / 2;
    final centerY = (leftEye.position.y + rightEye.position.y) / 2;

    // احسب الـ scale مع تعويض الـ crop المستخدم في الـ preview
    final scale = math.max(
      widgetSize.width / imageSize.width,
      widgetSize.height / imageSize.height,
    );
    final scaledWidth = imageSize.width * scale;
    final scaledHeight = imageSize.height * scale;
    final dx = (widgetSize.width - scaledWidth) / 2;
    final dy = (widgetSize.height - scaledHeight) / 2;

    final scaledCenter = Offset(
      centerX * scale + dx,
      centerY * scale + dy,
    );

    final scaledWidthFromEyes = eyeDistance * widthMultiplier * scale;

    return Rect.fromCenter(
      center: scaledCenter,
      width: scaledWidthFromEyes,
      height: scaledWidthFromEyes * heightRatio,
    );
  }

  /// الحصول على مستطيل الفلتر بناءً على bounding box الوجه
  static Rect getFilterRectFromBoundingBox(
    Rect boundingBox,
    Size imageSize,
    Size widgetSize, {
    double widthRatio = 0.8,
    double heightRatio = 0.4,
    bool isFrontCamera = true,
  }) {
    final scale = math.max(
      widgetSize.width / imageSize.width,
      widgetSize.height / imageSize.height,
    );
    final scaledWidth = imageSize.width * scale;
    final scaledHeight = imageSize.height * scale;
    final dx = (widgetSize.width - scaledWidth) / 2;
    final dy = (widgetSize.height - scaledHeight) / 2;

    final scaledRect = Rect.fromLTRB(
      boundingBox.left * scale + dx,
      boundingBox.top * scale + dy,
      boundingBox.right * scale + dx,
      boundingBox.bottom * scale + dy,
    );

    return Rect.fromCenter(
      center: scaledRect.center,
      width: scaledRect.width * widthRatio,
      height: scaledRect.height * heightRatio,
    );
  }

  /// التحقق من وجود landmarks معينة
  static bool hasRequiredLandmarks(Face face, List<FaceLandmarkType> required) {
    for (var type in required) {
      if (face.landmarks[type] == null) return false;
    }
    return true;
  }

  /// حفظ صورة من Widget إلى ملف
  static Future<File?> captureWidgetAsImage(
    GlobalKey key,
    String savePath,
  ) async {
    try {
      RenderRepaintBoundary boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) return null;

      final file = File(savePath);
      await file.writeAsBytes(byteData.buffer.asUint8List());

      return file;
    } catch (e) {
      debugPrint('Error capturing widget as image: $e');
      return null;
    }
  }

  /// تنسيق حجم الملف لعرضه للمستخدم
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
