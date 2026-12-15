import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';

class PriceHistoryChart extends StatelessWidget {
  const PriceHistoryChart({super.key, required this.points, this.height = 180});

  final List<SharePricePoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final chronological = points.reversed.toList();
    if (chronological.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('No price history yet')),
      );
    }

    final spots = <FlSpot>[
      for (var i = 0; i < chronological.length; i++)
        FlSpot(i.toDouble(), Money.parse(chronological[i].price).toDouble()),
    ];
    final values = spots.map((spot) => spot.y).toList();
    final lowest = values.reduce((a, b) => a < b ? a : b);
    final highest = values.reduce((a, b) => a > b ? a : b);
    final padding = highest == lowest ? (highest * 0.05).clamp(1.0, 10.0) : 0.0;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: lowest - padding,
          maxY: highest + padding,
          gridData: FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 48),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: chronological.length <= 8,
                interval: chronological.length <= 1
                    ? 1
                    : (chronological.length / 4).ceilToDouble(),
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= chronological.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      AddisTime.formatShort(chronological[index].at),
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: AppColors.gold,
              barWidth: 3,
              dotData: FlDotData(show: spots.length <= 8),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.gold.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
