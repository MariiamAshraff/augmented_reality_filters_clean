import 'dart:async';
import 'dart:ui' as ui;
import 'package:camerawesome/camerawesome_plugin.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../filters/filter_models.dart';
import '../providers/filter_provider.dart';
import '../services/face_detector_service.dart';
import '../utils/image_utils.dart';
import '../widgets/face_painter.dart';
import '../widgets/filter_carousel.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final FaceDetectorService _faceService = FaceDetectorService();
  final ValueNotifier<List<Face>> _faces = ValueNotifier<List<Face>>([]);
  Timer? _throttle;
  Size _analysisImageSize = const Size(640, 480);
  bool _isFrontCamera = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _throttle?.cancel();
    _faces.dispose();
    _faceService.dispose();
    super.dispose();
  }

  Future<void> _onCaptureEvent(MediaCapture event) async {
    if (!event.isPicture || event.status != MediaCaptureStatus.success) {
      return;
    }

    String? path;
    event.captureRequest.when(
      single: (single) => path = single.file?.path,
      multiple: (multiple) {
        if (multiple.fileBySensor.isNotEmpty) {
          path = multiple.fileBySensor.values.first?.path;
        }
      },
    );

    if (path == null) return;

    final prefs = await SharedPreferences.getInstance();
    final List<String> list = prefs.getStringList('captured_photos') ?? [];
    list.add(path!);
    await prefs.setStringList('captured_photos', list);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ الصورة في المعرض'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _onImageForAnalysis(AnalysisImage image) async {
    if (_throttle?.isActive ?? false) return;
    _throttle = Timer(const Duration(milliseconds: 100), () {});

    _analysisImageSize = image.croppedSize;

    final input = ImageUtils.analysisImageToInputImage(image);
    if (input == null) return;

    try {
      final faces = await _faceService.processImage(input);
      _faces.value = faces;
      if (faces.isNotEmpty) {
        debugPrint('Detected ${faces.length} face(s)');
      }
    } catch (e) {
      debugPrint('Error processing image: $e');
    }
  }

  Future<void> _takePhoto(PhotoCameraState state) async {
    if (_saving) return;
    try {
      _saving = true;
      await state.takePhoto();
    } catch (e) {
      debugPrint('Error capturing photo: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في حفظ الصورة: $e')),
        );
      }
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return CameraAwesomeBuilder.custom(
      saveConfig: SaveConfig.photo(),
      sensorConfig: SensorConfig.single(
        sensor: Sensor.position(SensorPosition.front),
        flashMode: FlashMode.none,
        aspectRatio: CameraAspectRatios.ratio_16_9,
      ),
      imageAnalysisConfig: AnalysisConfig(
        androidOptions: const AndroidAnalysisOptions.nv21(width: 640),
        cupertinoOptions: const CupertinoAnalysisOptions.bgra8888(),
        maxFramesPerSecond: 15,
      ),
      onImageForAnalysis: _onImageForAnalysis,
      onMediaCaptureEvent: _onCaptureEvent,
      builder: (state, preview) {
        _isFrontCamera = preview.sensor?.position == SensorPosition.front;

        return state.when(
          onPreparingCamera: (_) => const Center(
            child: CircularProgressIndicator(),
          ),
          onPhotoMode: (photoState) => _buildCameraUI(
            preview: preview,
            onCapture: () => _takePhoto(photoState),
          ),
          onVideoMode: (_) => _buildCameraUI(
            preview: preview,
            onCapture: null,
          ),
          onVideoRecordingMode: (_) => _buildCameraUI(
            preview: preview,
            onCapture: null,
          ),
        );
      },
    );
  }

  Widget _buildCameraUI({
    required AnalysisPreview preview,
    required VoidCallback? onCapture,
  }) {
    final filterProvider = Provider.of<FilterProvider>(context);
    final activeFilter = filterProvider.activeFilter;
    final ui.Image? filterImage = activeFilter != null
        ? filterProvider.getFilterImage(activeFilter.id)
        : null;
    final screenSize = MediaQuery.of(context).size;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Back button
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 10,
          child: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),

        // Face filter overlay
        ValueListenableBuilder<List<Face>>(
          valueListenable: _faces,
          builder: (_, faces, __) => CustomPaint(
            size: screenSize,
            painter: FacePainter(
              faces: faces,
              imageSize: _analysisImageSize,
              widgetSize: screenSize,
              activeFilter: activeFilter,
              filterImage: filterImage,
              isFrontCamera: _isFrontCamera,
            ),
          ),
        ),

        // Filter name badge
        if (activeFilter != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 60,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade600, Colors.blue.shade600],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Text(
                  activeFilter.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

        // Bottom controls
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withOpacity(0.8),
                  Colors.transparent,
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 40),
                FilterCarousel(
                  filters: defaultFilters,
                  onSelected: (f) =>
                      Provider.of<FilterProvider>(context, listen: false)
                          .setActive(f.id == 'none' ? null : f),
                ),
                const SizedBox(height: 20),
                Container(
                  margin: const EdgeInsets.only(bottom: 40),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.purple.shade600, Colors.blue.shade600],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: FloatingActionButton.large(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    onPressed: onCapture,
                    child: const Icon(Icons.camera_alt, size: 40),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
