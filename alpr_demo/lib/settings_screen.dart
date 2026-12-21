import 'package:material_ui/material_ui.dart';

import 'app_settings.dart';
import 'brand.dart';

/// Settings: which vehicle and plate details to read, and the recognition thresholds.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AppSettings _s = AppSettings();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    AppSettings.load().then((loaded) {
      if (!mounted) return;
      setState(() {
        _s
          ..color = loaded.color
          ..makeModel = loaded.makeModel
          ..bodyStyle = loaded.bodyStyle
          ..country = loaded.country
          ..inVehicleOnly = loaded.inVehicleOnly
          ..score = loaded.score
          ..minRecognitionScore = loaded.minRecognitionScore;
        _loaded = true;
      });
    });
  }

  void _changed(VoidCallback change) {
    setState(change);
    _s.save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.background,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Brand.primary,
        foregroundColor: Colors.white,
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const _Header('Vehicle'),
                SwitchListTile(
                  title: const Text('Colour'),
                  value: _s.color,
                  onChanged: (v) => _changed(() => _s.color = v),
                ),
                SwitchListTile(
                  title: const Text('Make and model'),
                  value: _s.makeModel,
                  onChanged: (v) => _changed(() => _s.makeModel = v),
                ),
                SwitchListTile(
                  title: const Text('Body style'),
                  value: _s.bodyStyle,
                  onChanged: (v) => _changed(() => _s.bodyStyle = v),
                ),
                const _Footer('Details read for each vehicle. Detection of vehicles and plates always runs.'),
                const _Header('Plate'),
                SwitchListTile(
                  title: const Text('Country'),
                  value: _s.country,
                  onChanged: (v) => _changed(() => _s.country = v),
                ),
                SwitchListTile(
                  title: const Text('Only plates on a vehicle'),
                  subtitle: const Text('Drops plates that are not inside a detected vehicle.'),
                  value: _s.inVehicleOnly,
                  onChanged: (v) => _changed(() => _s.inVehicleOnly = v),
                ),
                const _Header('Thresholds'),
                _Slider(
                  label: 'Vehicle and plate detection',
                  value: _s.score,
                  min: 0.1,
                  max: 0.9,
                  onChanged: (v) => _changed(() => _s.score = v),
                ),
                _Slider(
                  label: 'Minimum reading confidence',
                  value: _s.minRecognitionScore,
                  min: 0,
                  max: 0.5,
                  onChanged: (v) => _changed(() => _s.minRecognitionScore = v),
                ),
                const _Footer(
                  'Higher detection values find fewer objects. Higher reading values hide uncertain plate text.',
                ),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: () => _changed(_s.resetToDefaults),
                  child: const Text('Reset to defaults'),
                ),
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, color: Brand.primary)),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Text(text, style: const TextStyle(fontSize: 12, color: Colors.black54)),
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({required this.label, required this.value, required this.min, required this.max, required this.onChanged});

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 8),
          child: Text('$label: ${value.toStringAsFixed(2)}'),
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: ((max - min) / 0.05).round(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
