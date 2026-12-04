import 'package:flutter/material.dart';

class TempCard extends StatelessWidget {
  final double currentTemp;
  final int targetTemp;
  final bool isDark;

  const TempCard({super.key, required this.currentTemp, required this.targetTemp, this.isDark = true});

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.04) : Colors.black12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.orange.withOpacity(0.08) : Colors.orange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.thermostat_outlined, color: Colors.orangeAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cabin Temperature', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${currentTemp.toStringAsFixed(1)}°C', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 22, fontWeight: FontWeight.w800)),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Target', style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 12)),
                            Text('$targetTemp°C', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
                          ],
                        )
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // small colored temperature bar
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: ((currentTemp - 18) / (28 - 18)).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: isDark ? Colors.white12 : Colors.black12,
                  color: Colors.lightBlueAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('18°C', style: TextStyle(color: isDark ? Colors.white70 : Colors.black45, fontSize: 12)),
              Text('22°C', style: TextStyle(color: isDark ? Colors.white70 : Colors.black45, fontSize: 12)),
              Text('28°C', style: TextStyle(color: isDark ? Colors.white70 : Colors.black45, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }
}
