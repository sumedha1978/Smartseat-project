// import 'package:fl_chart/fl_chart.dart';
// import 'package:flutter/material.dart';
//
// class SuspensionHistoryChart extends StatelessWidget {
//   final bool isDark;
//   final List<double> data;
//   final List<String> labels;
//
//   const SuspensionHistoryChart({
//     Key? key,
//     required this.isDark,
//     required this.data,
//     required this.labels,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final bgColor = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//     final textColor = isDark ? Colors.white : Colors.black87;
//
//     return Container(
//       decoration: BoxDecoration(
//         color: bgColor,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       padding: const EdgeInsets.all(18),
//       margin: const EdgeInsets.only(bottom: 18),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Icon(Icons.trending_up, color: Colors.greenAccent, size: 18),
//               const SizedBox(width: 6),
//               Text("Suspension History", style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
//             ],
//           ),
//           const SizedBox(height: 12),
//           SizedBox(
//             height: 200,
//             child: LineChart(
//               LineChartData(
//                 minY: 0,
//                 maxY: 100,
//                 gridData: FlGridData(show: true, horizontalInterval: 25, verticalInterval: 1),
//                 titlesData: FlTitlesData(
//                   leftTitles: AxisTitles(
//                     sideTitles: SideTitles(
//                       showTitles: true,
//                       reservedSize: 36,
//                       getTitlesWidget: (double value, TitleMeta meta) {
//                         return Text(
//                           "${value.toInt()}",
//                           style: TextStyle(
//                             color: textColor.withOpacity(0.7),
//                             fontSize: 12
//                           ),
//                           textAlign: TextAlign.left,
//                         );
//                       },
//                       interval: 25,
//                     ),
//                   ),
//                   bottomTitles: AxisTitles(
//                     sideTitles: SideTitles(
//                       showTitles: true,
//                       reservedSize: 36,
//                       getTitlesWidget: (double value, TitleMeta meta) {
//                         int idx = value.toInt();
//                         return Transform.translate(
//                           offset: Offset(0, 6),
//                           child: Text(
//                             (idx >= 0 && idx < labels.length) ? labels[idx] : '',
//                             style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 10),
//                           ),
//                         );
//                       },
//                       interval: 1,
//                     ),
//                   ),
//                   // Hide top and right titles
//                   rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
//                   topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
//                 ),
//                 borderData: FlBorderData(show: true, border: Border.all(color: Colors.white12)),
//                 lineBarsData: [
//                   LineChartBarData(
//                     isCurved: false,
//                     color: Colors.blueAccent,
//                     barWidth: 3,
//                     dotData: FlDotData(
//                       show: true,
//
//                     ),
//                     spots: List.generate(data.length, (i) => FlSpot(i.toDouble(), data[i])),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class SuspensionHistoryChart extends StatelessWidget {
  final bool isDark;
  final List<double> compressorData;
  final List<double> distanceData;
  final List<String> labels;

  const SuspensionHistoryChart({
    Key? key,
    required this.isDark,
    required this.compressorData,
    required this.distanceData,
    required this.labels,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
    final textColor = isDark ? Colors.white : Colors.black87;

    final maxY = [
      ...compressorData,
      ...distanceData,
    ].reduce((a, b) => a > b ? a : b);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.trending_up, color: Colors.greenAccent, size: 18),
              const SizedBox(width: 6),
              Text(
                "Suspension History",
                style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: (maxY < 200 ? 200 : maxY + 20),
                gridData: FlGridData(show: true, horizontalInterval: 50, verticalInterval: 1),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        return Text(
                          "${value.toInt()}",
                          style: TextStyle(
                            color: textColor.withOpacity(0.7),
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.left,
                        );
                      },
                      interval: 50,
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        int idx = value.toInt();
                        String label = (idx >= 0 && idx < labels.length) ? labels[idx] : '';
                        String mmss = '';
                        if (label.isNotEmpty && label.length == 8) {
                          mmss = label.substring(3); // Extract mm:ss from HH:MM:SS
                        }
                        return Transform.translate(
                          offset: Offset(0, 6),
                          child: Text(
                            mmss,
                            style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 10),
                          ),
                        );
                      },
                      interval: 1,
                    ),
                  ),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    // tooltipBgColor: bgColor.withOpacity(0.85),
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        int idx = spot.x.toInt();
                        String timeLabel = (idx >= 0 && idx < labels.length) ? labels[idx] : '';
                        return LineTooltipItem(
                          '${spot.barIndex == 0 ? "Compressor" : "Distance"}\n$timeLabel\n${spot.y.toStringAsFixed(2)}',
                          TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                borderData: FlBorderData(show: true, border: Border.all(color: Colors.white12)),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: false,
                    color: Colors.blueAccent,
                    barWidth: 3,
                    dotData: FlDotData(show: true),
                    spots: List.generate(
                      compressorData.length,
                          (i) => FlSpot(i.toDouble(), compressorData[i]),
                    ),
                  ),
                  LineChartBarData(
                    isCurved: false,
                    color: Colors.deepOrangeAccent,
                    barWidth: 3,
                    dotData: FlDotData(show: true),
                    spots: List.generate(
                      distanceData.length,
                          (i) => FlSpot(i.toDouble(), distanceData[i]),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12.0, left: 2),
            child: Row(
              children: [
                Icon(Icons.show_chart, color: Colors.blueAccent, size: 18),
                const SizedBox(width: 3),
                Text("Compressor = ${compressorData[compressorData.length -1]}", style: TextStyle(color: textColor, fontSize: 12)),
                const SizedBox(width: 16),
                Icon(Icons.show_chart, color: Colors.deepOrangeAccent, size: 18),
                const SizedBox(width: 3),
                Text("Distance = ${distanceData[distanceData.length -1]}", style: TextStyle(color: textColor, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


