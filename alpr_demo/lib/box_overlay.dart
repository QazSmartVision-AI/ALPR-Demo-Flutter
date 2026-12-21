import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:qsvalpr/qsvalpr.dart';

import 'brand.dart';

/// Draws a result's boxes over a picture of width x height pixels. [fill] crops the picture to fill the
/// space (the live preview); otherwise the whole picture is shown (the photo).
class BoxOverlay extends CustomPainter {
  BoxOverlay({required this.result, required this.fill});

  final AlprResult result;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    final imageW = result.width.toDouble();
    final imageH = result.height.toDouble();
    final scale = fill
        ? math.max(size.width / imageW, size.height / imageH)
        : math.min(size.width / imageW, size.height / imageH);
    final dx = (size.width - imageW * scale) / 2;
    final dy = (size.height - imageH * scale) / 2;

    // Boxes are inclusive: the right and bottom pixels belong to the box.
    Rect map(Rect b) => Rect.fromLTRB(
          b.left * scale + dx,
          b.top * scale + dy,
          (b.right + 1) * scale + dx,
          (b.bottom + 1) * scale + dy,
        );

    final vehiclePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Brand.vehicleBox;
    final platePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Brand.plateBox;

    for (final v in result.vehicles) {
      final r = map(v.bounds);
      canvas.drawRect(r, vehiclePaint);
      _label(canvas, size, vehicleTitleOf(v), r, above: true);
    }
    for (final p in result.plates) {
      final r = map(p.bounds);
      canvas.drawRect(r, platePaint);
      final mark = p.needsReview ? ' ?' : '';
      final country = p.country == null ? '' : ' · ${p.country}';
      _label(canvas, size, '${p.text}$mark$country', r, above: false);
    }
  }

  String vehicleTitleOf(AlprVehicle v) {
    final parts = [v.makeModel?.label, v.color?.label, v.bodyStyle?.label].whereType<String>().toList();
    return parts.isEmpty ? 'Vehicle' : parts.join(' · ');
  }

  /// A label on a dark pill next to the box, kept inside the canvas.
  void _label(Canvas canvas, Size size, String text, Rect box, {required bool above}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width);
    const pad = 6.0;
    final w = painter.width + pad * 2;
    final h = painter.height + pad;
    final x = math.min(math.max(0.0, box.left), math.max(0.0, size.width - w));
    final rawY = above ? box.top - h - 4 : box.bottom + 4;
    final y = math.min(math.max(0.0, rawY), math.max(0.0, size.height - h));
    final pill = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(6));
    canvas.drawRRect(pill, Paint()..color = Colors.black.withValues(alpha: 0.6));
    painter.paint(canvas, Offset(x + pad, y + pad / 2));
  }

  @override
  bool shouldRepaint(covariant BoxOverlay old) => old.result != result || old.fill != fill;
}
