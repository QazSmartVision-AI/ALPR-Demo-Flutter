import 'package:qsvalpr/qsvalpr.dart';

import 'license.dart';

/// What the home screen's License card shows.
enum LicenseState { checking, active, missing, failed }

class LicenseStatus {
  const LicenseStatus(this.state, [this.message = '']);

  final LicenseState state;
  final String message;
}

/// One shared engine for the demo: loading the models takes a moment, so every screen reuses it.
/// The licence is checked when the engine is created; a failed check leaves no engine, so the next call checks again.
class AlprEngine {
  AlprEngine._();

  static Future<Alpr>? _engine;

  static Future<Alpr> get() => _engine ??= _create();

  static Future<Alpr> _create() async {
    try {
      return await Alpr.create(license: demoLicense(), threads: 4);
    } catch (_) {
      _engine = null;
      rethrow;
    }
  }

  /// Creates the engine (which checks the licence) and reports the result for the License card.
  static Future<LicenseStatus> checkLicense() async {
    try {
      await get();
      return const LicenseStatus(LicenseState.active);
    } on AlprLicenseException catch (e) {
      return LicenseStatus(LicenseState.failed, e.message);
    } catch (e) {
      return LicenseStatus(LicenseState.failed, e.toString());
    }
  }
}
