import 'package:flutter/material.dart';
import '../app.dart';
import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../core/theme_controller.dart';
import '../data/models.dart';
import '../data/repositories/restaurant_likes_service.dart';
import 'backend_image.dart';

class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.maxWidth = 560,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class ClocheLogoIcon extends StatelessWidget {
  const ClocheLogoIcon({this.size = 38, this.color = AppColors.goldDeep, super.key});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 0.7),
      painter: _ClochePainter(color: color),
    );
  }
}

class _ClochePainter extends CustomPainter {
  const _ClochePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Top knob handle
    canvas.drawCircle(Offset(w * 0.5, h * 0.14), w * 0.055, fillPaint);

    // Dome lid path
    final dome = Path();
    dome.moveTo(w * 0.12, h * 0.68);
    dome.cubicTo(
      w * 0.12, h * 0.26,
      w * 0.88, h * 0.26,
      w * 0.88, h * 0.68,
    );
    canvas.drawPath(dome, strokePaint);

    // Base plate line
    final baseLine = Path();
    baseLine.moveTo(w * 0.06, h * 0.80);
    baseLine.lineTo(w * 0.94, h * 0.80);
    canvas.drawPath(baseLine, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _ClochePainter oldDelegate) => oldDelegate.color != color;
}

class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    required this.name,
    this.size = 24,
    this.color = AppColors.goldDeep,
    super.key,
  });

  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    switch (name.toLowerCase()) {
      case 'all':
        return ClocheLogoIcon(size: size, color: color);
      case 'italian':
        return SpaghettiBowlIcon(size: size, color: color);
      case 'indian':
        return SteamingBowlIcon(size: size, color: color);
      case 'japanese':
        return SushiChopsticksIcon(size: size, color: color);
      case 'chinese':
        return ChineseNoodleIcon(size: size, color: color);
      case 'mexican':
        return MexicanTacoIcon(size: size, color: color);
      case 'thai':
        return ThaiSoupIcon(size: size, color: color);
      case 'seafood':
        return SeafoodLobsterIcon(size: size, color: color);
      case 'continental':
      case 'steakhouse':
      case 'steak':
        return SteakhouseIcon(size: size, color: color);
      case 'healthy':
      case 'salad':
        return HealthySaladIcon(size: size, color: color);
      case 'more':
      case 'grid':
        return FourCirclesGridIcon(size: size, color: color);
      case 'filters':
      case 'filter':
        return FilterFunnelIcon(size: size, color: color);
      default:
        return Icon(Icons.restaurant_menu_rounded, size: size, color: color);
    }
  }
}

class SpaghettiBowlIcon extends StatelessWidget {
  const SpaghettiBowlIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SpaghettiBowlPainter(color: color),
    );
  }
}

class _SpaghettiBowlPainter extends CustomPainter {
  const _SpaghettiBowlPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    // Bowl
    final bowl = Path();
    bowl.moveTo(w * 0.14, h * 0.52);
    bowl.cubicTo(
      w * 0.14, h * 0.94,
      w * 0.86, h * 0.94,
      w * 0.86, h * 0.52,
    );
    bowl.close();
    canvas.drawPath(bowl, strokePaint);

    // Pasta loops inside bowl
    final pasta1 = Path();
    pasta1.moveTo(w * 0.24, h * 0.52);
    pasta1.cubicTo(w * 0.28, h * 0.34, w * 0.48, h * 0.34, w * 0.52, h * 0.52);
    canvas.drawPath(pasta1, strokePaint);

    final pasta2 = Path();
    pasta2.moveTo(w * 0.44, h * 0.52);
    pasta2.cubicTo(w * 0.48, h * 0.32, w * 0.72, h * 0.32, w * 0.76, h * 0.52);
    canvas.drawPath(pasta2, strokePaint);

    // Basil leaf sprig sprouting on top-left
    final stem = Path();
    stem.moveTo(w * 0.38, h * 0.40);
    stem.quadraticBezierTo(w * 0.46, h * 0.26, w * 0.52, h * 0.14);
    canvas.drawPath(stem, strokePaint);

    // Leaf 1
    final leaf1 = Path();
    leaf1.moveTo(w * 0.46, h * 0.26);
    leaf1.quadraticBezierTo(w * 0.32, h * 0.18, w * 0.40, h * 0.10);
    leaf1.quadraticBezierTo(w * 0.50, h * 0.16, w * 0.46, h * 0.26);
    canvas.drawPath(leaf1, strokePaint);

    // Leaf 2
    final leaf2 = Path();
    leaf2.moveTo(w * 0.50, h * 0.20);
    leaf2.quadraticBezierTo(w * 0.62, h * 0.12, w * 0.56, h * 0.05);
    leaf2.quadraticBezierTo(w * 0.44, h * 0.10, w * 0.50, h * 0.20);
    canvas.drawPath(leaf2, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SpaghettiBowlPainter oldDelegate) => oldDelegate.color != color;
}

class SteamingBowlIcon extends StatelessWidget {
  const SteamingBowlIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SteamingBowlPainter(color: color),
    );
  }
}

class _SteamingBowlPainter extends CustomPainter {
  const _SteamingBowlPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    // Bowl Body
    final bowl = Path();
    bowl.moveTo(w * 0.14, h * 0.54);
    bowl.cubicTo(
      w * 0.14, h * 0.94,
      w * 0.86, h * 0.94,
      w * 0.86, h * 0.54,
    );
    bowl.close();
    canvas.drawPath(bowl, strokePaint);

    // Top Rim Line
    final rim = Path();
    rim.moveTo(w * 0.08, h * 0.54);
    rim.lineTo(w * 0.92, h * 0.54);
    canvas.drawPath(rim, strokePaint);

    // 3 Vertical Wavy Steam Lines
    final steam1 = Path();
    steam1.moveTo(w * 0.33, h * 0.44);
    steam1.cubicTo(w * 0.26, h * 0.32, w * 0.40, h * 0.22, w * 0.33, h * 0.10);
    canvas.drawPath(steam1, strokePaint);

    final steam2 = Path();
    steam2.moveTo(w * 0.50, h * 0.44);
    steam2.cubicTo(w * 0.43, h * 0.32, w * 0.57, h * 0.20, w * 0.50, h * 0.06);
    canvas.drawPath(steam2, strokePaint);

    final steam3 = Path();
    steam3.moveTo(w * 0.67, h * 0.44);
    steam3.cubicTo(w * 0.60, h * 0.32, w * 0.74, h * 0.22, w * 0.67, h * 0.10);
    canvas.drawPath(steam3, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SteamingBowlPainter oldDelegate) => oldDelegate.color != color;
}

class SushiChopsticksIcon extends StatelessWidget {
  const SushiChopsticksIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SushiChopsticksPainter(color: color),
    );
  }
}

class _SushiChopsticksPainter extends CustomPainter {
  const _SushiChopsticksPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Maki Roll (Left)
    canvas.drawCircle(Offset(w * 0.28, h * 0.66), w * 0.16, strokePaint);
    canvas.drawCircle(Offset(w * 0.28, h * 0.66), w * 0.05, fillPaint);

    // Nigiri Sushi Piece (Right)
    final nigiri = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.50, h * 0.56, w * 0.38, h * 0.24),
      const Radius.circular(8),
    );
    canvas.drawRRect(nigiri, strokePaint);
    // Fish topping line
    final fishLine = Path();
    fishLine.moveTo(w * 0.50, h * 0.66);
    fishLine.quadraticBezierTo(w * 0.69, h * 0.60, w * 0.88, h * 0.66);
    canvas.drawPath(fishLine, strokePaint);

    // 2 Chopsticks extending to top-right
    final stick1 = Path();
    stick1.moveTo(w * 0.22, h * 0.50);
    stick1.lineTo(w * 0.88, h * 0.14);
    canvas.drawPath(stick1, strokePaint);

    final stick2 = Path();
    stick2.moveTo(w * 0.14, h * 0.60);
    stick2.lineTo(w * 0.80, h * 0.24);
    canvas.drawPath(stick2, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SushiChopsticksPainter oldDelegate) => oldDelegate.color != color;
}

class SeafoodLobsterIcon extends StatelessWidget {
  const SeafoodLobsterIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SeafoodLobsterPainter(color: color),
    );
  }
}

class _SeafoodLobsterPainter extends CustomPainter {
  const _SeafoodLobsterPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Head antenna / horn (top)
    final horn = Path();
    horn.moveTo(w * 0.44, h * 0.26);
    horn.lineTo(w * 0.36, h * 0.14);
    canvas.drawPath(horn, strokePaint);

    // Eye dot
    canvas.drawCircle(Offset(w * 0.48, h * 0.24), w * 0.035, fillPaint);

    // Outer Back Curve
    final back = Path();
    back.moveTo(w * 0.42, h * 0.28);
    back.cubicTo(w * 0.84, h * 0.18, w * 0.90, h * 0.64, w * 0.55, h * 0.82);
    canvas.drawPath(back, strokePaint);

    // Inner Belly Curve
    final belly = Path();
    belly.moveTo(w * 0.46, h * 0.38);
    belly.cubicTo(w * 0.68, h * 0.44, w * 0.68, h * 0.68, w * 0.55, h * 0.82);
    canvas.drawPath(belly, strokePaint);

    // Body segment lines
    final seg1 = Path();
    seg1.moveTo(w * 0.53, h * 0.38);
    seg1.lineTo(w * 0.72, h * 0.35);
    canvas.drawPath(seg1, strokePaint);

    final seg2 = Path();
    seg2.moveTo(w * 0.58, h * 0.52);
    seg2.lineTo(w * 0.75, h * 0.51);
    canvas.drawPath(seg2, strokePaint);

    final seg3 = Path();
    seg3.moveTo(w * 0.56, h * 0.66);
    seg3.lineTo(w * 0.71, h * 0.68);
    canvas.drawPath(seg3, strokePaint);

    // Tail Fins (bottom left)
    final tail1 = Path();
    tail1.moveTo(w * 0.55, h * 0.82);
    tail1.quadraticBezierTo(w * 0.42, h * 0.74, w * 0.36, h * 0.78);
    canvas.drawPath(tail1, strokePaint);

    final tail2 = Path();
    tail2.moveTo(w * 0.55, h * 0.82);
    tail2.quadraticBezierTo(w * 0.45, h * 0.92, w * 0.40, h * 0.92);
    canvas.drawPath(tail2, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SeafoodLobsterPainter oldDelegate) => oldDelegate.color != color;
}

class FourCirclesGridIcon extends StatelessWidget {
  const FourCirclesGridIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FourCirclesGridPainter(color: color),
    );
  }
}

class _FourCirclesGridPainter extends CustomPainter {
  const _FourCirclesGridPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.075;

    final w = size.width;
    final h = size.height;
    final r = w * 0.15;

    canvas.drawCircle(Offset(w * 0.30, h * 0.30), r, strokePaint);
    canvas.drawCircle(Offset(w * 0.70, h * 0.30), r, strokePaint);
    canvas.drawCircle(Offset(w * 0.30, h * 0.70), r, strokePaint);
    canvas.drawCircle(Offset(w * 0.70, h * 0.70), r, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _FourCirclesGridPainter oldDelegate) => oldDelegate.color != color;
}

class ChineseNoodleIcon extends StatelessWidget {
  const ChineseNoodleIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _ChineseNoodlePainter(color: color),
    );
  }
}

class _ChineseNoodlePainter extends CustomPainter {
  const _ChineseNoodlePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    // Noodle Bowl
    final bowl = Path();
    bowl.moveTo(w * 0.16, h * 0.54);
    bowl.cubicTo(w * 0.16, h * 0.94, w * 0.84, h * 0.94, w * 0.84, h * 0.54);
    bowl.close();
    canvas.drawPath(bowl, strokePaint);

    // Chopsticks lifting noodles
    final stick1 = Path();
    stick1.moveTo(w * 0.20, h * 0.40);
    stick1.lineTo(w * 0.82, h * 0.14);
    canvas.drawPath(stick1, strokePaint);

    final stick2 = Path();
    stick2.moveTo(w * 0.14, h * 0.50);
    stick2.lineTo(w * 0.76, h * 0.24);
    canvas.drawPath(stick2, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _ChineseNoodlePainter oldDelegate) => oldDelegate.color != color;
}

class MexicanTacoIcon extends StatelessWidget {
  const MexicanTacoIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _MexicanTacoPainter(color: color),
    );
  }
}

class _MexicanTacoPainter extends CustomPainter {
  const _MexicanTacoPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    // Taco Shell Arc
    final shell = Path();
    shell.moveTo(w * 0.12, h * 0.74);
    shell.cubicTo(w * 0.12, h * 0.26, w * 0.88, h * 0.26, w * 0.88, h * 0.74);
    canvas.drawPath(shell, strokePaint);

    final innerShell = Path();
    innerShell.moveTo(w * 0.12, h * 0.74);
    innerShell.quadraticBezierTo(w * 0.50, h * 0.86, w * 0.88, h * 0.74);
    canvas.drawPath(innerShell, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _MexicanTacoPainter oldDelegate) => oldDelegate.color != color;
}

class ThaiSoupIcon extends StatelessWidget {
  const ThaiSoupIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _ThaiSoupPainter(color: color),
    );
  }
}

class _ThaiSoupPainter extends CustomPainter {
  const _ThaiSoupPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final bowl = Path();
    bowl.moveTo(w * 0.14, h * 0.54);
    bowl.cubicTo(w * 0.14, h * 0.94, w * 0.86, h * 0.94, w * 0.86, h * 0.54);
    bowl.close();
    canvas.drawPath(bowl, strokePaint);

    final spoon = Path();
    spoon.moveTo(w * 0.70, h * 0.50);
    spoon.lineTo(w * 0.82, h * 0.16);
    canvas.drawPath(spoon, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _ThaiSoupPainter oldDelegate) => oldDelegate.color != color;
}

class SteakhouseIcon extends StatelessWidget {
  const SteakhouseIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SteakhousePainter(color: color),
    );
  }
}

class _SteakhousePainter extends CustomPainter {
  const _SteakhousePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final steak = Path();
    steak.moveTo(w * 0.20, h * 0.40);
    steak.cubicTo(w * 0.20, h * 0.20, w * 0.80, h * 0.20, w * 0.80, h * 0.45);
    steak.cubicTo(w * 0.80, h * 0.75, w * 0.20, h * 0.75, w * 0.20, h * 0.40);
    canvas.drawPath(steak, strokePaint);

    final g1 = Path();
    g1.moveTo(w * 0.35, h * 0.34);
    g1.lineTo(w * 0.55, h * 0.58);
    canvas.drawPath(g1, strokePaint);

    final g2 = Path();
    g2.moveTo(w * 0.48, h * 0.30);
    g2.lineTo(w * 0.68, h * 0.54);
    canvas.drawPath(g2, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SteakhousePainter oldDelegate) => oldDelegate.color != color;
}

class HealthySaladIcon extends StatelessWidget {
  const HealthySaladIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _HealthySaladPainter(color: color),
    );
  }
}

class _HealthySaladPainter extends CustomPainter {
  const _HealthySaladPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final leaf = Path();
    leaf.moveTo(w * 0.20, h * 0.70);
    leaf.quadraticBezierTo(w * 0.20, h * 0.20, w * 0.80, h * 0.20);
    leaf.quadraticBezierTo(w * 0.80, h * 0.70, w * 0.20, h * 0.70);
    canvas.drawPath(leaf, strokePaint);

    final vein = Path();
    vein.moveTo(w * 0.20, h * 0.70);
    vein.quadraticBezierTo(w * 0.50, h * 0.50, w * 0.80, h * 0.20);
    canvas.drawPath(vein, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _HealthySaladPainter oldDelegate) => oldDelegate.color != color;
}

class FilterFunnelIcon extends StatelessWidget {
  const FilterFunnelIcon({this.size = 24, this.color = AppColors.goldDeep, super.key});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FilterFunnelPainter(color: color),
    );
  }
}

class _FilterFunnelPainter extends CustomPainter {
  const _FilterFunnelPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path();
    path.moveTo(w * 0.14, h * 0.18);
    path.lineTo(w * 0.86, h * 0.18);
    path.lineTo(w * 0.58, h * 0.54);
    path.lineTo(w * 0.58, h * 0.86);
    path.lineTo(w * 0.42, h * 0.76);
    path.lineTo(w * 0.42, h * 0.54);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FilterFunnelPainter oldDelegate) => oldDelegate.color != color;
}

class BrandMark extends StatelessWidget {
  const BrandMark({this.compact = false, this.centered = false, super.key});

  final bool compact;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final title = RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'BookEatSerif',
          fontSize: compact ? 30 : 48,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          height: 1.05,
        ),
        children: <InlineSpan>[
  TextSpan(
    text: 'Dini',
    style: TextStyle(
      color: dark ? Colors.white : const Color(0xFF10131A),
      fontWeight: FontWeight.w900,
    ),
  ),
  const TextSpan(
    text: 'Bee',
    style: TextStyle(
      color: AppColors.goldDeep,
      fontWeight: FontWeight.w900,
    ),
  ),
],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: <Widget>[
        Image.asset(
          'assets/images/dinibee_bee_logo.png',
          width: compact ? 42 : 64,
          height: compact ? 34 : 52,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        const SizedBox(height: 6),
        title,
      ],
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.onTap,
    this.radius = 14,
    this.color,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderRadius = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: color ?? theme.colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class ThemeQuickButton extends StatelessWidget {
  const ThemeQuickButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    return IconButton.filledTonal(
      tooltip: controller.isDark ? 'Use light theme' : 'Use dark theme',
      onPressed: controller.toggle,
      icon: Icon(
        controller.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
        color: AppColors.goldDeep,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.action,
    this.onAction,
    super.key,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action!,
              style: const TextStyle(color: AppColors.goldDeep),
            ),
          ),
      ],
    );
  }
}

class SearchBox extends StatelessWidget {
  const SearchBox({
    this.onTap,
    this.onFilterTap,
    this.vegFilterActive = false,
    super.key,
  });

  final VoidCallback? onTap;
  final VoidCallback? onFilterTap;
  final bool vegFilterActive;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            readOnly: onTap != null,
            onTap: onTap,
            decoration: InputDecoration(
              hintText: 'Search for restaurant or cuisine',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.tune_rounded),
                onPressed: onFilterTap,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onFilterTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'VEG',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 2),
                Transform.scale(
                  scale: 0.75,
                  child: Switch(
                    value: vegFilterActive,
                    activeColor: AppColors.goldDeep,
                    onChanged: (val) {
                      if (onFilterTap != null) onFilterTap!();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class VegFilterPopoverDialog extends StatefulWidget {
  const VegFilterPopoverDialog({
    required this.currentOption,
    required this.onApply,
    super.key,
  });

  final String currentOption;
  final ValueChanged<String> onApply;

  @override
  State<VegFilterPopoverDialog> createState() => _VegFilterPopoverDialogState();
}

class _VegFilterPopoverDialogState extends State<VegFilterPopoverDialog> {
  late String _selectedOption;

  @override
  void initState() {
    super.initState();
    _selectedOption = widget.currentOption;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = dark ? AppColors.darkSurface : Colors.white;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 60),
      alignment: Alignment.topRight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          // Top notch pointer arrow pointing up
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: CustomPaint(
              size: const Size(18, 10),
              painter: _NotchPainter(color: cardBg),
            ),
          ),
          Container(
            width: 285,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'See veg dishes from',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => setState(() => _selectedOption = 'all'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: <Widget>[
                        Radio<String>(
                          value: 'all',
                          groupValue: _selectedOption,
                          activeColor: AppColors.goldDeep,
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedOption = val);
                          },
                        ),
                        const Text(
                          'All restaurants',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _selectedOption = 'pure_veg'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: <Widget>[
                        Radio<String>(
                          value: 'pure_veg',
                          groupValue: _selectedOption,
                          activeColor: AppColors.goldDeep,
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedOption = val);
                          },
                        ),
                        const Expanded(
                          child: Text(
                            'Pure Veg restaurants only',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _selectedOption = 'pure_non_veg'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: <Widget>[
                        Radio<String>(
                          value: 'pure_non_veg',
                          groupValue: _selectedOption,
                          activeColor: AppColors.goldDeep,
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedOption = val);
                          },
                        ),
                        const Expanded(
                          child: Text(
                            'Pure Non-Veg restaurants only',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onApply(_selectedOption);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.goldDeep,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Apply',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotchPainter extends CustomPainter {
  const _NotchPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void showVegFilterModalSheet(
  BuildContext context, {
  required String currentOption,
  required ValueChanged<String> onApply,
}) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    builder: (_) => VegFilterPopoverDialog(
      currentOption: currentOption,
      onApply: onApply,
    ),
  );
}

class HeroRestaurantBanner extends StatelessWidget {
  const HeroRestaurantBanner({this.onBook, super.key});

  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    const textColor = Colors.white;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 154,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset('assets/images/Chinese/cuisine_continental.png', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    Color(0xE6000000),
                    Color(0x8C000000),
                    Color(0x08000000),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Good Food\nGood Mood',
                    style: TextStyle(
                      color: textColor,
                      fontFamily: 'BookEatSerif',
                      fontSize: 26,
                      height: 0.95,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Discover the best places\nand book your table now.',
                    style: TextStyle(
                      color: textColor.withValues(alpha: 0.88),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RestaurantSmallCard extends StatelessWidget {
  const RestaurantSmallCard({
    required this.restaurant,
    this.onTap,
    this.isTopRanked = false,
    this.rank,
    super.key,
  });

  final Restaurant restaurant;
  final VoidCallback? onTap;
  final bool isTopRanked;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 188,
      child: SurfaceCard(
        onTap: onTap,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
              child: AspectRatio(
                aspectRatio: 1.65,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    BackendImage(restaurant.image, fit: BoxFit.cover),
                    // Like button with live count
                    Positioned(
                      right: 8,
                      top: 8,
                      child: ListenableBuilder(
                        listenable: RestaurantLikesService.instance,
                        builder: (context, _) {
                          final isLiked = RestaurantLikesService.instance.isLiked(restaurant.id);
                          final count = RestaurantLikesService.instance.getLikesCount(restaurant.id);
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              RestaurantLikesService.instance.toggleLike(
                                restaurant.id,
                                restaurantName: restaurant.name,
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 5,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    size: 14,
                                    color: isLiked ? Colors.redAccent : Colors.grey.shade700,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: isLiked ? Colors.redAccent : Colors.grey.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (isTopRanked || (rank != null && rank! <= 3))
                      Positioned(
                        left: 8,
                        top: 8,
                        child: ListenableBuilder(
                          listenable: RestaurantLikesService.instance,
                          builder: (context, _) {
                            final count = RestaurantLikesService.instance.getLikesCount(restaurant.id);
                            final showMostLiked = isTopRanked && count > 0;
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: showMostLiked ? AppColors.goldDeep : Colors.black87,
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    showMostLiked ? Icons.local_fire_department_rounded : Icons.military_tech_rounded,
                                    size: 12,
                                    color: showMostLiked ? Colors.white : AppColors.gold,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    showMostLiked ? '#1 Most Liked' : '#$rank',
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    restaurant.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    restaurant.cuisine,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.star_rounded,
                          size: 15, color: AppColors.gold),
                      const SizedBox(width: 3),
                      Text('${restaurant.rating}'),
                      const Spacer(),
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.goldDeep,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          restaurant.distance,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RestaurantListCard extends StatelessWidget {
  const RestaurantListCard({
    required this.restaurant,
    this.onTap,
    this.compact = false,
    super.key,
  });

  final Restaurant restaurant;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              width: compact ? 92 : 116,
              height: compact ? 86 : 104,
              child: BackendImage(restaurant.logoImage.isNotEmpty ? restaurant.logoImage : restaurant.image, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          restaurant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      ListenableBuilder(
                        listenable: RestaurantLikesService.instance,
                        builder: (context, _) {
                          final isLiked = RestaurantLikesService.instance.isLiked(restaurant.id);
                          final count = RestaurantLikesService.instance.getLikesCount(restaurant.id);
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              RestaurantLikesService.instance.toggleLike(
                                restaurant.id,
                                restaurantName: restaurant.name,
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    size: 19,
                                    color: isLiked ? Colors.redAccent : Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isLiked ? Colors.redAccent : Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${restaurant.cuisine}  •  ${restaurant.diningStyle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 5,
                    children: <Widget>[
                      _Meta(
                        icon: Icons.star_rounded,
                        text: '${restaurant.rating}  (${restaurant.reviewCount})',
                      ),
                      if (restaurant.waitTime.trim().isNotEmpty)
                        _Meta(icon: Icons.schedule, text: restaurant.waitTime),
                      if (restaurant.distance.trim().isNotEmpty)
                        _Meta(
                          icon: Icons.location_on_outlined,
                          text: restaurant.distance,
                        ),
                      if (restaurant.priceLevel.trim().isNotEmpty)
                        _Meta(
                          icon: Icons.payments_outlined,
                          text: restaurant.priceLevel,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.goldDeep),
        const SizedBox(width: 3),
        Text(text, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    this.color = AppColors.success,
    super.key,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class BookEatBottomNavigation extends StatelessWidget {
  const BookEatBottomNavigation({required this.currentIndex, super.key});

  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final routeName = ModalRoute.of(context)?.settings.name;

    final routes = <String>[
      AppRoutes.home,
      AppRoutes.myBookings,
      AppRoutes.dineTicket,
      AppRoutes.takeawayOrderStatus,
      AppRoutes.profile,
    ];

    void open(int index) {
      final next = routes[index];
      if (routeName == next) return;
      Navigator.of(context).pushNamedAndRemoveUntil(next, (_) => false);
    }

    return BottomNavigationBar(
      currentIndex: currentIndex.clamp(0, 4),
      type: BottomNavigationBarType.fixed,
      onTap: open,
      selectedItemColor: AppColors.goldDeep,
      unselectedItemColor: Theme.of(context).textTheme.bodySmall?.color,
      selectedFontSize: 11,
      unselectedFontSize: 11,
      iconSize: 22,
      elevation: 8,
      backgroundColor: Theme.of(context).colorScheme.surface,
      items: <BottomNavigationBarItem>[
        const BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.calendar_today_outlined),
          activeIcon: Icon(Icons.calendar_month_rounded),
          label: 'Bookings',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.groups_outlined),
          activeIcon: Icon(Icons.groups_rounded, color: AppColors.goldDeep),
          label: 'DineTicket',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.shopping_bag_outlined),
          activeIcon: Icon(Icons.shopping_bag_rounded),
          label: 'Orders',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.person_outline_rounded),
          activeIcon: Icon(Icons.person_rounded),
          label: 'Profile',
        ),
      ],
    );
  }
}

class BookingProgress extends StatelessWidget {
  const BookingProgress({required this.activeStep, this.isMember, super.key});

  final int activeStep;
  final bool? isMember;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: BookingDraftState.instance,
      builder: (context, _) {
        final memberStatus = isMember ?? BookingDraftState.instance.isMembershipMember;
        final labels = <String>[
          'Date & Time',
          'Guests',
          memberStatus ? 'Pre-Order' : 'Menu',
          'Confirm',
        ];

        final icons = <IconData>[
          Icons.calendar_month_outlined,
          Icons.person_outline_rounded,
          memberStatus ? Icons.receipt_long_outlined : Icons.restaurant_menu_rounded,
          Icons.check_rounded,
        ];

        return SizedBox(
          height: 62,
          child: Stack(
            children: <Widget>[
              Positioned(
                left: 34,
                right: 34,
                top: 16,
                child: Row(
                  children: List<Widget>.generate(
                    3,
                    (index) => Expanded(
                      child: Container(
                        height: 2,
                        color: index < activeStep
                            ? AppColors.gold
                            : Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: List<Widget>.generate(4, (index) {
                  final completed = index < activeStep;
                  final active = index == activeStep;
                  final highlighted = completed || active;
                  return Expanded(
                    child: Column(
                      children: <Widget>[
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.gold
                                : Theme.of(context).colorScheme.surface,
                            border: Border.all(
                              color: highlighted
                                  ? AppColors.gold
                                  : Theme.of(context).colorScheme.outline,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox(
                            width: 33,
                            height: 33,
                            child: Icon(
                              completed ? Icons.check_rounded : icons[index],
                              size: 17,
                              color: active
                                  ? const Color(0xFF201700)
                                  : highlighted
                                      ? AppColors.goldDeep
                                      : Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          labels[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: highlighted
                                ? AppColors.goldDeep
                                : Theme.of(context).textTheme.bodySmall?.color,
                            fontSize: 8.5,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

class RestaurantBookingHeader extends StatelessWidget {
  const RestaurantBookingHeader({
    this.showBookingMeta = true,
    this.showTable = false,
    super.key,
  });

  final bool showBookingMeta;
  final bool showTable;

  @override
  Widget build(BuildContext context) {
    final restaurant = BookingDraftState.instance.restaurant;
    if (restaurant == null) {
      return const SurfaceCard(child: Text('Please select a restaurant first.'));
    }
    return SurfaceCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 112,
              height: 94,
              child: BackendImage(restaurant.logoImage.isNotEmpty ? restaurant.logoImage : restaurant.image, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(restaurant.name,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 3),
                Text(
                  '${restaurant.cuisine}  •  ${restaurant.diningStyle}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                if (showBookingMeta)
                  ListenableBuilder(
                    listenable: BookingDraftState.instance,
                    builder: (context, _) {
                      final draft = BookingDraftState.instance;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: <Widget>[
                          _Meta(
                              icon: Icons.calendar_month_outlined,
                              text: draft.selectedDate),
                          _Meta(icon: Icons.schedule, text: draft.selectedTime),
                          _Meta(
                              icon: Icons.people_outline,
                              text: draft.guestsText),
                          if (showTable)
                            _Meta(
                                icon: Icons.table_restaurant_outlined,
                                text: draft.tableHeaderMetaText),
                        ],
                      );
                    },
                  )
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 5,
                    children: <Widget>[
                      _Meta(
                          icon: Icons.star_rounded,
                          text:
                              '${restaurant.rating} (${restaurant.reviewCount} Reviews)'),
                      _Meta(
                          icon: Icons.location_on_outlined,
                          text: restaurant.distance),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BookingFooter extends StatelessWidget {
  const BookingFooter({
    required this.label,
    required this.onPressed,
    this.trailing,
    this.showNavigation = true,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final String? trailing;
  final bool showNavigation;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      elevation: 8,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SafeArea(
            top: false,
            bottom: !showNavigation,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
              child: ElevatedButton(
                onPressed: onPressed,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        label,
                        textAlign: trailing != null ? TextAlign.left : TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (trailing != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Text(trailing!),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (showNavigation) const BookEatBottomNavigation(currentIndex: 1),
        ],
      ),
    );
  }
}

class BookingInfoRow extends StatelessWidget {
  const BookingInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 19, color: AppColors.goldDeep),
          const SizedBox(width: 11),
          Expanded(child: Text(label)),
          const SizedBox(width: 14),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(color: valueColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class AmountRow extends StatelessWidget {
  const AmountRow({
    required this.label,
    required this.amount,
    this.emphasized = false,
    this.success = false,
    super.key,
  });

  final String label;
  final String amount;
  final bool emphasized;
  final bool success;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                  fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              color: success
                  ? AppColors.success
                  : emphasized
                      ? AppColors.goldDeep
                      : null,
              fontSize: emphasized ? 18 : 14,
              fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class OrderLine extends StatelessWidget {
  const OrderLine({
    required this.dish,
    this.quantity = 1,
    this.onRemove,
    this.onAdd,
    super.key,
  });

  final Dish dish;
  final int quantity;
  final VoidCallback? onRemove;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: SizedBox(
              width: 52,
              height: 52,
              child: BackendImage(
                dish.image,
                fit: BoxFit.cover,
                width: 52,
                height: 52,
                fallbackAsset: 'assets/images/chef_cooking.png',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(dish.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  dish.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(Icons.remove_circle_outline,
                  color: AppColors.goldDeep),
            ),
          Text('$quantity',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          if (onAdd != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onAdd,
              icon: const Icon(Icons.add_circle_outline,
                  color: AppColors.goldDeep),
            ),
          if (onAdd == null) ...<Widget>[
            const SizedBox(width: 12),
            Text('₹${dish.price * quantity}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ],
      ),
    );
  }
}

void showBookEatMessage(BuildContext context, String message) {
  final messenger =
      (context.mounted ? ScaffoldMessenger.maybeOf(context) : null) ??
          globalScaffoldMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
