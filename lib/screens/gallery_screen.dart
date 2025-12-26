import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});
  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<String> photoPaths = [];

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? saved = prefs.getStringList('captured_photos');
    if (saved != null) {
      setState(() {
        photoPaths = saved.reversed.toList(); // أحدث صورة الأول
      });
    }
  }

  Future<void> _clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('captured_photos');
    for (var path in photoPaths) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
    setState(() => photoPaths.clear());
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم مسح كل الصور')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('معرض الصور'),
        actions: photoPaths.isNotEmpty
            ? [
                IconButton(
                  icon: const Icon(Icons.delete_forever),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('مسح كل الصور؟'),
                      content: const Text('هتمسح كل الصور نهائيًا'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('لا')),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _clearAll();
                          },
                          child: const Text('أيوة',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: photoPaths.isEmpty
          ? const Center(
              child: Text('مفيش صور لسه', style: TextStyle(fontSize: 22)))
          : GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: photoPaths.length,
              itemBuilder: (_, i) {
                final path = photoPaths[i];
                return GestureDetector(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => FullPhotoScreen(path: path))),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(path), fit: BoxFit.cover),
                  ),
                );
              },
            ),
    );
  }
}

class FullPhotoScreen extends StatelessWidget {
  final String path;
  const FullPhotoScreen({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: Center(child: Image.file(File(path))),
    );
  }
}
