import 'package:flutter/material.dart';

/// The Lead Tracker app icon, drawn in code (crisp at any size, no image
/// asset): indigo rounded square, white monogram "L", orange dot.
/// Geometry matches assets/branding/logo_app_icon.svg (1024 units).
class LeadTrackerLogo extends StatelessWidget {
  const LeadTrackerLogo({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Lead Tracker',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: const _LogoPainter(),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  static const _indigo = Color(0xFF3949AB);
  static const _orange = Color(0xFFFF8A65);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 1024)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 1024, 1024),
          const Radius.circular(224),
        ),
        Paint()..color = _indigo,
      )
      ..drawPath(
        Path()
          ..moveTo(356, 288)
          ..lineTo(356, 715.5)
          ..lineTo(668, 715.5),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 104
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(const Offset(632, 368), 76, Paint()..color = _orange);
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}
