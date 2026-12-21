import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// In-app quickstart: how to add the ALPR SDK, a first recognition, the options and the usual problems.
/// The same content as the iOS demo's Quickstart, with the Flutter calls.
class QuickstartScreen extends StatelessWidget {
  const QuickstartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.background,
      body: Column(
        children: [
          const TitleBar(title: 'Quickstart'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Read vehicles and license plates on the device, in a photo or a camera frame.',
                  style: TextStyle(color: Colors.black54, fontSize: 15),
                ),
                const SizedBox(height: 20),
                const QuickstartStep(
                  number: 1,
                  title: 'Add the plugin',
                  children: [
                    Text('Add the qsvalpr plugin to pubspec.yaml. It includes the Android library and the iOS framework.'),
                    CodeBlock(
                      text: 'dependencies:\n  qsvalpr:\n    path: ../qsvalpr',
                    ),
                    Text(
                      'Put your license in the app. It is checked when the engine is created, for this app\'s '
                      'application ID (Android) or bundle identifier (iOS).',
                    ),
                  ],
                ),
                const QuickstartStep(
                  number: 2,
                  title: 'Recognize a photo',
                  children: [
                    Text('Create the engine once. Recognition runs off the UI thread.'),
                    CodeBlock(
                      text: r'''import 'package:qsvalpr/qsvalpr.dart';

final alpr = await Alpr.create(license: licenseText);   // from your app's licence
final result = await alpr.recognize(photoBytes);

for (final plate in result.plates) {
  print('${plate.text} ${plate.country ?? '-'}');
}''',
                    ),
                  ],
                ),
                const QuickstartStep(
                  number: 3,
                  title: 'Choose what to read',
                  children: [
                    Text('Detection and plate reading always run. The vehicle and plate details are optional.'),
                    CodeBlock(
                      text: '''final result = await alpr.recognize(
  photoBytes,
  options: const AlprOptions(
    color: true,
    makeModel: true,
    bodyStyle: false,
    country: false,
    plateScope: PlateScope.inVehicle,
  ),
);''',
                    ),
                  ],
                ),
                const QuickstartStep(
                  number: 4,
                  title: 'Live camera frames',
                  children: [
                    Text(
                      'Send one camera frame at a time with recognizeFrame, as the camera plugin delivers it '
                      '(BGRA on iOS, YUV on Android). Drop frames that arrive while the previous one is still being read.',
                    ),
                  ],
                ),
                const QuickstartStep(
                  number: 5,
                  title: 'Thresholds',
                  children: [
                    BulletList(items: [
                      'score (default 0.5): minimum detection score. Higher finds fewer objects.',
                      'minRecognitionScore (0.1): plates with a lower reading score are dropped.',
                    ]),
                  ],
                ),
                const QuickstartStep(
                  number: 6,
                  title: 'Region',
                  children: [
                    Text(
                      'Recognize only part of the image. The four values are fractions (0 to 1) of the width and height. '
                      'A vehicle is kept when it touches the region, and plates are read only from kept vehicles. '
                      'Leave region out to read the whole image.',
                    ),
                    CodeBlock(
                      text: '''final result = await alpr.recognize(
  photoBytes,
  region: const AlprRegion(left: 0.2, top: 0.4, right: 0.8, bottom: 1.0),
);''',
                    ),
                  ],
                ),
                const QuickstartStep(
                  number: 7,
                  title: 'Troubleshooting',
                  children: [
                    BulletList(items: [
                      'Plugin not found: run flutter pub get, and check the path in pubspec.yaml.',
                      'License error (AlprLicenseException): the licence is missing, is for another application ID or bundle identifier, or has expired. The message says which.',
                      'The camera does not open: allow the camera for the app. The iOS Simulator has no camera; test live recognition on a device.',
                      'No plates found: lower score, or use a photo where the plate is larger.',
                      'Slow frames: turn off the options you do not need.',
                    ]),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One numbered step with a title and its content.
class QuickstartStep extends StatelessWidget {
  const QuickstartStep({super.key, required this.number, required this.title, required this.children});

  final int number;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Brand.surfaceVariant, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: Brand.bright, shape: BoxShape.circle),
                child: Text('$number', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
            ],
          ),
          const SizedBox(height: 10),
          DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// A monospaced code sample that scrolls sideways when it is wider than the screen.
class CodeBlock extends StatelessWidget {
  const CodeBlock({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: Text(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      ),
    );
  }
}

class BulletList extends StatelessWidget {
  const BulletList({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        for (final item in items)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('•  '),
              Expanded(child: Text(item)),
            ],
          ),
      ],
    );
  }
}
