import 'package:flutter/material.dart';

class TurfMapPainter extends CustomPainter {
  TurfMapPainter({
    this.showRoute = false,
    this.routeProgress = 1.0,
    this.highlightTerritoryId,
    this.showRadar = true,
    this.userColor = const Color(0xFF00E5FF),
  });

  final bool showRoute;
  final double routeProgress;
  final int? highlightTerritoryId;
  final bool showRadar;
  final Color userColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Dark Satellite / Cyber Map Background
    final bgPaint = Paint()..color = const Color(0xFF0C131F);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. City Grid & Shoreline Lines
    final gridPaint = Paint()
      ..color = const Color(0xFF1B2838)
      ..strokeWidth = 1.0;

    for (double x = 0; x < w; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Coastal curved road / highway
    final roadPaint = Paint()
      ..color = const Color(0xFF243447)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke;

    final roadPath = Path()
      ..moveTo(w * 0.75, 0)
      ..quadraticBezierTo(w * 0.70, h * 0.4, w * 0.82, h * 0.7)
      ..lineTo(w * 0.78, h);
    canvas.drawPath(roadPath, roadPaint);

    // Coastal Water Zone on the right (Bay of Bengal / Coast)
    final waterPaint = Paint()
      ..color = const Color(0xFF081A2F).withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    final waterPath = Path()
      ..moveTo(w * 0.85, 0)
      ..quadraticBezierTo(w * 0.78, h * 0.4, w * 0.88, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(waterPath, waterPaint);

    // Water ripple lines
    final ripplePaint = Paint()
      ..color = const Color(0xFF0F3254)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(w * 0.88, h * 0.2), Offset(w * 0.98, h * 0.2), ripplePaint);
    canvas.drawLine(Offset(w * 0.84, h * 0.5), Offset(w * 0.95, h * 0.5), ripplePaint);
    canvas.drawLine(Offset(w * 0.89, h * 0.8), Offset(w * 0.99, h * 0.8), ripplePaint);

    // 3. Draw Territory Polygons (matching the mockup!)
    // Anna Nagar Runners (Orange/Red - Top Left)
    _drawPolygon(
      canvas,
      [
        Offset(w * 0.05, h * 0.12),
        Offset(w * 0.45, h * 0.08),
        Offset(w * 0.42, h * 0.32),
        Offset(w * 0.08, h * 0.28),
      ],
      const Color(0xFFFF9100),
      label: 'Anna Nagar\nRunners',
      isHighlight: highlightTerritoryId == 2,
    );

    // Chennai Runners (Electric Magenta / Purple - Center)
    _drawPolygon(
      canvas,
      [
        Offset(w * 0.46, h * 0.14),
        Offset(w * 0.76, h * 0.18),
        Offset(w * 0.72, h * 0.48),
        Offset(w * 0.38, h * 0.42),
      ],
      const Color(0xFFE91E63),
      label: 'Chennai\nRunners',
      isHighlight: highlightTerritoryId == 1,
    );

    // Marina Striders (Deep Blue - Middle Right)
    _drawPolygon(
      canvas,
      [
        Offset(w * 0.74, h * 0.22),
        Offset(w * 0.86, h * 0.25),
        Offset(w * 0.82, h * 0.55),
        Offset(w * 0.70, h * 0.50),
      ],
      const Color(0xFF00B0FF),
      label: 'Marina\nStriders',
      isHighlight: highlightTerritoryId == 3,
    );

    // Your Territory: Marina Beach North (Neon Cyan - Center Lower)
    _drawPolygon(
      canvas,
      [
        Offset(w * 0.35, h * 0.52),
        Offset(w * 0.75, h * 0.48),
        Offset(w * 0.80, h * 0.76),
        Offset(w * 0.40, h * 0.82),
      ],
      userColor,
      label: 'You',
      isHighlight: true,
      hasCrown: true,
    );

    // Beach Crew (Volt Lime - Bottom Right)
    _drawPolygon(
      canvas,
      [
        Offset(w * 0.75, h * 0.68),
        Offset(w * 0.92, h * 0.65),
        Offset(w * 0.90, h * 0.90),
        Offset(w * 0.72, h * 0.88),
      ],
      const Color(0xFF76FF03),
      label: 'Beach Crew',
      isHighlight: highlightTerritoryId == 4,
    );

    // 4. Draw Running Route Trail (Screen 7 & 8)
    if (showRoute) {
      final routePoints = [
        Offset(w * 0.38, h * 0.78),
        Offset(w * 0.42, h * 0.62),
        Offset(w * 0.55, h * 0.54),
        Offset(w * 0.72, h * 0.51),
        Offset(w * 0.76, h * 0.68),
        Offset(w * 0.74, h * 0.75),
        Offset(w * 0.60, h * 0.80),
        Offset(w * 0.38, h * 0.78),
      ];

      final count = (routePoints.length * routeProgress.clamp(0.1, 1.0)).toInt();
      final activePoints = routePoints.take(count.clamp(2, routePoints.length)).toList();

      final glowPaint = Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.4)
        ..strokeWidth = 10.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final trailPaint = Paint()
        ..color = const Color(0xFF00E5FF)
        ..strokeWidth = 4.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final trailPath = Path()..moveTo(activePoints.first.dx, activePoints.first.dy);
      for (int i = 1; i < activePoints.length; i++) {
        trailPath.lineTo(activePoints[i].dx, activePoints[i].dy);
      }

      canvas.drawPath(trailPath, glowPaint);
      canvas.drawPath(trailPath, trailPaint);

      // Start Marker (Green circle)
      canvas.drawCircle(
        routePoints.first,
        7,
        Paint()..color = const Color(0xFF76FF03),
      );
      canvas.drawCircle(
        routePoints.first,
        3,
        Paint()..color = const Color(0xFF101828),
      );

      // Current Runner Head Marker
      final head = activePoints.last;
      canvas.drawCircle(
        head,
        9,
        Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.3),
      );
      canvas.drawCircle(
        head,
        5,
        Paint()..color = Colors.white,
      );
    }

    // 5. User Pulsing Radar Beacon
    if (showRadar) {
      final userCenter = Offset(w * 0.54, h * 0.66);

      // Outer radar wave
      canvas.drawCircle(
        userCenter,
        28,
        Paint()
          ..color = const Color(0xFF00E5FF).withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      // Mid radar wave
      canvas.drawCircle(
        userCenter,
        18,
        Paint()
          ..color = const Color(0xFF00E5FF).withValues(alpha: 0.3)
          ..style = PaintingStyle.fill,
      );
      // Inner blue dot
      canvas.drawCircle(
        userCenter,
        7,
        Paint()..color = const Color(0xFF00E5FF),
      );
      canvas.drawCircle(
        userCenter,
        3,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawPolygon(
    Canvas canvas,
    List<Offset> points,
    Color color, {
    String? label,
    bool isHighlight = false,
    bool hasCrown = false,
  }) {
    if (points.isEmpty) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    path.close();

    // Fill
    final fillPaint = Paint()
      ..color = color.withValues(alpha: isHighlight ? 0.35 : 0.18)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Border
    final borderPaint = Paint()
      ..color = color.withValues(alpha: isHighlight ? 1.0 : 0.65)
      ..strokeWidth = isHighlight ? 2.5 : 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, borderPaint);

    // Calculate center of polygon for label
    double cx = 0;
    double cy = 0;
    for (var p in points) {
      cx += p.dx;
      cy += p.dy;
    }
    cx /= points.length;
    cy /= points.length;

    if (hasCrown) {
      // Crown indicator
      final crownPaint = Paint()..color = const Color(0xFFFFD700);
      canvas.drawCircle(Offset(cx, cy - 8), 4, crownPaint);
    }

    if (label != null) {
      final span = TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.95),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          shadows: const [
            Shadow(color: Colors.black, blurRadius: 4),
          ],
        ),
      );
      final tp = TextPainter(
        text: span,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, cy - (hasCrown ? 2 : tp.height / 2)));
    }
  }

  @override
  bool shouldRepaint(covariant TurfMapPainter oldDelegate) {
    return oldDelegate.showRoute != showRoute ||
        oldDelegate.routeProgress != routeProgress ||
        oldDelegate.highlightTerritoryId != highlightTerritoryId ||
        oldDelegate.userColor != userColor;
  }
}
