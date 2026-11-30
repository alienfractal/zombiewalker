import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

class GraveyardSky extends Component {
  GraveyardSky({required this.width, required this.height})
    : super(priority: -100) {
    final random = Random(17);
    _stars = List.generate(
      (width / 15).round(),
      (_) => Offset(random.nextDouble() * width, random.nextDouble() * 145),
    );
    _skyPaint = Paint()
      ..shader = Gradient.linear(
        const Offset(0, 12),
        const Offset(0, 230),
        const [Color(0xff0b0d19), Color(0xff292237), Color(0xff12121b)],
        const [0, 0.67, 1],
      );
    _backRidge = _ridge(182, 36);
    _frontRidge = _ridge(207, 26);
  }

  final double width;
  final double height;
  late final List<Offset> _stars;
  late final Paint _skyPaint;
  late final Path _backRidge;
  late final Path _frontRidge;

  Path _ridge(double y, double spread) {
    final random = Random(y.toInt());
    final path = Path()..moveTo(0, y);
    for (var x = 0.0; x <= width + 56; x += 56) {
      path.lineTo(x, y - random.nextDouble() * spread);
    }
    return path
      ..lineTo(width + 56, 242)
      ..lineTo(0, 242)
      ..close();
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), _skyPaint);
    paint.color = const Color(0xff7b7082);
    for (final star in _stars) {
      canvas.drawRect(Rect.fromLTWH(star.dx, star.dy, 1, 1), paint);
    }
    const moon = Offset(372, 72);
    paint.color = const Color(0xff4d3f55);
    canvas.drawCircle(moon, 32, paint);
    paint.color = const Color(0xffc5ab9f);
    canvas.drawCircle(moon, 25, paint);
    paint.color = const Color(0xffb69891);
    canvas.drawRect(const Rect.fromLTWH(351, 77, 22, 2), paint);
    canvas.drawRect(const Rect.fromLTWH(369, 83, 25, 2), paint);
    paint.color = const Color(0xff221c30);
    canvas.drawPath(_backRidge, paint);
    paint.color = const Color(0xff181725);
    canvas.drawPath(_frontRidge, paint);
    if (height > 242) {
      paint.color = const Color(0xff0b0a10);
      canvas.drawRect(Rect.fromLTRB(0, 242, width, height), paint);
    }
  }
}
