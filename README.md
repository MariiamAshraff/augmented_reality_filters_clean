# augmented_reality_filters

Camera AR filters built with Flutter + ML Kit face detection.

## camera_awesome + ML Kit (simple, practical)

Best if you want:

- Face detection with ML Kit
- Simple 2D filters (PNG overlays)
- Stick images on faces (glasses, masks, stickers)
- No ARCore required → works on all devices

### Dependencies

Add `camerawesome` for the camera preview/stream and keep ML Kit for detection:

```yaml
dependencies:
	camerawesome: ^1.4.0
	google_mlkit_face_detection: ^0.13.1
	google_mlkit_commons: ^0.11.0
```

### Minimal wiring

```dart
class CameraAwesomeWithFilters extends StatefulWidget {
	const CameraAwesomeWithFilters({super.key});
	@override
	State<CameraAwesomeWithFilters> createState() => _CameraAwesomeWithFiltersState();
}

class _CameraAwesomeWithFiltersState extends State<CameraAwesomeWithFilters> {
	final _detector = FaceDetector(
		options: FaceDetectorOptions(
			performanceMode: FaceDetectorMode.fast,
			enableLandmarks: true,
		),
	);

	final ValueNotifier<List<Face>> _faces = ValueNotifier([]);

	@override
	Widget build(BuildContext context) {
		return CameraAwesomeBuilder.custom(
			sensorConfig: SensorConfig.single(
				sensor: Sensor.position(SensorPosition.front),
				flashMode: FlashMode.none,
			),
			aspectRatio: CameraAspectRatios.ratio_16_9,
			previewBuilder: (context, preview) => Stack(
				fit: StackFit.expand,
				children: [
					preview,
					ValueListenableBuilder<List<Face>>(
						valueListenable: _faces,
						builder: (_, faces, __) => CustomPaint(
							painter: FacePainter(
								faces: faces,
								imageSize: const Size(640, 480), // same as analysis size
								widgetSize: MediaQuery.of(context).size,
								activeFilter: FilterProvider.instance.activeFilter,
								filterImage: FilterProvider.instance
										.getFilterImage(FilterProvider.instance.activeFilter?.id ?? ''),
								isFrontCamera: true,
							),
						),
					),
				],
			),
			onImageForAnalysis: (image) async {
				final input = _toInputImage(image);
				if (input == null) return;
				_faces.value = await _detector.processImage(input);
			},
			imageAnalysisConfig: AnalysisConfig(
				androidOptions: const AndroidAnalysisOptions.nv21(
					width: 640,
					maxFramesPerSecond: 15,
				),
				cupertinoOptions: const CupertinoAnalysisOptions.bgra8888(
					width: 640,
					maxFramesPerSecond: 15,
				),
			),
			saveConfig: SaveConfig.photo(),
		);
	}

	InputImage? _toInputImage(AnalysisImage image) {
		final rotation = InputImageRotationValue.fromRawValue(image.rotation) ??
				InputImageRotation.rotation0deg;
		final format = InputImageFormatValue.fromRawValue(image.format.raw) ??
				InputImageFormat.nv21;

		return InputImage.fromBytes(
			bytes: image.planes[0].bytes,
			metadata: InputImageMetadata(
				size: Size(image.width.toDouble(), image.height.toDouble()),
				rotation: rotation,
				format: format,
				bytesPerRow: image.planes[0].bytesPerRow,
			),
		);
	}

	@override
	void dispose() {
		_detector.close();
		_faces.dispose();
		super.dispose();
	}
}
```

Key points:

- `CameraAwesomeBuilder.custom` gives you the preview plus a stream of `AnalysisImage` frames for ML Kit.
- Use `FaceDetectorMode.fast` and small analysis resolution (e.g., 640px width) to keep FPS high.
- Reuse the existing `FacePainter`/`FilterProvider` to draw PNG overlays on detected faces.
- No ARCore or ARKit is needed; ML Kit face detection works on-device.

### Extras

- To capture a photo, call `state.takePicture()` from camerawesome and save the file like the existing camera flow.
- You can keep the current gallery flow (`SharedPreferences` + file copy) unchanged.
- If you see mirrored overlays, flip X positions for the front sensor (already handled in `FacePainter`).
