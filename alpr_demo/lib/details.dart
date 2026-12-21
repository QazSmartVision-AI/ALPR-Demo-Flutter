import 'package:qsvalpr/qsvalpr.dart';

/// Turns the SDK's values into the text the demo shows (the same wording as the iOS demo).
String pct(double score) => '${(score * 100).round()}%';

/// The attributes that were read (make/model · colour · body style), or "Vehicle" when none was requested.
String vehicleTitle(AlprVehicle v) {
  final parts = [v.makeModel?.label, v.color?.label, v.bodyStyle?.label].whereType<String>().toList();
  return parts.isEmpty ? 'Vehicle' : parts.join(' · ');
}

/// Full detail for one vehicle: detection and each analysis that was run, with its score.
String vehicleDetail(AlprVehicle v) {
  final lines = ['Vehicle · detection ${pct(v.score)}'];
  final m = v.makeModel;
  final c = v.color;
  final b = v.bodyStyle;
  if (m != null) lines.add('  Make / model: ${m.label} (${pct(m.score)})');
  if (c != null) lines.add('  Color: ${c.label} (${pct(c.score)})');
  if (b != null) lines.add('  Body style: ${b.label} (${pct(b.score)})');
  return lines.join('\n');
}

/// Full detail for one plate: detection, country and region, and the reading confidence.
String plateDetail(AlprPlate p) {
  final lines = ['Plate ${p.text.isEmpty ? 'unknown' : p.text}', '  Detection: ${pct(p.score)}'];
  final country = p.country;
  if (country != null) {
    lines.add('  Country: $country (${p.originScore == null ? '-' : pct(p.originScore!)})');
  }
  final region = p.region;
  if (region != null) lines.add('  Region: $region');
  final mean = p.meanCharScore == null ? '-' : pct(p.meanCharScore!);
  final lowest = p.minCharScore == null ? '-' : pct(p.minCharScore!);
  lines.add('  Reading: overall ${pct(p.recognitionScore)} · mean character $mean · lowest $lowest');
  if (p.needsReview) lines.add('  Needs review');
  return lines.join('\n');
}

/// One-line plate summary for the live status: text · country (when known) · reading.
String plateLine(AlprPlate p) {
  final country = p.country == null ? '' : ' · ${p.country}';
  return '${p.text}$country · reading ${pct(p.recognitionScore)}';
}

/// The full result, as the Result screen lists it.
String summary(AlprResult r) {
  final parts = [
    '${r.width}x${r.height}, ${r.processingMs} ms',
    'Vehicles: ${r.vehicles.length}   Plates: ${r.plates.length}',
    for (final v in r.vehicles) vehicleDetail(v),
    for (final p in r.plates) plateDetail(p),
  ];
  return parts.join('\n\n');
}
