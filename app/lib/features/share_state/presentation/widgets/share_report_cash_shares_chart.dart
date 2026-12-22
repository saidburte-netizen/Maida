import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';

/// A dual-axis chart: pooled cash is read on the left axis and sold shares on
/// the right axis. Sold shares are mapped into the cash range so both lines
/// remain visible without changing the underlying values.
class ShareReportCashSharesChart extends StatelessWidget {
  const ShareReportCashSharesChart({
    super.key,
    required this.points,
    this.height = 220,
  });

  final List<ShareReportPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('No pooled cash or share data yet')),
      );
    }

    final cash = points
        .map((p) => Money.parse(p.pooledCash).toDouble())
        .toList();
    final shares = points.map((p) => p.soldShares.toDouble()).toList();
    final cashLow = cash.reduce((a, b) => a < b ? a : b);
    final cashHigh = cash.reduce((a, b) => a > b ? a : b);
    final cashSpread = cashHigh - cashLow;
    final padding = cashSpread == 0
        ? (cashHigh.abs() * 0.05).clamp(1.0, 100.0)
        : cashSpread * 0.15;
    final yMin = cashLow - padding;
    final yMax = cashHigh + padding;

    final shareLow = shares.reduce((a, b) => a < b ? a : b);
    final shareHigh = shares.reduce((a, b) => a > b ? a : b);
    final shareSpread = shareHigh - shareLow;

    double mapShares(double value) {
      if (shareSpread == 0) return (yMin + yMax) / 2;
      return yMin + ((value - shareLow) / shareSpread) * (yMax - yMin);
    }

    double unmapShares(double value) {
      if (shareSpread == 0) return shareHigh;
      return shareLow + ((value - yMin) / (yMax - yMin)) * shareSpread;
    }

    final cashSpots = <FlSpot>[
      for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), cash[i]),
    ];
    final shareSpots = <FlSpot>[
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), mapShares(shares[i])),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: const [
            _LegendDot(color: AppColors.gold, label: 'Pooled cash (ETB)'),
            _LegendDot(color: AppColors.navy, label: 'Sold shares (right)'),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          child: LineChart(
            LineChartData(
              minY: yMin,
              maxY: yMax,
              gridData: FlGridData(show: true, drawVerticalLine: false),
              lineTouchData: const LineTouchData(enabled: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 54,
                    getTitlesWidget: (value, meta) => Text(
                      value.toStringAsFixed(0),
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
                rightTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) => Text(
                      unmapShares(value).round().toString(),
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: points.length <= 8,
                    interval: points.length <= 1
                        ? 1
                        : (points.length / 4).ceilToDouble(),
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          AddisTime.formatShort(points[index].day),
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
                  spots: cashSpots,
                  isCurved: true,
                  color: AppColors.gold,
                  barWidth: 3,
                  dotData: FlDotData(show: points.length <= 8),
                ),
                LineChartBarData(
                  spots: shareSpots,
                  isCurved: true,
                  color: AppColors.navy,
                  barWidth: 3,
                  dashArray: const [6, 4],
                  dotData: FlDotData(show: points.length <= 8),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
