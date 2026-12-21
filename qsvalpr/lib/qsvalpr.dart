import 'package:flutter/services.dart';

/// Vehicle and license plate recognition on the device, for Android and iOS.
///
/// Create one [Alpr], reuse it, and call [Alpr.recognize] for each image. Recognition runs off the
/// UI thread on the native side.
class Alpr {
  static const MethodChannel _channel = MethodChannel('qsvalpr');

  final int _handle;

  Alpr._(this._handle);

  /// Checks the license, then loads the models. Throws [AlprLicenseException] when the license is
  /// missing, invalid for this app, or expired.
  ///
  /// [threads] is the number of ncnn threads per model.
  static Future<Alpr> create({required String license, int threads = 4}) async {
    try {
      final handle = await _channel.invokeMethod<int>('create', {
        'license': license,
        'threads': threads,
      });
      return Alpr._(handle!);
    } on PlatformException catch (e) {
      throw _translate(e);
    }
  }

  /// Recognizes the vehicles and plates in an encoded image (JPEG or PNG bytes).
  ///
  /// [region] limits the recognition to part of the image. A vehicle is kept when it intersects the
  /// region, and plates are read only from kept vehicles. Leave it out to read the whole image.
  Future<AlprResult> recognize(
    Uint8List imageBytes, {
    AlprOptions options = const AlprOptions(),
    AlprThresholds thresholds = const AlprThresholds(),
    AlprRegion? region,
  }) async {
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('recognize', {
        'handle': _handle,
        'image': imageBytes,
        'color': options.color,
        'makeModel': options.makeModel,
        'bodyStyle': options.bodyStyle,
        'country': options.country,
        'plateScope': options.plateScope.name,
        'score': thresholds.score,
        'iou': thresholds.iou,
        'minRecognitionScore': thresholds.minRecognitionScore,
        'region': region?.toMap(),
      });
      return AlprResult._fromMap(map!);
    } on PlatformException catch (e) {
      throw _translate(e);
    }
  }

  /// Recognizes one camera frame. [format] is `bgra8888` (iOS) or `yuv420` (Android), as the camera plugin
  /// delivers it. [rotation] (0, 90, 180 or 270) and [mirror] bring the frame upright first. Boxes in the
  /// result are in the upright frame's pixels.
  Future<AlprResult> recognizeFrame({
    required String format,
    required int width,
    required int height,
    required List<AlprPlane> planes,
    int rotation = 0,
    bool mirror = false,
    AlprOptions options = const AlprOptions(),
    AlprThresholds thresholds = const AlprThresholds(),
    AlprRegion? region,
  }) async {
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('recognizeFrame', {
        'handle': _handle,
        'format': format,
        'width': width,
        'height': height,
        'planes': [for (final p in planes) p.toMap()],
        'rotation': rotation,
        'mirror': mirror,
        'color': options.color,
        'makeModel': options.makeModel,
        'bodyStyle': options.bodyStyle,
        'country': options.country,
        'plateScope': options.plateScope.name,
        'score': thresholds.score,
        'iou': thresholds.iou,
        'minRecognitionScore': thresholds.minRecognitionScore,
        'region': region?.toMap(),
      });
      return AlprResult._fromMap(map!);
    } on PlatformException catch (e) {
      throw _translate(e);
    }
  }

  /// Frees the native engine. Do not use this [Alpr] afterwards.
  Future<void> close() => _channel.invokeMethod<void>('close', {'handle': _handle});

  static Object _translate(PlatformException e) {
    switch (e.code) {
      case 'license':
        return AlprLicenseException(e.message ?? 'The license is not valid.');
      case 'invalid_argument':
        return ArgumentError(e.message);
      default:
        return AlprException(e.message ?? e.code);
    }
  }
}

/// The license is missing, invalid for this app's package name or bundle identifier, or expired.
class AlprLicenseException implements Exception {
  AlprLicenseException(this.message);
  final String message;

  @override
  String toString() => 'AlprLicenseException: $message';
}

/// Any other failure from the native engine, such as an image that cannot be read.
class AlprException implements Exception {
  AlprException(this.message);
  final String message;

  @override
  String toString() => 'AlprException: $message';
}

/// Where plates are read.
enum PlateScope {
  /// Every plate in the image (default).
  any,

  /// Only plates whose centre is inside a detected vehicle. Other plates are not read.
  inVehicle,
}

/// Which optional analyses run. Detection and plate reading always run.
class AlprOptions {
  const AlprOptions({
    this.color = false,
    this.makeModel = false,
    this.bodyStyle = false,
    this.country = false,
    this.plateScope = PlateScope.any,
  });

  /// Vehicle paint colour.
  final bool color;

  /// Vehicle make and model.
  final bool makeModel;

  /// Vehicle body style (sedan, SUV, ...).
  final bool bodyStyle;

  /// Plate country and region.
  final bool country;

  /// Read every plate, or only plates inside a detected vehicle.
  final PlateScope plateScope;

  /// Every analysis.
  static const AlprOptions all = AlprOptions(color: true, makeModel: true, bodyStyle: true, country: true);
}

/// The recognition thresholds. Each value must be between 0 and 1.
class AlprThresholds {
  const AlprThresholds({this.score = 0.5, this.iou = 0.5, this.minRecognitionScore = 0.1})
      : assert(score >= 0 && score <= 1, 'score must be between 0 and 1'),
        assert(iou >= 0 && iou <= 1, 'iou must be between 0 and 1'),
        assert(minRecognitionScore >= 0 && minRecognitionScore <= 1,
            'minRecognitionScore must be between 0 and 1');

  /// Minimum detection score. Higher finds fewer objects.
  final double score;

  /// Overlap threshold for suppressing duplicate boxes.
  final double iou;

  /// Plates whose reading score is lower are dropped.
  final double minRecognitionScore;
}

/// A rectangle to recognize in, as fractions (0 to 1) of the image's width and height.
class AlprRegion {
  const AlprRegion({required this.left, required this.top, required this.right, required this.bottom})
      : assert(left >= 0 && left <= 1 && top >= 0 && top <= 1 && right >= 0 && right <= 1 && bottom >= 0 && bottom <= 1,
            'region values must be between 0 and 1'),
        assert(right > left && bottom > top, 'right must be greater than left, and bottom greater than top');

  final double left;
  final double top;
  final double right;
  final double bottom;

  Map<String, double> toMap() => {'left': left, 'top': top, 'right': right, 'bottom': bottom};
}

/// A recognized label with its score. [make] and [model] are set only for the make and model result.
class AlprLabel {
  const AlprLabel({required this.label, required this.score, this.make, this.model});

  final String label;
  final double score;
  final String? make;
  final String? model;

  static AlprLabel? _fromMap(Object? value) {
    if (value == null) return null;
    final map = Map<String, Object?>.from(value as Map);
    return AlprLabel(
      label: map['label'] as String,
      score: (map['score'] as num).toDouble(),
      make: map['make'] as String?,
      model: map['model'] as String?,
    );
  }
}

/// A detected vehicle. Optional fields are null unless their option was on.
class AlprVehicle {
  const AlprVehicle({required this.bounds, required this.score, this.color, this.makeModel, this.bodyStyle});

  /// The box in full-image pixels.
  final Rect bounds;
  final double score;
  final AlprLabel? color;
  final AlprLabel? makeModel;
  final AlprLabel? bodyStyle;
}

/// A recognized plate.
class AlprPlate {
  const AlprPlate({
    required this.bounds,
    required this.score,
    required this.text,
    required this.recognitionScore,
    required this.needsReview,
    this.country,
    this.region,
    this.meanCharScore,
    this.minCharScore,
    this.originScore,
  });

  /// The box in full-image pixels.
  final Rect bounds;
  final double score;
  final String text;
  final double recognitionScore;
  final bool needsReview;
  final String? country;
  final String? region;

  /// Mean and lowest character scores of the reading, and the country's score. Null when not read.
  final double? meanCharScore;
  final double? minCharScore;
  final double? originScore;
}

/// The result of one [Alpr.recognize] call. Boxes are in the pixels of the image that was read.
class AlprResult {
  const AlprResult({
    required this.width,
    required this.height,
    required this.processingMs,
    required this.vehicles,
    required this.plates,
  });

  final int width;
  final int height;
  final int processingMs;
  final List<AlprVehicle> vehicles;
  final List<AlprPlate> plates;

  static AlprResult _fromMap(Map<String, Object?> map) {
    List<Map<String, Object?>> list(String key) =>
        (map[key] as List).map((e) => Map<String, Object?>.from(e as Map)).toList();

    Rect rect(Map<String, Object?> m) {
      final box = Map<String, Object?>.from(m['bounds'] as Map);
      return Rect.fromLTRB(
        (box['left'] as num).toDouble(),
        (box['top'] as num).toDouble(),
        (box['right'] as num).toDouble(),
        (box['bottom'] as num).toDouble(),
      );
    }

    return AlprResult(
      width: map['width'] as int,
      height: map['height'] as int,
      processingMs: map['processingMs'] as int,
      vehicles: list('vehicles')
          .map((v) => AlprVehicle(
                bounds: rect(v),
                score: (v['score'] as num).toDouble(),
                color: AlprLabel._fromMap(v['color']),
                makeModel: AlprLabel._fromMap(v['makeModel']),
                bodyStyle: AlprLabel._fromMap(v['bodyStyle']),
              ))
          .toList(),
      plates: list('plates')
          .map((p) => AlprPlate(
                bounds: rect(p),
                score: (p['score'] as num).toDouble(),
                text: p['text'] as String,
                recognitionScore: (p['recognitionScore'] as num).toDouble(),
                needsReview: p['needsReview'] as bool,
                country: p['country'] as String?,
                region: p['region'] as String?,
                meanCharScore: (p['meanCharScore'] as num?)?.toDouble(),
                minCharScore: (p['minCharScore'] as num?)?.toDouble(),
                originScore: (p['originScore'] as num?)?.toDouble(),
              ))
          .toList(),
    );
  }
}

/// One plane of a camera frame, with its bytes per row and bytes per pixel.
class AlprPlane {
  const AlprPlane({required this.bytes, required this.bytesPerRow, this.bytesPerPixel = 1});

  final Uint8List bytes;
  final int bytesPerRow;
  final int bytesPerPixel;

  Map<String, Object> toMap() => {
        'bytes': bytes,
        'bytesPerRow': bytesPerRow,
        'bytesPerPixel': bytesPerPixel,
      };
}
