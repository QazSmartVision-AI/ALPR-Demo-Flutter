import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'alpr_engine.dart';
import 'brand.dart';
import 'live_screen.dart';
import 'quickstart_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

/// Home: live camera, a photo from the gallery, the quickstart, and the licence state.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  LicenseStatus _license = const LicenseStatus(LicenseState.checking);

  @override
  void initState() {
    super.initState();
    AlprEngine.checkLicense().then((status) {
      if (mounted) setState(() => _license = status);
    });
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final Uint8List bytes = await file.readAsBytes();
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(photo: bytes)));
  }

  void _push(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(onSettings: () => _push(const SettingsScreen())),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  HomeCard(
                    icon: Icons.photo_camera,
                    title: 'Live camera',
                    subtitle: 'Read vehicles and plates from the camera',
                    onTap: () => _push(const LiveScreen()),
                  ),
                  const SizedBox(height: 12),
                  HomeCard(
                    icon: Icons.photo_library_outlined,
                    title: 'Gallery',
                    subtitle: 'Choose a photo with vehicles or plates',
                    onTap: _pickPhoto,
                  ),
                  const SizedBox(height: 12),
                  HomeCard(
                    icon: Icons.menu_book,
                    title: 'Quickstart',
                    subtitle: 'How to add the SDK and read a first result',
                    onTap: () => _push(const QuickstartScreen()),
                  ),
                  const SizedBox(height: 12),
                  LicenseCard(status: _license),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Brand.primary, Brand.bright],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BrandLine(),
                const Spacer(),
                IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.settings, color: Colors.white),
                  onPressed: onSettings,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'ALPR Demo',
              style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'On-device vehicle and license plate recognition',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

/// One home card: an icon in a circle, the title and a subtitle, with a chevron.
class HomeCard extends StatelessWidget {
  const HomeCard({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Brand.surfaceVariant,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: Brand.primaryContainer, shape: BoxShape.circle),
                child: Icon(icon, color: Brand.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(color: Colors.black54, fontSize: 14)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black54),
            ],
          ),
        ),
      ),
    );
  }
}

/// The License card: whether the SDK accepted the licence for this app.
class LicenseCard extends StatelessWidget {
  const LicenseCard({super.key, required this.status});

  final LicenseStatus status;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String text) = switch (status.state) {
      LicenseState.checking => (Icons.hourglass_empty, Colors.black54, 'Checking…'),
      LicenseState.active => (Icons.verified_user, Colors.green, 'Activated'),
      LicenseState.missing => (Icons.key, Colors.orange, 'No license · add one to the app'),
      LicenseState.failed => (Icons.gpp_bad, Colors.red, 'Not activated · ${status.message}'),
    };
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Brand.surfaceVariant, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('License', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
                const SizedBox(height: 2),
                Text(text, style: TextStyle(color: color, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
