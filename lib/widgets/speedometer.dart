import 'package:flutter/material.dart';

class SpeedometerWidget extends StatelessWidget {
  final double speedKmh;
  final double size;

  const SpeedometerWidget({
    Key? key,
    required this.speedKmh,
    this.size = 110,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final speed = speedKmh < 0 ? 0.0 : speedKmh;
    final speedInt = speed.round();

    Color accentColor;
    if (speed < 30) {
      accentColor = const Color(0xFF00E5FF); // Cyan
    } else if (speed < 70) {
      accentColor = const Color(0xFF00E676); // Green
    } else if (speed < 110) {
      accentColor = const Color(0xFFFFB300); // Amber
    } else {
      accentColor = const Color(0xFFFF3D00); // Red
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accentColor.withOpacity(0.2),
            Colors.transparent,
          ],
        ),
        border: Border.all(
          color: accentColor.withOpacity(0.8),
          width: 3.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$speedInt',
            style: TextStyle(
              fontSize: size * 0.32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -1.0,
            ),
          ),
          Text(
            'km/h',
            style: TextStyle(
              fontSize: size * 0.13,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}
