import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum WeatherAnimationType {
  sunny,
  moon,
  cloudyDay,
  cloudyNight,
  rainDay,
  rainNight,
  fog,
  wind,
  snow,
  unknown,
}

class WeatherAnimation extends StatefulWidget {
  final WeatherAnimationType type;

  const WeatherAnimation({super.key, required this.type});

  @override
  State<WeatherAnimation> createState() => _WeatherAnimationState();
}

class _WeatherAnimationState extends State<WeatherAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${widget.type.name} weather animation',
      child: SizedBox(
        key: ValueKey('weather-animation-${widget.type.name}'),
        width: 190,
        height: 130,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => CustomPaint(
            painter: _WeatherAnimationPainter(widget.type, _controller.value),
          ),
        ),
      ),
    );
  }
}

class _WeatherAnimationPainter extends CustomPainter {
  final WeatherAnimationType type;
  final double phase;

  const _WeatherAnimationPainter(this.type, this.phase);

  @override
  void paint(Canvas canvas, Size size) {
    switch (type) {
      case WeatherAnimationType.sunny:
        _paintSunny(canvas, size);
        break;
      case WeatherAnimationType.moon:
        _paintMoonSky(canvas, size);
        break;
      case WeatherAnimationType.cloudyDay:
        _paintCloudy(canvas, size, isDay: true);
        break;
      case WeatherAnimationType.cloudyNight:
        _paintCloudy(canvas, size, isDay: false);
        break;
      case WeatherAnimationType.rainDay:
        _paintRain(canvas, size, isDay: true);
        break;
      case WeatherAnimationType.rainNight:
        _paintRain(canvas, size, isDay: false);
        break;
      case WeatherAnimationType.fog:
        _paintFog(canvas, size);
        break;
      case WeatherAnimationType.wind:
        _paintWind(canvas, size);
        break;
      case WeatherAnimationType.snow:
        _paintSnow(canvas, size);
        break;
      case WeatherAnimationType.unknown:
        _paintUnknown(canvas, size);
        break;
    }
  }

  void _paintSunny(Canvas canvas, Size size) {
    _drawSunAt(canvas, Offset(size.width / 2, size.height / 2), 29);
  }

  void _drawSunAt(Canvas canvas, Offset center, double radius) {
    final rayPaint = Paint()
      ..color = const Color(0xFFFFD166)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(phase * 2 * math.pi);
    for (var ray = 0; ray < 8; ray++) {
      final angle = ray * math.pi / 4;
      final start = Offset(
        (radius + 7) * math.cos(angle),
        (radius + 7) * math.sin(angle),
      );
      final end = Offset(
        (radius + 16) * math.cos(angle),
        (radius + 16) * math.sin(angle),
      );
      canvas.drawLine(start, end, rayPaint);
    }
    canvas.restore();
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFFFC857));
  }

  void _paintMoonSky(Canvas canvas, Size size) {
    _drawStars(canvas, size);
    _drawMoonAt(canvas, Offset(size.width / 2, size.height / 2), 28);
  }

  void _drawStars(Canvas canvas, Size size) {
    final opacity = 0.55 + 0.45 * math.sin(phase * 2 * math.pi).abs();
    final paint = Paint()
      ..color = Color.fromARGB((opacity * 255).round(), 0xFF, 0xFF, 0xFF);
    for (final star in [
      Offset(size.width * 0.25, 30),
      Offset(size.width * 0.78, 28),
      Offset(size.width * 0.82, 57),
      Offset(size.width * 0.31, 82),
    ]) {
      canvas.drawCircle(star, 2, paint);
    }
  }

  void _drawMoonAt(Canvas canvas, Offset center, double radius) {
    final moon = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final shadow = Path()
      ..addOval(
        Rect.fromCircle(
          center: center.translate(radius * 0.48, -radius * 0.38),
          radius: radius * 0.88,
        ),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, moon, shadow),
      Paint()..color = const Color(0xFFF4E8B2),
    );
  }

  void _paintCloudy(Canvas canvas, Size size, {required bool isDay}) {
    if (isDay) {
      _drawSunAt(canvas, Offset(size.width * 0.31, 37), 19);
    } else {
      _drawStars(canvas, size);
      _drawMoonAt(canvas, Offset(size.width * 0.31, 37), 20);
    }
    _drawCloud(canvas, size, const Color(0xFFE2EAF4));
  }

  void _paintRain(Canvas canvas, Size size, {required bool isDay}) {
    if (isDay) {
      _drawSunAt(canvas, Offset(size.width * 0.31, 37), 19);
    } else {
      _drawStars(canvas, size);
      _drawMoonAt(canvas, Offset(size.width * 0.31, 37), 20);
    }
    _drawCloud(canvas, size, const Color(0xFFDCE7F5));
    final dropPaint = Paint()
      ..color = const Color(0xFF75D7FF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var drop = 0; drop < 9; drop++) {
      final x = 30.0 + (drop % 5) * 32;
      final y = 69.0 + ((drop * 23 + phase * 70) % 55);
      canvas.drawLine(Offset(x, y), Offset(x - 5, y + 9), dropPaint);
    }
  }

  void _paintFog(Canvas canvas, Size size) {
    for (var row = 0; row < 4; row++) {
      final y = 35.0 + row * 22;
      final shift = phase * size.width;
      final paint = Paint()
        ..color = const Color(0xBFDCE7F5)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round;
      final path = Path()
        ..moveTo(-size.width + shift, y)
        ..cubicTo(
          -size.width / 2 + shift,
          y - 10,
          shift,
          y + 10,
          size.width / 2 + shift,
          y,
        )
        ..cubicTo(
          size.width + shift,
          y - 10,
          size.width * 1.5 + shift,
          y + 10,
          size.width * 2 + shift,
          y,
        );
      canvas.drawPath(path, paint);
      canvas.drawPath(
        path.shift(Offset(-size.width, 12)),
        paint..color = const Color(0x80DCE7F5),
      );
    }
  }

  void _paintWind(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDCE7F5)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < 3; row++) {
      final y = 37.0 + row * 28;
      final shift = phase * size.width;
      final path = Path()
        ..moveTo(-size.width / 2 + shift, y)
        ..cubicTo(
          shift,
          y - 18,
          size.width / 3 + shift,
          y + 18,
          size.width / 2 + shift,
          y,
        )
        ..cubicTo(
          size.width * 0.8 + shift,
          y - 16,
          size.width + shift,
          y + 12,
          size.width * 1.2 + shift,
          y,
        );
      canvas.drawPath(path, paint);
      canvas.drawPath(path.shift(Offset(-size.width, 0)), paint);
    }
  }

  void _paintSnow(Canvas canvas, Size size) {
    _drawCloud(canvas, size, const Color(0xFFEAF2FA));
    final flakePaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var flake = 0; flake < 12; flake++) {
      final x = 12.0 + (flake * 37.0 % (size.width - 24));
      final y = 70.0 + ((flake * 19 + phase * 60) % 58);
      canvas.drawCircle(Offset(x, y), 2.5, flakePaint);
      canvas.drawLine(Offset(x - 4, y), Offset(x + 4, y), flakePaint);
      canvas.drawLine(Offset(x, y - 4), Offset(x, y + 4), flakePaint);
    }
  }

  void _paintUnknown(Canvas canvas, Size size) {
    _drawCloud(canvas, size, const Color(0xFFB7C0CC));
    final dotPaint = Paint()..color = const Color(0xFF64748B);
    for (var dot = 0; dot < 3; dot++) {
      canvas.drawCircle(Offset(size.width / 2 - 8 + dot * 8, 58), 2, dotPaint);
    }
  }

  void _drawCloud(Canvas canvas, Size size, Color color) {
    final paint = Paint()..color = color;
    final centerX = size.width / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centerX - 44, 37, 88, 34),
        const Radius.circular(18),
      ),
      paint,
    );
    canvas.drawCircle(Offset(centerX - 20, 42), 20, paint);
    canvas.drawCircle(Offset(centerX + 2, 31), 27, paint);
    canvas.drawCircle(Offset(centerX + 25, 45), 17, paint);
  }

  @override
  bool shouldRepaint(covariant _WeatherAnimationPainter oldDelegate) {
    return oldDelegate.type != type || oldDelegate.phase != phase;
  }
}
