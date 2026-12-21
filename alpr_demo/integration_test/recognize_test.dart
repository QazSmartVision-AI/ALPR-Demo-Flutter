import 'package:alpr_demo/license.dart';
import 'package:qsvalpr/qsvalpr.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reads the plate of the sample photo on the device', (tester) async {
    final photo = (await rootBundle.load('assets/samples/lic_us_1280x720.jpg')).buffer.asUint8List();
    final alpr = await Alpr.create(license: demoLicense());

    final result = await alpr.recognize(photo, options: AlprOptions.all);
    expect(result.plates.map((p) => p.text), contains('3PEDLM4'));
    expect(result.vehicles, isNotEmpty);
    expect(result.vehicles.first.color, isNotNull);

    final inside = await alpr.recognize(photo, region: const AlprRegion(left: 0, top: 0, right: 1, bottom: 1));
    expect(inside.plates.map((p) => p.text), contains('3PEDLM4'));

    await alpr.close();
  });
}
