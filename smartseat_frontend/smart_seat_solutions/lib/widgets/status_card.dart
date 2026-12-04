import 'package:flutter/material.dart';

class StatusCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool online;
  final bool isDark;


  const StatusCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.online,
    this.isDark = true,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? Colors.white.withOpacity(0.03) : Colors.white;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.04) : Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isDark ? Colors.blue.withOpacity(0.14) : Colors.blue.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(child: Icon(Icons.multiline_chart, color: Colors.lightBlueAccent)),
          ),
          const SizedBox(width: 12),
          // Expanded(
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Text(title, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
          //       const SizedBox(height: 4),
          //       Text(subtitle, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 12)),
          //     ],
          //   ),
          // ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, // add this line
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 14, // optionally slightly smaller font size
                  ),
                ),
                const SizedBox(height: 2),  // reduced from 4
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontSize: 11,  // slightly smaller font
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: online ? (isDark ? Colors.green.shade900 : Colors.green.shade100) : (isDark ? Colors.orange.shade900 : Colors.grey.shade200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(online ? 'Online' : 'Offline', style: TextStyle(color: online ? Colors.greenAccent : Colors.orangeAccent)),
          )
        ],
      ),
    );
  }
}
