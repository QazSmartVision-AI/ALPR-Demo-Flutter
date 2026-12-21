import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'home_screen.dart';

void main() {
  runApp(const AlprDemoApp());
}

class AlprDemoApp extends StatelessWidget {
  const AlprDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALPR Demo',
      debugShowCheckedModeBanner: true,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Brand.primary)),
      home: const HomeScreen(),
    );
  }
}
