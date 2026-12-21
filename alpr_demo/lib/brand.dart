import 'package:material_ui/material_ui.dart';

/// The QazSmartVision.AI brand colours, as in the iOS and Android ALPR demos.
class Brand {
  static const primary = Color(0xFF0A2A5C);
  static const bright = Color(0xFF2F74E0);
  static const primaryContainer = Color(0xFFD8E2FF);
  static const surfaceVariant = Color(0xFFE0E2EC);
  static const background = Color(0xFFF8F9FF);
  static const vehicleBox = Color(0xFF2F74E0);
  static const plateBox = Color(0xFFFFAA00);
}

/// The logo, then QazSmartVision.AI, for the home header.
class BrandLine extends StatelessWidget {
  const BrandLine({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset('assets/images/logo.png', width: 40, height: 40),
        ),
        const SizedBox(width: 10),
        const Text(
          'QazSmartVision.AI',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ],
    );
  }
}

/// The title bar of the result and live screens: back button, logo, screen title and an optional settings button.
class TitleBar extends StatelessWidget {
  const TitleBar({super.key, required this.title, this.onSettings});

  final String title;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Brand.primary,
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.chevron_left, color: Colors.white, size: 30),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/images/logo.png', width: 32, height: 32),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
              ),
            ),
            if (onSettings != null)
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings, color: Colors.white),
                onPressed: onSettings,
              ),
          ],
        ),
      ),
    );
  }
}
