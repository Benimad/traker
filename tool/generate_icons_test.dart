// Icon generator for Xence Tracker.
//
// Draws the launcher icon with the Flutter Canvas API and writes:
//   assets/icon/icon.png             1024x1024 legacy icon (bg + glyph)
//   assets/icon/icon_foreground.png  1024x1024 adaptive foreground (glyph only)
//   assets/icon/icon_background.png  1024x1024 adaptive background (gradient)
//
// Run explicitly with:  flutter test tool/generate_icons_test.dart
// Then:                 dart run flutter_launcher_icons

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const double _size = 1024;
const Color _gradStart = Color(0xFF2563EB);
const Color _gradEnd = Color(0xFF0EA5E9);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generate launcher icons', () async {
    final dir = Directory('assets/icon');
    if (!dir.existsSync()) dir.createSync(recursive: true);

    await _savePng('assets/icon/icon.png', (canvas) {
      _drawBackground(canvas, rounded: true);
      _drawGlyph(canvas, scale: 0.62);
    });

    await _savePng('assets/icon/icon_foreground.png', (canvas) {
      // Adaptive foreground: glyph inside the ~61% safe zone.
      _drawGlyph(canvas, scale: 0.52);
    });

    await _savePng('assets/icon/icon_background.png', (canvas) {
      _drawBackground(canvas, rounded: false);
    });
  });
}

Future<void> _savePng(String path, void Function(Canvas) draw) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
      recorder, Rect.fromLTWH(0, 0, _size, _size));
  draw(canvas);
  final image =
      await recorder.endRecording().toImage(_size.toInt(), _size.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  // ignore: avoid_print
  print('wrote $path');
}

void _drawBackground(Canvas canvas, {required bool rounded}) {
  const rect = Rect.fromLTWH(0, 0, _size, _size);
  final paint = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [_gradStart, _gradEnd],
    ).createShader(rect);
  if (rounded) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(224)),
      paint,
    );
  } else {
    canvas.drawRect(rect, paint);
  }

  // Soft radial highlight top-left for depth.
  final highlight = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.6, -0.6),
      radius: 1.1,
      colors: [
        Colors.white.withValues(alpha: 0.18),
        Colors.white.withValues(alpha: 0.0),
      ],
    ).createShader(rect);
  if (rounded) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(224)),
      highlight,
    );
  } else {
    canvas.drawRect(rect, highlight);
  }
}

/// The X monogram: a muted descending stroke crossed by a solid rising
/// stroke that ends in an upward arrow — "your money, trending up".
void _drawGlyph(Canvas canvas, {required double scale}) {
  final center = Offset(_size / 2, _size / 2);
  final half = _size * scale / 2;
  final strokeWidth = _size * scale * 0.20;

  // Descending stroke (translucent, drawn first).
  final mutedPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.55)
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  canvas.drawLine(
    center + Offset(-half, -half),
    center + Offset(half, half),
    mutedPaint,
  );

  // Rising stroke (solid) — stops early to leave room for the arrowhead.
  final solidPaint = Paint()
    ..color = Colors.white
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  const arrowFraction = 0.30; // portion of the diagonal used by the arrow
  final tail = center + Offset(-half, half);
  final tip = center + Offset(half, -half);
  final lineEnd = Offset.lerp(tail, tip, 1 - arrowFraction)!;
  canvas.drawLine(tail, lineEnd, solidPaint);

  // Arrowhead.
  final dir = (tip - lineEnd) / (tip - lineEnd).distance;
  final perp = Offset(-dir.dy, dir.dx);
  final arrowLength = (tip - lineEnd).distance;
  final arrowWidth = strokeWidth * 1.05;
  final basePoint = tip - dir * arrowLength;
  final arrow = Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(
        basePoint.dx + perp.dx * arrowWidth, basePoint.dy + perp.dy * arrowWidth)
    ..lineTo(
        basePoint.dx - perp.dx * arrowWidth, basePoint.dy - perp.dy * arrowWidth)
    ..close();
  canvas.drawPath(
    arrow,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..strokeJoin = StrokeJoin.round,
  );
}
