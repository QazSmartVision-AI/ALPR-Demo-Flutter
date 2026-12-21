import 'package:qsvalpr/qsvalpr.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The settings the user changes on the Settings screen, saved between runs. The same choices as the iOS demo.
class AppSettings {
  static const defaultColor = false;
  static const defaultMakeModel = false;
  static const defaultBodyStyle = false;
  static const defaultCountry = false;
  static const defaultInVehicleOnly = false;
  static const defaultScore = 0.5;
  static const defaultMinRecognitionScore = 0.1;

  bool color = defaultColor;
  bool makeModel = defaultMakeModel;
  bool bodyStyle = defaultBodyStyle;
  bool country = defaultCountry;
  bool inVehicleOnly = defaultInVehicleOnly;
  double score = defaultScore;
  double minRecognitionScore = defaultMinRecognitionScore;

  AlprOptions get options => AlprOptions(
        color: color,
        makeModel: makeModel,
        bodyStyle: bodyStyle,
        country: country,
        plateScope: inVehicleOnly ? PlateScope.inVehicle : PlateScope.any,
      );

  AlprThresholds get thresholds => AlprThresholds(score: score, minRecognitionScore: minRecognitionScore);

  static const _prefix = 'alpr.';

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    final s = AppSettings();
    s.color = p.getBool('${_prefix}color') ?? defaultColor;
    s.makeModel = p.getBool('${_prefix}makeModel') ?? defaultMakeModel;
    s.bodyStyle = p.getBool('${_prefix}bodyStyle') ?? defaultBodyStyle;
    s.country = p.getBool('${_prefix}country') ?? defaultCountry;
    s.inVehicleOnly = p.getBool('${_prefix}inVehicleOnly') ?? defaultInVehicleOnly;
    s.score = p.getDouble('${_prefix}score') ?? defaultScore;
    s.minRecognitionScore = p.getDouble('${_prefix}minRecognitionScore') ?? defaultMinRecognitionScore;
    return s;
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('${_prefix}color', color);
    await p.setBool('${_prefix}makeModel', makeModel);
    await p.setBool('${_prefix}bodyStyle', bodyStyle);
    await p.setBool('${_prefix}country', country);
    await p.setBool('${_prefix}inVehicleOnly', inVehicleOnly);
    await p.setDouble('${_prefix}score', score);
    await p.setDouble('${_prefix}minRecognitionScore', minRecognitionScore);
  }

  void resetToDefaults() {
    color = defaultColor;
    makeModel = defaultMakeModel;
    bodyStyle = defaultBodyStyle;
    country = defaultCountry;
    inVehicleOnly = defaultInVehicleOnly;
    score = defaultScore;
    minRecognitionScore = defaultMinRecognitionScore;
  }
}
