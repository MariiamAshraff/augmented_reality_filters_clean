import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:augmented_reality_filters/filters/filter_models.dart';

class FilterProvider extends ChangeNotifier {
  FilterModel? activeFilter;
  final Map<String, ui.Image> _loadedImages = {};
  bool _isLoading = false;
  bool _initialized = false;

  FilterProvider(); // إزالة التحميل من constructor

  // دالة للتهيئة يتم استدعاؤها بعد runApp
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await _preloadFilterImages();
  }

  Future<void> _preloadFilterImages() async {
    _isLoading = true;
    notifyListeners();

    for (var filter in defaultFilters) {
      if (filter.assetPath.isNotEmpty) {
        try {
          final image = await _loadImage(filter.assetPath);
          _loadedImages[filter.id] = image;
          debugPrint('✅ Loaded filter: ${filter.id}');
        } catch (e) {
          debugPrint('❌ Error loading filter ${filter.id}: $e');
        }
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<ui.Image> _loadImage(String path) async {
    final data = await rootBundle.load(path);
    final bytes = data.buffer.asUint8List();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  ui.Image? getFilterImage(String filterId) {
    return _loadedImages[filterId];
  }

  void setActive(FilterModel? filter) {
    activeFilter = filter;
    notifyListeners();
  }

  bool get isLoading => _isLoading;

  static late FilterProvider instance;
}
