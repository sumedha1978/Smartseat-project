// import 'package:flutter/material.dart';
//
// class StatCard extends StatelessWidget {
//   final String title;
//   final String value;
//   final double? progress; // 0..1 (optional)
//   final IconData icon;
//   final bool isDark;
//
//   const StatCard({
//     super.key,
//     required this.title,
//     required this.value,
//     required this.icon,
//     this.progress,
//     this.isDark = true,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final bg = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: bg,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: isDark ? Colors.white.withOpacity(0.04) : Colors.black12),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: isDark ? Colors.blue.withOpacity(0.06) : Colors.blue.withOpacity(0.08),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Icon(icon, color: isDark ? Colors.lightBlueAccent : Colors.blueAccent, size: 20),
//               ),
//               const Spacer(),
//             ],
//           ),
//           const SizedBox(height: 14),
//           Text(title, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 12)),
//           const SizedBox(height: 6),
//           Text(value, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.w700)),
//           if (progress != null) ...[
//             const SizedBox(height: 10),
//             ClipRRect(
//               borderRadius: BorderRadius.circular(6),
//               child: LinearProgressIndicator(
//                 value: progress,
//                 minHeight: 6,
//                 backgroundColor: isDark ? Colors.white12 : Colors.black12,
//                 color: Colors.lightBlueAccent,
//               ),
//             )
//           ]
//         ],
//       ),
//     );
//   }
// }


import 'package:flutter/material.dart';

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final double? progress; // 0..1 (optional)
  final IconData icon;
  final bool isDark;


  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.progress,
    this.isDark = true,

  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), // less padding
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.04) : Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // let height adjust for content inside
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6), // reduced padding
                decoration: BoxDecoration(
                  color: isDark ? Colors.blue.withOpacity(0.06) : Colors.blue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: isDark ? Colors.lightBlueAccent : Colors.blueAccent, size: 18),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 10), // reduced spacing
          Text(title, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 11)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16, fontWeight: FontWeight.w700)),
          if (progress != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: isDark ? Colors.white12 : Colors.black12,
                color: Colors.lightBlueAccent,
              ),
            )
          ]
        ],
      ),
    );
  }
}
