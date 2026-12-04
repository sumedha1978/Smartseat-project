import 'package:flutter/material.dart';

class GlowingIcon extends StatelessWidget {
  final bool isDark;
  const GlowingIcon({super.key, this.isDark = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: isDark
              ? [Colors.blue.withOpacity(0.20), Colors.transparent]
              : [Colors.blue.withOpacity(0.14), Colors.transparent],
          center: const Alignment(0, -0.1),
          radius: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(isDark ? 0.28 : 0.14),
            blurRadius: 28,
            spreadRadius: 8,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.directions_car_rounded,
          color: isDark ? Colors.lightBlueAccent : Colors.blueAccent,
          size: 44,
        ),
      ),
    );
  }
}

