// import 'package:flutter/material.dart';
// import 'package:smart_seat_solutions/models/stroke_count_model.dart';
//
// class StatCardList extends StatelessWidget {
//   final String title;
//   final List<StrokeComponent> items;
//   final bool isDark;
//
//   const StatCardList({
//     Key? key,
//     required this.title,
//     required this.items,
//     this.isDark = true,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final bg = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//       decoration: BoxDecoration(
//         color: bg,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: isDark ? Colors.white.withOpacity(0.04) : Colors.black12),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(6),
//                 decoration: BoxDecoration(
//                   color: isDark ? Colors.blue.withOpacity(0.06) : Colors.blue.withOpacity(0.08),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Icon(Icons.list, color: isDark ? Colors.lightBlueAccent : Colors.blueAccent, size: 18),
//               ),
//               const Spacer(),
//             ],
//           ),
//           const SizedBox(height: 10),
//           Text(
//             title,
//             style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 11),
//           ),
//           const SizedBox(height: 8),
//           SizedBox(
//             height: 200, // Fixed height with scroll
//             child: ListView.separated(
//               itemCount: items.length,
//               separatorBuilder: (_, __) => Divider(color: isDark ? Colors.white10 : Colors.black12),
//               itemBuilder: (context, index) {
//                 final item = items[index];
//                 return Padding(
//                   padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Expanded(
//                         child: Text(
//                           item.component,
//                           style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontWeight: FontWeight.w500),
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//                       const SizedBox(width: 10),
//                       Text(
//                         item.strokes.toString(),
//                         style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
//                       ),
//                     ],
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
//


import 'package:flutter/material.dart';
import 'package:smart_seat_solutions/models/stroke_count_model.dart';

// Helper to filter by prefix
List<StrokeComponent> filterItems(List<StrokeComponent> items, List<String> prefixes) {
  return items.where((item) => prefixes.any((p) => item.component.toLowerCase().startsWith(p))).toList();
}

class StatCardList extends StatelessWidget {
  final String title;
  final List<StrokeComponent> items;
  final bool isDark;

  const StatCardList({
    Key? key,
    required this.title,
    required this.items,
    this.isDark = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? Colors.white.withOpacity(0.02) : Colors.white;

    // Filtered data
    final suspensionItems = filterItems(items, ['suspension']);
    final lumbarItems = filterItems(items, ['lumbar']);
    final climateItems = filterItems(items, ['heater', 'fan']);

    // Section builder
    Widget section(String sectionTitle, List<StrokeComponent> secItems) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          sectionTitle,
          style: TextStyle(
            color: isDark ? Colors.lightBlueAccent : Colors.blue,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        ...secItems.map((item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.component,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                item.strokes.toString(),
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        )),
        const SizedBox(height: 8),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.04) : Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isDark ? Colors.blue.withOpacity(0.06) : Colors.blue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.list, color: isDark ? Colors.lightBlueAccent : Colors.blueAccent, size: 18),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 11),
          ),
          const SizedBox(height: 8),
          // Stroke sectioned list
          SizedBox(
            height: 200,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (suspensionItems.isNotEmpty)
                    section('Suspension Strokes', suspensionItems),
                  if (lumbarItems.isNotEmpty)
                    section('Lumbar Strokes', lumbarItems),
                  if (climateItems.isNotEmpty)
                    section('Climate Control Strokes', climateItems),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
