import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A drawn plate with a fork next to it, shown instead of the camera in the
/// help screenshots. Drawn rather than photographed so the help has no image
/// rights to worry about.
class DemoViewfinder extends StatelessWidget {
  const DemoViewfinder({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(child: CustomPaint(painter: _TablePainter()));
}

class _TablePainter extends CustomPainter {
  const _TablePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Wooden table.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6B4A33), Color(0xFF4A3121), Color(0xFF5C3D28)],
        ).createShader(rect),
    );
    final grain = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (var y = 12.0; y < size.height; y += 26) {
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 40) {
        path.lineTo(x, y + math.sin((x + y) / 55) * 4);
      }
      canvas.drawPath(path, grain);
    }

    final c = Offset(size.width * 0.44, size.height * 0.42);
    final r = size.width * 0.34;

    // Plate with a soft shadow and a rim.
    canvas.drawCircle(
      c.translate(4, 8),
      r,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
        ..color = const Color(0x66000000),
    );
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF7F4EE));
    canvas.drawCircle(c, r * 0.78, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(
      c,
      r * 0.78,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0x14000000),
    );

    // Rice.
    final rice = Paint()..color = const Color(0xFFF3EBDD);
    canvas.drawOval(
      Rect.fromCenter(
        center: c.translate(-r * 0.25, r * 0.18),
        width: r * 0.8,
        height: r * 0.6,
      ),
      rice,
    );
    final grainPaint = Paint()..color = const Color(0xFFE2D6C2);
    for (var i = 0; i < 40; i++) {
      final a = i * 2.4, d = (i % 7) / 7 * r * 0.28;
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(
            -r * 0.25 + math.cos(a) * d * 1.3,
            r * 0.18 + math.sin(a) * d,
          ),
          width: 6,
          height: 3,
        ),
        grainPaint,
      );
    }

    // Salmon fillet.
    final salmon = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c.translate(r * 0.2, -r * 0.22),
        width: r * 0.75,
        height: r * 0.42,
      ),
      Radius.circular(r * 0.16),
    );
    canvas.save();
    canvas.translate(c.dx + r * 0.2, c.dy - r * 0.22);
    canvas.rotate(-0.25);
    canvas.translate(-(c.dx + r * 0.2), -(c.dy - r * 0.22));
    canvas.drawRRect(salmon, Paint()..color = const Color(0xFFF08A5D));
    final stripe = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (var i = -2; i <= 2; i++) {
      final x = c.dx + r * 0.2 + i * r * 0.12;
      canvas.drawLine(
        Offset(x - 6, c.dy - r * 0.38),
        Offset(x + 6, c.dy - r * 0.06),
        stripe,
      );
    }
    canvas.restore();

    // Broccoli florets.
    for (final o in [
      Offset(r * 0.32, r * 0.25),
      Offset(r * 0.5, r * 0.08),
      Offset(r * 0.18, r * 0.42),
    ]) {
      final p = c + o;
      canvas.drawRect(
        Rect.fromCenter(center: p.translate(0, 9), width: 7, height: 14),
        Paint()..color = const Color(0xFF8DBF5A),
      );
      for (var k = 0; k < 5; k++) {
        final a = k * math.pi * 2 / 5;
        canvas.drawCircle(
          p.translate(math.cos(a) * 8, math.sin(a) * 6 - 4),
          8,
          Paint()..color = const Color(0xFF3E7D32),
        );
      }
    }

    // Fork beside the plate.
    final fx = c.dx + r + size.width * 0.08;
    final top = c.dy - r * 1.05, bottom = c.dy + r * 1.15;
    final metal = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE6E8EA), Color(0xFF9EA4AA)],
      ).createShader(Rect.fromLTWH(fx - 10, top, 20, bottom - top));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(fx - 4, top + 70, fx + 4, bottom),
        const Radius.circular(4),
      ),
      metal,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(fx - 11, top + 40, fx + 11, top + 78),
        const Radius.circular(8),
      ),
      metal,
    );
    for (var k = 0; k < 4; k++) {
      final x = fx - 9 + k * 6.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x - 1.6, top, x + 1.6, top + 50),
          const Radius.circular(2),
        ),
        metal,
      );
    }
  }

  @override
  bool shouldRepaint(_TablePainter oldDelegate) => false;
}

/// Draws [paint] on a canvas of [size] and returns it as PNG bytes.
Future<Uint8List> paintToPng(
  Size size,
  void Function(Canvas canvas, Size size) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

/// The plate from [DemoViewfinder] as a photo, for the demo shutter.
Future<Uint8List> renderDemoPlate() => paintToPng(
  const Size(720, 960),
  (c, s) => const _TablePainter().paint(c, s),
);

/// A drawn pan of shakshuka as PNG bytes, used as the demo recipe's photo.
Future<Uint8List> renderShakshuka() =>
    paintToPng(const Size(800, 500), _paintShakshuka);

void _paintShakshuka(Canvas canvas, Size size) {
  canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE9DFD0));
  final c = size.center(Offset.zero);
  canvas.drawCircle(
    c.translate(6, 10),
    215,
    Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
  );
  canvas.drawRect(
    Rect.fromLTWH(c.dx + 200, c.dy - 18, 220, 36),
    Paint()..color = const Color(0xFF2B2B2B),
  );
  canvas.drawCircle(c, 215, Paint()..color = const Color(0xFF2F2F2F));
  canvas.drawCircle(c, 190, Paint()..color = const Color(0xFFB8361F));
  final rnd = math.Random(4);
  for (var i = 0; i < 60; i++) {
    final a = rnd.nextDouble() * math.pi * 2, d = rnd.nextDouble() * 170;
    canvas.drawCircle(
      c.translate(math.cos(a) * d, math.sin(a) * d),
      6 + rnd.nextDouble() * 10,
      Paint()..color = const Color(0x33FFB199),
    );
  }
  for (final o in const [
    Offset(-80, -60),
    Offset(75, -70),
    Offset(-60, 80),
    Offset(85, 65),
  ]) {
    final e = c + o;
    canvas.drawOval(
      Rect.fromCenter(center: e, width: 120, height: 100),
      Paint()..color = const Color(0xFFFFFBF2),
    );
    canvas.drawCircle(
      e.translate(4, 2),
      24,
      Paint()..color = const Color(0xFFF6B21B),
    );
    canvas.drawCircle(
      e.translate(-2, -4),
      7,
      Paint()..color = const Color(0x66FFFFFF),
    );
  }
  for (var i = 0; i < 18; i++) {
    final a = rnd.nextDouble() * math.pi * 2, d = rnd.nextDouble() * 160;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c.translate(math.cos(a) * d, math.sin(a) * d),
          width: 22,
          height: 16,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFF5F1E6),
    );
  }
  for (var i = 0; i < 30; i++) {
    final a = rnd.nextDouble() * math.pi * 2, d = rnd.nextDouble() * 175;
    canvas.drawCircle(
      c.translate(math.cos(a) * d, math.sin(a) * d),
      4,
      Paint()..color = const Color(0xFF4C8C3A),
    );
  }
}

/// A drawn fridge shelf with groceries, for the demo fridge photo scan.
Future<Uint8List> renderDemoFridge() =>
    paintToPng(const Size(1080, 1440), _paintFridge);

void _paintFridge(Canvas canvas, Size size) {
  final w = size.width, h = size.height;
  canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEFF3F5));
  final shelf = Paint()..color = const Color(0xFFC9D3D9);
  for (final y in [h * 0.36, h * 0.70]) {
    canvas.drawRect(Rect.fromLTWH(0, y, w, 18), shelf);
  }
  // Top shelf: egg box, feta, yoghurt.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.24, w * 0.40, h * 0.12),
      const Radius.circular(16),
    ),
    Paint()..color = const Color(0xFFD8C3A0),
  );
  for (var i = 0; i < 5; i++) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.11 + i * w * 0.075, h * 0.235),
        width: 62,
        height: 78,
      ),
      Paint()..color = const Color(0xFFF7EEDD),
    );
  }
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.52, h * 0.27, w * 0.18, h * 0.09),
      const Radius.circular(10),
    ),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  canvas.drawRect(
    Rect.fromLTWH(w * 0.52, h * 0.30, w * 0.18, 26),
    Paint()..color = const Color(0xFF2E86C1),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.76, h * 0.20, w * 0.17, h * 0.16),
      const Radius.circular(18),
    ),
    Paint()..color = const Color(0xFFF4F6F7),
  );
  canvas.drawRect(
    Rect.fromLTWH(w * 0.76, h * 0.20, w * 0.17, 30),
    Paint()..color = const Color(0xFF7FB3D5),
  );
  // Bottom shelf: tomatoes and peppers.
  for (var i = 0; i < 4; i++) {
    final c = Offset(w * 0.12 + i * w * 0.11, h * 0.64);
    canvas.drawCircle(c, 58, Paint()..color = const Color(0xFFD9412B));
    canvas.drawCircle(
      c.translate(0, -50),
      12,
      Paint()..color = const Color(0xFF3E7D32),
    );
  }
  for (var i = 0; i < 2; i++) {
    final r = Rect.fromLTWH(
      w * 0.60 + i * w * 0.18,
      h * 0.54,
      w * 0.15,
      h * 0.16,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(40)),
      Paint()
        ..color = i == 0 ? const Color(0xFFC0392B) : const Color(0xFFF1C40F),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.center.dx - 8, r.top - 26, 16, 30),
      Paint()..color = const Color(0xFF3E7D32),
    );
  }
}

/// A drink carton with its barcode, shown instead of the scanner camera.
class DemoCartonView extends StatelessWidget {
  const DemoCartonView({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(child: CustomPaint(painter: _CartonPainter()));
}

class _CartonPainter extends CustomPainter {
  const _CartonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF3A3F44),
    );
    final c = size.center(Offset.zero);
    final carton = Rect.fromCenter(
      center: c,
      width: size.width * 0.86,
      height: size.height * 0.62,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(carton, const Radius.circular(18)),
      Paint()..color = const Color(0xFFF2E6CF),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        carton.left,
        carton.top,
        carton.width,
        carton.height * 0.28,
      ),
      Paint()..color = const Color(0xFFB9925E),
    );
    // Barcode label in the middle, where the scanner frame is.
    final label = Rect.fromCenter(center: c, width: 230, height: 130);
    canvas.drawRect(label, Paint()..color = Colors.white);
    final bar = Paint()..color = Colors.black;
    var x = label.left + 16;
    final rnd = math.Random(7);
    while (x < label.right - 16) {
      final bw = 1.5 + rnd.nextInt(3) * 1.5;
      canvas.drawRect(
        Rect.fromLTWH(x, label.top + 14, bw, label.height - 40),
        bar,
      );
      x += bw + 1.5 + rnd.nextInt(3) * 1.5;
    }
  }

  @override
  bool shouldRepaint(_CartonPainter oldDelegate) => false;
}
