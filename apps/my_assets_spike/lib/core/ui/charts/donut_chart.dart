import 'dart:math' as math;

import 'package:flutter/material.dart';

@immutable
class DonutSlice {
  final String label;
  final Color color;

  /// 내부 계산용 weight 값.
  /// - asset_list_page에서 fraction(0~1)을 넣어도 되고
  /// - value(JPY 환산 금액)를 넣어도 됨
  final double? _value;
  final double? _fraction;

  const DonutSlice({
    required this.label,
    required this.color,
    double? value,
    double? fraction,
  })  : _value = value,
        _fraction = fraction;

  double get value => _value ?? _fraction ?? 0.0;
}

@immutable
class DonutLegendItem {
  final String label;
  final Color color;

  /// 표시에 쓰는 값(예: JPY 금액, 또는 퍼센트 계산용 weight)
  /// num으로 받아도 내부에서 double로 안전 변환
  final num value;

  /// 오른쪽 끝 표시(예: "151,000 JPY")
  final String? trailing;

  /// optional: fraction(0~1) 직접 주면 퍼센트 계산에 사용
  final double? fraction;

  const DonutLegendItem({
    required this.label,
    required this.color,
    required this.value,
    this.trailing,
    this.fraction,
  });
}

class DonutChart extends StatelessWidget {
  final List<DonutSlice> slices;

  /// 링 두께
  final double thickness;

  /// 슬라이스 간격(라디안)
  final double gapRadians;

  /// 배경 트랙 색
  final Color? trackColor;

  /// 가운데 텍스트(옵션)
  final Widget? center;

  /// 도넛 내부 라벨 표시 여부
  final bool showInsideLabels;

  /// 내부 라벨을 표시할 최소 비중 (예: 0.08 = 8% 이상만 표시)
  final double insideLabelMinFraction;

  /// 내부 라벨 글자 스타일
  final TextStyle? insideLabelTextStyle;

  const DonutChart({
    super.key,
    required this.slices,
    this.thickness = 40.0,
    this.gapRadians = 0.018,
    this.trackColor,
    this.center,
    this.showInsideLabels = true,
    this.insideLabelMinFraction = 0.01, // 1% 이상만 도넛 내부에 텍스트
    this.insideLabelTextStyle,
  });

  @override
  Widget build(BuildContext context) {
    // 0개면 그냥 트랙만 그리되, 중앙은 보여줌
    final theme = Theme.of(context);
    final resolvedTrack =
        trackColor ?? theme.colorScheme.surfaceContainerHighest;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Column/ListView/Stack 어디에 넣어도 안전하게 사이즈 확보
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 220.0;
        final maxH =
            constraints.maxHeight.isFinite ? constraints.maxHeight : 220.0;
        final diameter = math.max(1.0, math.min(maxW, maxH));

        return SizedBox(
          width: diameter,
          height: diameter,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(diameter),
                painter: _DonutPainter(
                  slices: slices,
                  thickness: thickness,
                  gapRadians: gapRadians,
                  trackColor: resolvedTrack,
                  showInsideLabels: showInsideLabels,
                  insideLabelMinFraction: insideLabelMinFraction,
                  textStyle: insideLabelTextStyle ??
                      theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ) ??
                      const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (center != null) center!,
            ],
          ),
        );
      },
    );
  }
}

class DonutLegend extends StatelessWidget {
  final List<DonutLegendItem> items;

  /// 퍼센트 표시: 0.0% 대신 <0.1%
  final bool showTinyAsLessThanPointOne;

  const DonutLegend({
    super.key,
    required this.items,
    this.showTinyAsLessThanPointOne = true,
  });

  @override
  Widget build(BuildContext context) {
    final double total = items.fold<double>(
      0.0,
      (acc, i) => acc + i.value.toDouble(),
    );

    return Column(
      children: items.map((i) {
        final double fraction = i.fraction ??
            (total <= 0.0 ? 0.0 : (i.value.toDouble() / total));
        final pct = _formatPercent(
          fraction,
          showTinyAsLessThanPointOne: showTinyAsLessThanPointOne,
        );

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: i.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  i.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                pct,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final double thickness;
  final double gapRadians;
  final Color trackColor;

  final bool showInsideLabels;
  final double insideLabelMinFraction;
  final TextStyle textStyle;

  _DonutPainter({
    required this.slices,
    required this.thickness,
    required this.gapRadians,
    required this.trackColor,
    required this.showInsideLabels,
    required this.insideLabelMinFraction,
    required this.textStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.max(1.0, (math.min(size.width, size.height) / 2) - 2);
    final ringRadius = math.max(1.0, radius - thickness / 2);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..color = trackColor;

    // 트랙(전체 원)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringRadius),
      -math.pi / 2,
      math.pi * 2,
      false,
      trackPaint,
    );

    final positive = slices.where((s) => s.value > 0).toList();
    if (positive.isEmpty) return;

    final total = positive.fold<double>(0.0, (sum, s) => sum + s.value);
    if (total <= 0.0) return;

    double start = -math.pi / 2;

    for (final slice in positive) {
      final fraction = slice.value / total;
      final sweep = math.max(0.0, (math.pi * 2 * fraction) - gapRadians);
      if (sweep <= 0.0) {
        start += (math.pi * 2 * fraction);
        continue;
      }

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round
        ..color = slice.color;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        start,
        sweep,
        false,
        paint,
      );

      // 내부 라벨(라벨 + 퍼센트) - 너무 작은 조각은 생략
      if (showInsideLabels && fraction >= insideLabelMinFraction) {
        _drawInsideLabel(
          canvas: canvas,
          center: center,
          ringRadius: ringRadius,
          slice: slice,
          startAngle: start,
          sweep: sweep,
          fraction: fraction,
        );
      }

      start += (math.pi * 2 * fraction);
    }
  }

  void _drawInsideLabel({
    required Canvas canvas,
    required Offset center,
    required double ringRadius,
    required DonutSlice slice,
    required double startAngle,
    required double sweep,
    required double fraction,
  }) {
    // 텍스트는 조각 중앙 각도에 배치
    final mid = startAngle + sweep / 2;
    final labelRadius = ringRadius; // 링 중앙
    final pos = center +
        Offset(
          math.cos(mid) * labelRadius,
          math.sin(mid) * labelRadius,
        );

    final pct = _formatPercent(
      fraction,
      showTinyAsLessThanPointOne: true,
    );

    // 2줄: 라벨 / 퍼센트
    final textSpan = TextSpan(
      style: textStyle.copyWith(
        color: Colors.black.withValues(alpha: 0.78),
      ),
      text: '${slice.label}\n$pct',
    );

    final tp = TextPainter(
      text: textSpan,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: thickness * 2.8);

    // 배경(가독성)
    final pad = 6.0;
    final rect = Rect.fromCenter(
      center: pos,
      width: tp.width + pad * 2,
      height: tp.height + pad * 2,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.80);

    canvas.drawRRect(rrect, bgPaint);
    tp.paint(canvas, Offset(rect.left + pad, rect.top + pad));
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.thickness != thickness ||
        oldDelegate.gapRadians != gapRadians ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.showInsideLabels != showInsideLabels ||
        oldDelegate.insideLabelMinFraction != insideLabelMinFraction ||
        oldDelegate.textStyle != textStyle;
  }
}

String _formatPercent(
  double fraction, {
  required bool showTinyAsLessThanPointOne,
}) {
  final pct = fraction * 100.0;
  if (showTinyAsLessThanPointOne && pct > 0 && pct < 0.1) return '<0.1%';
  return '${pct.toStringAsFixed(1)}%';
}
