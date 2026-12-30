import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';

const _chartBg = Color(0xFF031E4F);
const _chartGrid = Color(0x14FFFFFF);
const _chartText = Color(0x8CFFFFFF);
const _bullish = Color(0xFF26A69A);
const _bearish = Color(0xFFEF5350);
const _ma5Color = Color(0xFFF4A800);
const _ma10Color = Color(0xFF4FC3F7);
const _ma20Color = Color(0xFFF06292);
const _avgColor = Color(0xFFFFD166);

/// Exchange-style candlestick chart with moving averages, volume, a touch
/// crosshair tooltip, pinch zoom and horizontal scrolling.
class CandlestickChart extends StatefulWidget {
  const CandlestickChart({
    required this.candles,
    this.height = 320,
    this.compact = false,
    this.averageBuyPrice,
    this.interval = '1D',
    super.key,
  });

  final List<ShareCandle> candles;
  final double height;
  final bool compact;
  final double? averageBuyPrice;
  final String interval;

  @override
  State<CandlestickChart> createState() => _CandlestickChartState();
}

class _CandlestickChartState extends State<CandlestickChart> {
  double? _visibleCount;
  int? _endIndex;
  int? _selectedIndex;

  // Gesture baselines for pinch zoom.
  double _scaleStartVisible = 0;
  int _scaleStartEnd = 0;
  double _scaleStartX = 0;
  double _scaleFocalIndex = 0;

  static const _minVisible = 12;
  static const _maxVisible = 160;

  @override
  void didUpdateWidget(covariant CandlestickChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.candles.length != widget.candles.length ||
        oldWidget.interval != widget.interval) {
      _selectedIndex = null;
    }
  }

  ({int start, int end, int visible}) _window(int length) {
    if (length == 0) return (start: 0, end: 0, visible: 0);
    final maxVisible = math.max(1, math.min(length, _maxVisible));
    final minVisible = math.min(_minVisible, maxVisible);
    final defaultVisible = widget.compact ? math.min(42, maxVisible) : 60;
    final visible = (_visibleCount ?? defaultVisible.toDouble()).round().clamp(
      minVisible,
      maxVisible,
    );
    final end = (_endIndex ?? length).clamp(visible, length);
    return (start: end - visible, end: end, visible: visible);
  }

  void _zoom(double factor, int length) {
    final window = _window(length);
    final maxVisible = math.max(1, math.min(length, _maxVisible));
    final minVisible = math.min(_minVisible, maxVisible);
    final next = (window.visible * factor).round().clamp(
      minVisible,
      maxVisible,
    );
    setState(() {
      _visibleCount = next.toDouble();
      _endIndex = window.end;
      _selectedIndex = null;
    });
  }

  void _reset(int length) {
    setState(() {
      _visibleCount = null;
      _endIndex = null;
      _selectedIndex = null;
    });
  }

  void _selectAt(double x, _ChartGeometry geometry, int length) {
    final window = _window(length);
    if (window.visible == 0) return;
    if (x < geometry.plotLeft || x > geometry.plotRight) return;
    final ratio = ((x - geometry.plotLeft) / geometry.plotWidth).clamp(
      0.0,
      0.999,
    );
    final index = window.start + (ratio * window.visible).floor();
    setState(() {
      _selectedIndex = index.clamp(window.start, window.end - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final candles = widget.candles;
    if (candles.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _chartBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.show_chart, color: _chartText, size: 32),
                const SizedBox(height: 8),
                Text(
                  context.l10n.marketNoData,
                  style: const TextStyle(color: _chartText),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final geometry = _ChartGeometry(
            width: width,
            height: widget.height,
            compact: widget.compact,
          );
          final window = _window(candles.length);
          final selected =
              _selectedIndex != null &&
                  _selectedIndex! >= window.start &&
                  _selectedIndex! < window.end
              ? _selectedIndex
              : null;

          Widget paint = CustomPaint(
            key: const Key('candlestick-chart'),
            painter: _CandlePainter(
              candles: candles,
              start: window.start,
              end: window.end,
              geometry: geometry,
              compact: widget.compact,
              interval: widget.interval,
              averageBuyPrice: widget.averageBuyPrice,
              selectedIndex: selected,
            ),
            child: const SizedBox.expand(),
          );

          if (!widget.compact) {
            paint = GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) =>
                  _selectAt(details.localPosition.dx, geometry, candles.length),
              onDoubleTap: () => _reset(candles.length),
              onLongPressStart: (details) =>
                  _selectAt(details.localPosition.dx, geometry, candles.length),
              onLongPressMoveUpdate: (details) =>
                  _selectAt(details.localPosition.dx, geometry, candles.length),
              onLongPressEnd: (_) => setState(() => _selectedIndex = null),
              onScaleStart: (details) {
                final current = _window(candles.length);
                _scaleStartVisible = current.visible.toDouble();
                _scaleStartEnd = current.end;
                _scaleStartX = details.localFocalPoint.dx;
                final ratio =
                    ((_scaleStartX - geometry.plotLeft) / geometry.plotWidth)
                        .clamp(0.0, 1.0);
                _scaleFocalIndex = current.start + ratio * current.visible;
                setState(() => _selectedIndex = null);
              },
              onScaleUpdate: (details) {
                final length = candles.length;
                final maxVisible = math.max(1, math.min(length, _maxVisible));
                final minVisible = math.min(_minVisible, maxVisible);
                if (details.pointerCount >= 2) {
                  final nextVisible = (_scaleStartVisible / details.scale)
                      .round()
                      .clamp(minVisible, maxVisible);
                  final ratio =
                      ((_scaleStartX - geometry.plotLeft) / geometry.plotWidth)
                          .clamp(0.0, 1.0);
                  final nextEnd = (_scaleFocalIndex + (1 - ratio) * nextVisible)
                      .round();
                  setState(() {
                    _visibleCount = nextVisible.toDouble();
                    _endIndex = nextEnd.clamp(nextVisible, length);
                  });
                } else {
                  final current = _window(length);
                  final deltaIndex =
                      -details.focalPointDelta.dx /
                      (geometry.plotWidth / current.visible);
                  final nextEnd = (current.end - deltaIndex).round().clamp(
                    current.visible,
                    length,
                  );
                  if (nextEnd != current.end) {
                    setState(() {
                      _visibleCount = current.visible.toDouble();
                      _endIndex = nextEnd;
                    });
                  }
                }
              },
              child: paint,
            );
          }

          return Semantics(
            label:
                'Candlestick chart, ${candles.length} candles, '
                '${window.visible} visible',
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _chartBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    Positioned.fill(child: paint),
                    if (!widget.compact)
                      Positioned(
                        left: 10,
                        top: 7,
                        child: IgnorePointer(
                          child: _ChartLegend(
                            showAverageBuy: widget.averageBuyPrice != null,
                          ),
                        ),
                      ),
                    if (!widget.compact)
                      Positioned(
                        right: 6,
                        top: 2,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ChartControl(
                              key: const Key('chart-zoom-in'),
                              icon: Icons.add,
                              tooltip: context.l10n.chartZoomIn,
                              onTap: () => _zoom(0.75, candles.length),
                            ),
                            _ChartControl(
                              key: const Key('chart-zoom-out'),
                              icon: Icons.remove,
                              tooltip: context.l10n.chartZoomOut,
                              onTap: () => _zoom(1.33, candles.length),
                            ),
                            _ChartControl(
                              key: const Key('chart-reset'),
                              icon: Icons.center_focus_strong,
                              tooltip: context.l10n.chartResetZoom,
                              onTap: () => _reset(candles.length),
                            ),
                          ],
                        ),
                      ),
                    if (selected != null)
                      Positioned(
                        left: 8,
                        right: 8,
                        top: geometry.topPad + 4,
                        child: IgnorePointer(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: _CrosshairTooltip(candle: candles[selected]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ChartControl extends StatelessWidget {
  const _ChartControl({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 18,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, size: 17, color: Colors.white70),
        ),
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.showAverageBuy});

  final bool showAverageBuy;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, Color color, {bool dotted = false}) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotted)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 2; i++)
                  Container(
                    width: 3,
                    height: 3,
                    margin: const EdgeInsets.only(right: 2),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            )
          else
            Container(
              width: 9,
              height: 2,
              margin: const EdgeInsets.only(right: 4),
              color: color,
            ),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        item(context.l10n.chartLegendMA5, _ma5Color),
        const SizedBox(width: 8),
        item(context.l10n.chartLegendMA10, _ma10Color),
        const SizedBox(width: 8),
        item(context.l10n.chartLegendMA20, _ma20Color),
        if (showAverageBuy) ...[
          const SizedBox(width: 8),
          item(context.l10n.chartAverageBuy, _avgColor, dotted: true),
        ],
      ],
    );
  }
}

class _CrosshairTooltip extends StatelessWidget {
  const _CrosshairTooltip({required this.candle});

  final ShareCandle candle;

  @override
  Widget build(BuildContext context) {
    final color = candle.isBullish ? _bullish : _bearish;
    Widget row(String label, String value, {Color? valueColor}) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white60, fontSize: 10),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xF20A2458),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AddisTime.format(candle.time),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Wrap(
            spacing: 10,
            runSpacing: 2,
            children: [
              row('O', candle.open, valueColor: color),
              row('H', candle.high, valueColor: _bullish),
              row('L', candle.low, valueColor: _bearish),
              row('C', candle.close, valueColor: color),
              row('Vol', '${candle.volume}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartGeometry {
  _ChartGeometry({
    required this.width,
    required this.height,
    required this.compact,
  }) : topPad = compact ? 6 : 30,
       plotLeft = 8,
       plotRight = width - 50,
       bottomAxis = compact ? 16 : 20 {
    plotWidth = math.max(1, plotRight - plotLeft);
    volumeHeight = compact ? 0 : math.max(34, height * 0.16);
    volumeGap = compact ? 0 : 8;
    volumeBottom = height - bottomAxis - 4;
    volumeTop = volumeBottom - volumeHeight;
    priceTop = topPad;
    priceBottom = compact ? height - bottomAxis - 2 : volumeTop - volumeGap;
  }

  final double width;
  final double height;
  final bool compact;
  final double topPad;
  final double plotLeft;
  final double plotRight;
  final double bottomAxis;
  late final double plotWidth;
  late final double volumeHeight;
  late final double volumeGap;
  late final double volumeTop;
  late final double volumeBottom;
  late final double priceTop;
  late final double priceBottom;

  double get priceHeight => math.max(1, priceBottom - priceTop);
}

class _CandlePainter extends CustomPainter {
  _CandlePainter({
    required this.candles,
    required this.start,
    required this.end,
    required this.geometry,
    required this.compact,
    required this.interval,
    required this.averageBuyPrice,
    required this.selectedIndex,
  });

  final List<ShareCandle> candles;
  final int start;
  final int end;
  final _ChartGeometry geometry;
  final bool compact;
  final String interval;
  final double? averageBuyPrice;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final visible = end - start;
    if (visible <= 0) return;

    final closes = <double>[for (final candle in candles) candle.closeValue];
    final ma5 = _movingAverage(closes, 5);
    final ma10 = _movingAverage(closes, 10);
    final ma20 = _movingAverage(closes, 20);

    var low = double.infinity;
    var high = double.negativeInfinity;
    var maxVolume = 1;
    for (var i = start; i < end; i++) {
      final candle = candles[i];
      low = math.min(low, candle.lowValue);
      high = math.max(high, candle.highValue);
      for (final series in [ma5, ma10, ma20]) {
        final value = series[i];
        if (value != null) {
          low = math.min(low, value);
          high = math.max(high, value);
        }
      }
      maxVolume = math.max(maxVolume, candle.volume);
    }
    final avg = averageBuyPrice;
    if (avg != null && avg > 0) {
      low = math.min(low, avg);
      high = math.max(high, avg);
    }
    if (!low.isFinite || !high.isFinite) return;
    var range = high - low;
    if (range <= 0) range = math.max(high.abs() * 0.02, 0.5);
    final pad = range * 0.08;
    final domainMin = low - pad;
    final domainMax = high + pad;
    final domainSpan = domainMax - domainMin;

    double yFor(double value) =>
        g.priceTop + (domainMax - value) / domainSpan * g.priceHeight;
    final slot = g.plotWidth / visible;
    double xFor(int index) => g.plotLeft + (index - start + 0.5) * slot;

    _paintBackground(canvas, size);
    _paintGrid(canvas, domainMin, domainMax, yFor);
    if (!compact) {
      _paintVolume(
        canvas,
        visible: visible,
        slot: slot,
        xFor: xFor,
        maxVolume: maxVolume,
      );
    }
    _paintCandles(canvas, visible: visible, slot: slot, xFor: xFor, yFor: yFor);
    _paintAverageLine(
      canvas,
      values: ma5,
      color: _ma5Color,
      visible: visible,
      xFor: xFor,
      yFor: yFor,
    );
    _paintAverageLine(
      canvas,
      values: ma10,
      color: _ma10Color,
      visible: visible,
      xFor: xFor,
      yFor: yFor,
    );
    _paintAverageLine(
      canvas,
      values: ma20,
      color: _ma20Color,
      visible: visible,
      xFor: xFor,
      yFor: yFor,
    );
    final avgPrice = averageBuyPrice;
    if (avgPrice != null && avgPrice > 0) {
      final y = yFor(avgPrice);
      _drawDashedLine(
        canvas,
        Offset(g.plotLeft, y),
        Offset(g.plotRight, y),
        Paint()
          ..color = _avgColor
          ..strokeWidth = 1.2,
        dash: 5,
        gap: 4,
      );
    }
    _paintTimeAxis(canvas, visible: visible, xFor: xFor);
    _paintCrosshair(canvas, xFor: xFor, yFor: yFor, domainMax: domainMax);
  }

  void _paintBackground(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _chartBg);
  }

  void _paintGrid(
    Canvas canvas,
    double domainMin,
    double domainMax,
    double Function(double) yFor,
  ) {
    final g = geometry;
    final grid = Paint()
      ..color = _chartGrid
      ..strokeWidth = 1;
    const steps = 4;
    for (var step = 0; step <= steps; step++) {
      final value = domainMax - (domainMax - domainMin) * step / steps;
      final y = yFor(value);
      canvas.drawLine(Offset(g.plotLeft, y), Offset(g.plotRight, y), grid);
      _drawText(
        canvas,
        value.toStringAsFixed(2),
        Offset(g.plotRight + 5, y - 6),
        color: _chartText,
        fontSize: 9,
      );
    }
    if (!compact) {
      final volTop = g.volumeTop;
      canvas.drawLine(
        Offset(g.plotLeft, volTop),
        Offset(g.plotRight, volTop),
        grid,
      );
    }
  }

  void _paintVolume(
    Canvas canvas, {
    required int visible,
    required double slot,
    required double Function(int) xFor,
    required int maxVolume,
  }) {
    final g = geometry;
    final bodyWidth = (slot * 0.62).clamp(1.5, 10).toDouble();
    for (var i = start; i < end; i++) {
      final volume = candles[i].volume;
      if (volume <= 0) continue;
      final fraction = (volume / maxVolume).clamp(0.0, 1.0);
      final height = math.max<double>(1, fraction * g.volumeHeight);
      final x = xFor(i);
      final color = (candles[i].isBullish ? _bullish : _bearish).withValues(
        alpha: 0.55,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x - bodyWidth / 2,
            g.volumeBottom - height,
            bodyWidth,
            height,
          ),
          const Radius.circular(1),
        ),
        Paint()..color = color,
      );
    }
  }

  void _paintCandles(
    Canvas canvas, {
    required int visible,
    required double slot,
    required double Function(int) xFor,
    required double Function(double) yFor,
  }) {
    final g = geometry;
    final bodyWidth = (slot * 0.62).clamp(1.5, 11).toDouble();
    final wick = Paint()
      ..strokeWidth = math.max<double>(1, bodyWidth * 0.14)
      ..strokeCap = StrokeCap.round;
    for (var i = start; i < end; i++) {
      final candle = candles[i];
      final color = candle.isBullish ? _bullish : _bearish;
      final x = xFor(i);
      final openY = yFor(candle.openValue);
      final closeY = yFor(candle.closeValue);
      final highY = yFor(candle.highValue);
      final lowY = yFor(candle.lowValue);
      wick.color = color;
      canvas.drawLine(Offset(x, highY), Offset(x, lowY), wick);
      final top = math.min(openY, closeY);
      final bottom = math.max(openY, closeY);
      final height = math.max(1.4, bottom - top);
      final rect = Rect.fromCenter(
        center: Offset(x, top + height / 2),
        width: bodyWidth,
        height: height,
      );
      if (candle.isBullish) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(1)),
          Paint()..color = color,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(1)),
          Paint()
            ..color = _chartBg
            ..style = PaintingStyle.fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(1)),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, bodyWidth * 0.18),
        );
      }
    }
  }

  void _paintAverageLine(
    Canvas canvas, {
    required List<double?> values,
    required Color color,
    required int visible,
    required double Function(int) xFor,
    required double Function(double) yFor,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final path = Path();
    var started = false;
    for (var i = start; i < end; i++) {
      final value = values[i];
      if (value == null) {
        started = false;
        continue;
      }
      final point = Offset(xFor(i), yFor(value));
      if (!started) {
        path.moveTo(point.dx, point.dy);
        started = true;
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  void _paintTimeAxis(
    Canvas canvas, {
    required int visible,
    required double Function(int) xFor,
  }) {
    final g = geometry;
    final labels = compact ? const [0, 0.99] : const [0, 0.5, 0.99];
    final format = interval == '1D' || interval == '1W'
        ? DateFormat('dd MMM')
        : DateFormat('dd MMM HH:mm');
    var lastRight = double.negativeInfinity;
    for (final ratio in labels) {
      final offset = (ratio * (visible - 1)).round();
      final index = (start + offset).clamp(start, end - 1);
      final raw = AddisTime.fromUtc(candles[index].time);
      final text = format.format(raw);
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            color: _chartText,
            fontSize: 9,
            fontFamily: 'Carlito',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final anchor = ratio == 0
          ? g.plotLeft
          : ratio >= 0.99
          ? g.plotRight - painter.width
          : xFor(index) - painter.width / 2;
      final x = anchor.clamp(g.plotLeft, g.plotRight - painter.width);
      if (x < lastRight + 8) continue;
      lastRight = x + painter.width;
      painter.paint(canvas, Offset(x, g.height - g.bottomAxis + 3));
    }
  }

  void _paintCrosshair(
    Canvas canvas, {
    required double Function(int) xFor,
    required double Function(double) yFor,
    required double domainMax,
  }) {
    final index = selectedIndex;
    if (index == null || index < start || index >= end) return;
    final g = geometry;
    final candle = candles[index];
    final x = xFor(index);
    final y = yFor(candle.closeValue);
    final paint = Paint()
      ..color = Colors.white70
      ..strokeWidth = 1;
    _drawDashedLine(
      canvas,
      Offset(x, g.priceTop),
      Offset(x, g.priceBottom),
      paint,
      dash: 4,
      gap: 3,
    );
    _drawDashedLine(
      canvas,
      Offset(g.plotLeft, y),
      Offset(g.plotRight, y),
      paint,
      dash: 4,
      gap: 3,
    );
    canvas.drawCircle(
      Offset(x, y),
      3.5,
      Paint()..color = candle.isBullish ? _bullish : _bearish,
    );
    canvas.drawCircle(
      Offset(x, y),
      3.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final label = candle.close;
    final labelPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          fontFamily: 'Carlito',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(g.plotRight + 2, y - 8, 47, 16),
      const Radius.circular(3),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFF163A7A));
    labelPainter.paint(canvas, Offset(g.plotRight + 5, y - 6));
    // Keep the price axis max label out of the highlighted label's way.
    if (domainMax <= candle.closeValue) return;
  }

  @override
  bool shouldRepaint(covariant _CandlePainter oldDelegate) {
    return oldDelegate.candles != candles ||
        oldDelegate.start != start ||
        oldDelegate.end != end ||
        oldDelegate.compact != compact ||
        oldDelegate.interval != interval ||
        oldDelegate.averageBuyPrice != averageBuyPrice ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.geometry.width != geometry.width ||
        oldDelegate.geometry.height != geometry.height;
  }

  static List<double?> _movingAverage(List<double> values, int period) {
    final result = List<double?>.filled(values.length, null);
    var sum = 0.0;
    for (var i = 0; i < values.length; i++) {
      sum += values[i];
      if (i >= period) sum -= values[i - period];
      if (i >= period - 1) result[i] = sum / period;
    }
    return result;
  }

  static void _drawDashedLine(
    Canvas canvas,
    Offset from,
    Offset to,
    Paint paint, {
    double dash = 4,
    double gap = 3,
  }) {
    final total = (to - from).distance;
    if (total <= 0) return;
    final direction = (to - from) / total;
    var distance = 0.0;
    while (distance < total) {
      final end = math.min(distance + dash, total);
      canvas.drawLine(
        from + direction * distance,
        from + direction * end,
        paint,
      );
      distance += dash + gap;
    }
  }

  static void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required Color color,
    required double fontSize,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontFamily: 'Carlito',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }
}
