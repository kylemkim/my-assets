import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

/// 도넛 차트 라벨 표시 모드
enum DonutLabelMode {
  none,
  percentOnly,
  nameAndPercent,
}

/// 도넛 조각 데이터
///
/// - [value]는 “크기(가중치)”입니다. (예: 금액, 또는 이미 계산된 fraction)
/// - 기존 코드 호환을 위해 [fraction]도 지원합니다. (value == null이면 fraction 사용)
class DonutSlice {
  final String label;
  final Color color;
  final double value;

  const DonutSlice({
    required this.label,
    required this.color,
    double? value,
    double? fraction,
  }) : value = value ?? fraction ?? 0.0;
}

class DonutChart extends StatelessWidget {
  final List<DonutSlice> slices;

  /// 도넛 두께
  final double thickness;

  /// 조각 사이 간격(라디안). 0이면 간격 없음.
  final double segmentGapRadians;

  /// 조각 끝 모양
  final StrokeCap strokeCap;

  /// 도넛 내부 라벨 표시 모드
  final DonutLabelMode labelMode;

  /// 라벨을 도넛 안에 표시할 최소 비중(0~1)
  /// 예: 0.06 => 6% 이상만 도넛 내부에 라벨 표시
  final double labelMinFraction;

  /// 라벨 텍스트 스타일
  final TextStyle? labelStyle;

  /// 라벨 배경색(가독성용). null이면 배경 없음.
  final Color? labelBackground;

  /// 라벨 배경 패딩
  final EdgeInsets labelPadding;

  /// 라벨 배경 라운드
  final double labelRadius;

  const DonutChart({
    super.key,
    required this.slices,
    this.thickness = 22,
    this.segmentGapRadians = 0.03,
    this.strokeCap = StrokeCap.round,
    this.labelMode = DonutLabelMode.nameAndPercent,
    this.labelMinFraction = 0.06,
    this.labelStyle,
    this.labelBackground,
    this.labelPadding = const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    this.labelRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // SizedBox로 감싸면 maxHeight가 들어오고, 그렇지 않아도 maxWidth를 기준으로 안전하게 크기 결정
        final w = c.maxWidth.isFinite ? c.maxWidth : 220.0;
        final h = c.maxHeight.isFinite ? c.maxHeight : 220.0;
        final size = math.min(w, h);

        final effectiveLabelStyle = labelStyle ??
            Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ) ??
            const TextStyle(fontSize: 11, fontWeight: FontWeight.w700);

        // withOpacity 대신 withValues (최신 경고 회피)
        final bg = labelBackground ??
            Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.85,
                );

        return SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _DonutPainter(
              slices: slices,
              thickness: thickness,
              gap: segmentGapRadians,
              strokeCap: strokeCap,
              labelMode: labelMode,
              labelMinFraction: labelMinFraction,
              labelStyle: effectiveLabelStyle,
              labelBackground: bg,
              labelPadding: labelPadding,
              labelRadius: labelRadius,
            ),
          ),
        );
      },
    );
  }
}

class DonutLegend extends StatelessWidget {
  final List<DonutSlice> slices;
  final int maxItems;

  const DonutLegend({
    super.key,
    required this.slices,
    this.maxItems = 6,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = slices.where((s) => s.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = filtered.fold<double>(0.0, (sum, e) => sum + e.value);
    final show = filtered.take(maxItems).toList();

    return Column(
      children: show.map((s) {
        final fraction = total <= 0 ? 0.0 : (s.value / total);
        final pct = _formatPercent(fraction);
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: s.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                pct,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w700,
                    ),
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
  final double gap;
  final StrokeCap strokeCap;

  final DonutLabelMode labelMode;
  final double labelMinFraction;
  final TextStyle labelStyle;
  final Color labelBackground;
  final EdgeInsets labelPadding;
  final double labelRadius;

  _DonutPainter({
    required this.slices,
    required this.thickness,
    required this.gap,
    required this.strokeCap,
    required this.labelMode,
    required this.labelMinFraction,
    required this.labelStyle,
    required this.labelBackground,
    required this.labelPadding,
    required this.labelRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) / 2) - (thickness / 2);

    if (radius <= 0) return;

    final filtered = slices.where((s) => s.value > 0).toList();
    final total = filtered.fold<double>(0.0, (sum, e) => sum + e.value);
    if (total <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = strokeCap;

    double start = -math.pi / 2;

    for (final s in filtered) {
      final fraction = s.value / total;
      final fullSweep = (math.pi * 2) * fraction;

      // gap 적용 (너무 작은 조각은 gap을 줄여서 0이 되지 않도록)
      final localGap = math.min(gap, fullSweep * 0.35);
      final sweep = math.max(0.0, fullSweep - localGap);

      paint.color = s.color;
      canvas.drawArc(rect, start, sweep, false, paint);

      if (labelMode != DonutLabelMode.none &&
          fraction >= labelMinFraction &&
          sweep > 0.12) {
        _drawLabel(
          canvas: canvas,
          center: center,
          radius: radius,
          start: start,
          sweep: sweep,
          label: s.label,
          fraction: fraction,
        );
      }

      // 다음 세그먼트는 “gap 포함 전체 sweep”만큼 이동
      start += fullSweep;
    }
  }

  void _drawLabel({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double start,
    required double sweep,
    required String label,
    required double fraction,
  }) {
    final mid = start + (sweep / 2);

    // 라벨을 도넛 선의 중앙쯤(너무 바깥/안쪽 말고)에 배치
    final labelRadiusPos = radius - (thickness * 0.15);
    final pos = center + Offset(math.cos(mid) * labelRadiusPos, math.sin(mid) * labelRadiusPos);

    String text;
    if (labelMode == DonutLabelMode.percentOnly) {
      text = _formatPercent(fraction);
    } else if (labelMode == DonutLabelMode.nameAndPercent) {
      text = '$label\n${_formatPercent(fraction)}';
    } else {
      text = '';
    }

    if (text.isEmpty) return;

    final tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: thickness * 3.2);

    final bgRect = Rect.fromCenter(
      center: pos,
      width: tp.width + labelPadding.horizontal,
      height: tp.height + labelPadding.vertical,
    );
    final rrect = RRect.fromRectAndRadius(bgRect, Radius.circular(labelRadius));

    final bgPaint = Paint()..color = labelBackground;
    canvas.drawRRect(rrect, bgPaint);

    tp.paint(
      canvas,
      Offset(
        bgRect.left + (bgRect.width - tp.width) / 2,
        bgRect.top + (bgRect.height - tp.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.thickness != thickness ||
        oldDelegate.gap != gap ||
        oldDelegate.strokeCap != strokeCap ||
        oldDelegate.labelMode != labelMode ||
        oldDelegate.labelMinFraction != labelMinFraction ||
        oldDelegate.labelStyle != labelStyle ||
        oldDelegate.labelBackground != labelBackground ||
        oldDelegate.labelPadding != labelPadding ||
        oldDelegate.labelRadius != labelRadius;
  }
}

String _formatPercent(double fraction) {
  final pct = fraction * 100;
  if (pct > 0 && pct < 0.1) return '<0.1%';
  return '${pct.toStringAsFixed(1)}%';
}
