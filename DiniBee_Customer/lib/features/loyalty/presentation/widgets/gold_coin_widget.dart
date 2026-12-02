import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';

class GoldCoinWidget extends StatelessWidget {
  final double size;
  final bool isStacked;
  final bool showStar;

  const GoldCoinWidget({
    super.key,
    this.size = 54.0,
    this.isStacked = false,
    this.showStar = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!isStacked) {
      return _buildSingleCoin(size);
    }

    return SizedBox(
      width: size * 1.4,
      height: size * 1.2,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // Back Coin 1
          Positioned(
            left: 4,
            top: 2,
            child: _buildSingleCoin(size * 0.72, opacity: 0.85),
          ),
          // Back Coin 2
          Positioned(
            right: 4,
            top: 6,
            child: _buildSingleCoin(size * 0.78, opacity: 0.9),
          ),
          // Front Main Coin
          Positioned(
            bottom: 0,
            child: _buildSingleCoin(size, opacity: 1.0),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleCoin(double coinSize, {double opacity = 1.0}) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: coinSize,
        height: coinSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.3, -0.3),
            radius: 0.85,
            colors: [
              Color(0xFFFFF59D), // Bright highlight
              Color(0xFFFFD54F),
              Color(0xFFE8A000), // BookEat Gold
              Color(0xFFC67D00), // Dark gold border rim
            ],
            stops: [0.0, 0.35, 0.75, 1.0],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.goldDeep.withValues(alpha: 0.3),
              blurRadius: coinSize * 0.15,
              offset: Offset(0, coinSize * 0.08),
            ),
          ],
        ),
        padding: EdgeInsets.all(coinSize * 0.08),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFFFF9C4).withValues(alpha: 0.8),
              width: coinSize * 0.04,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFECB3),
                Color(0xFFF5A800),
                Color(0xFFB76E00),
              ],
            ),
          ),
          child: Center(
            child: showStar
                ? Icon(
                    Icons.star_rounded,
                    size: coinSize * 0.52,
                    color: Colors.white,
                    shadows: const [
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  )
                : Text(
                    'P',
                    style: TextStyle(
                      fontFamily: 'BookEatSans',
                      fontSize: coinSize * 0.42,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
