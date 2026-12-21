import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:qsvalpr/qsvalpr.dart';

import 'alpr_engine.dart';
import 'app_settings.dart';
import 'box_overlay.dart';
import 'brand.dart';
import 'details.dart';
import 'settings_screen.dart';

/// Shows the photo chosen in the gallery, with its vehicles and plates recognized.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.photo});

  final Uint8List photo;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  AlprResult? _result;
  String? _failure;

  @override
  void initState() {
    super.initState();
    _recognize();
  }

  Future<void> _recognize() async {
    setState(() {
      _result = null;
      _failure = null;
    });
    try {
      final settings = await AppSettings.load();
      final alpr = await AlprEngine.get();
      final result = await alpr.recognize(widget.photo, options: settings.options, thresholds: settings.thresholds);
      if (mounted) setState(() => _result = result);
    } on AlprLicenseException catch (e) {
      if (mounted) setState(() => _failure = 'License: ${e.message}');
    } catch (e) {
      if (mounted) setState(() => _failure = e.toString());
    }
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    // Settings may have changed: read the photo again with them.
    if (mounted) _recognize();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      backgroundColor: Brand.background,
      body: Column(
        children: [
          TitleBar(title: 'Gallery', onSettings: _openSettings),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (result != null)
                  _Annotated(photo: widget.photo, result: result)
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(widget.photo, fit: BoxFit.contain),
                  ),
                const SizedBox(height: 16),
                if (_failure != null)
                  Text(_failure!, style: const TextStyle(color: Colors.red))
                else if (result != null)
                  SelectableText(
                    summary(result),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.35),
                  )
                else
                  const Row(
                    children: [
                      SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Text('Recognizing…'),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The picture with the vehicle and plate boxes drawn on it, scaled to fit the width.
class _Annotated extends StatelessWidget {
  const _Annotated({required this.photo, required this.result});

  final Uint8List photo;
  final AlprResult result;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: result.width / result.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(photo, fit: BoxFit.fill, gaplessPlayback: true),
            CustomPaint(painter: BoxOverlay(result: result, fill: false)),
          ],
        ),
      ),
    );
  }
}
