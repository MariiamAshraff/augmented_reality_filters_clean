import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:augmented_reality_filters/screens/home_screen.dart';
import 'package:augmented_reality_filters/providers/filter_provider.dart';

void main() async {
  // تهيئة Flutter bindings قبل أي شيء
  WidgetsFlutterBinding.ensureInitialized();

  final filterProvider = FilterProvider();
  FilterProvider.instance = filterProvider;

  // تحميل الفلاتر بعد التهيئة - مع await
  await filterProvider.initialize();

  runApp(
    ChangeNotifierProvider<FilterProvider>.value(
      value: filterProvider,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AR Filters App',
      theme: ThemeData.dark(),
      home: const HomeScreen(),
    );
  }
}
