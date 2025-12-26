import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:augmented_reality_filters/filters/filter_models.dart';
import 'package:augmented_reality_filters/utils/image_utils.dart';

class FacePainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final Size widgetSize;
  final FilterModel? activeFilter;
  final ui.Image? filterImage;
  final bool isFrontCamera;

  FacePainter({
    required this.faces,
    required this.imageSize,
    required this.widgetSize,
    this.activeFilter,
    this.filterImage,
    this.isFrontCamera = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (activeFilter == null || filterImage == null) return;
    if (faces.isEmpty) return;

    debugPrint('🎨 Drawing filter on ${faces.length} face(s)');
    debugPrint('📐 Image: $imageSize, Widget: $widgetSize');

    _drawFilter(canvas, faces, filterImage!);
  }

  void _drawFilter(Canvas canvas, List<Face> faces, ui.Image image) {
    for (var face in faces) {
      Rect? targetRect = ImageUtils.getFilterRectFromEyes(
        face,
        imageSize,
        widgetSize,
        widthMultiplier: 1.8,
        heightRatio: 0.6,
        isFrontCamera: isFrontCamera,
      );

      // Fallback إلى الـ bounding box لو landmarks مش متاحة
      targetRect ??= ImageUtils.getFilterRectFromBoundingBox(
        face.boundingBox,
        imageSize,
        widgetSize,
        widthRatio: 0.95,
        heightRatio: 0.6,
        isFrontCamera: isFrontCamera,
      );

      if (targetRect == null) continue;

      // للكاميرا الأمامية: عكس المحور X
      if (isFrontCamera) {
        targetRect = Rect.fromLTWH(
          widgetSize.width - targetRect.right,
          targetRect.top,
          targetRect.width,
          targetRect.height,
        );
      }

      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        targetRect,
        Paint()..filterQuality = FilterQuality.high,
      );
    }
  }

  @override
  bool shouldRepaint(covariant FacePainter oldDelegate) {
    return oldDelegate.faces != faces ||
        oldDelegate.activeFilter != activeFilter ||
        oldDelegate.filterImage != filterImage;
  }
}
