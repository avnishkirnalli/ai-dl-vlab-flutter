import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'sim_kit.dart';

double _safeFinite(double v, [double fallback = 0.0]) =>
    v.isFinite ? v : fallback;

/// Visual theme preset for [SimKit] plotters.
class SimPlotStyle {
  final Color background;
  final Color border;
  final Color grid;
  final Color axis;
  final Color text;
  final Color mutedText;
  final Color primary;
  final Color secondary;
  final Color accent;

  const SimPlotStyle({
    required this.background,
    required this.border,
    required this.grid,
    required this.axis,
    required this.text,
    required this.mutedText,
    required this.primary,
    required this.secondary,
    required this.accent,
  });

  const SimPlotStyle.light()
      : background = Colors.white,
        border = AppColors.line,
        grid = const Color(0xFFF0EAE2),
        axis = const Color(0xFFC7BFB6),
        text = AppColors.ink,
        mutedText = AppColors.muted,
        primary = AppColors.maroon,
        secondary = const Color(0xFF1A73E8),
        accent = AppColors.gold;

  const SimPlotStyle.dark()
      : background = AppColors.simBg,
        border = const Color(0xFF283252),
        grid = AppColors.simGrid,
        axis = const Color(0xFF5D6B94),
        text = Colors.white,
        mutedText = const Color(0xFFA9B4D4),
        primary = const Color(0xFFFF5D73),
        secondary = const Color(0xFF3DD6D0),
        accent = const Color(0xFFFFC145);
}

/// Maps between continuous mathematical `(x, y)` coordinates and canvas pixels
/// with safe non-zero span guards and adaptive tick helpers.
class PlotViewport {
  final Size size;
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final EdgeInsets padding;
  final Rect plotRect;

  factory PlotViewport(
    Size size, {
    required double xMin,
    required double xMax,
    required double yMin,
    required double yMax,
    EdgeInsets padding = const EdgeInsets.fromLTRB(46, 16, 16, 30),
  }) {
    final w = _safeFinite(size.width, 100.0).clamp(1.0, 100000.0).toDouble();
    final h = _safeFinite(size.height, 100.0).clamp(1.0, 100000.0).toDouble();

    var safeXMin = _safeFinite(xMin, 0.0);
    var safeXMax = _safeFinite(xMax, 1.0);
    if (safeXMax <= safeXMin) {
      safeXMax = safeXMin + 1e-6;
    }

    var safeYMin = _safeFinite(yMin, 0.0);
    var safeYMax = _safeFinite(yMax, 1.0);
    if (safeYMax <= safeYMin) {
      safeYMax = safeYMin + 1e-6;
    }

    final left = padding.left.clamp(0.0, math.max(0.0, w - 8.0)).toDouble();
    final right = padding.right.clamp(0.0, math.max(0.0, w - left - 4.0)).toDouble();
    final top = padding.top.clamp(0.0, math.max(0.0, h - 8.0)).toDouble();
    final bottom = padding.bottom.clamp(0.0, math.max(0.0, h - top - 4.0)).toDouble();

    final rect = Rect.fromLTRB(
      left,
      top,
      math.max(left + 1.0, w - right),
      math.max(top + 1.0, h - bottom),
    );

    return PlotViewport._(
      size: Size(w, h),
      xMin: safeXMin,
      xMax: safeXMax,
      yMin: safeYMin,
      yMax: safeYMax,
      padding: EdgeInsets.fromLTRB(left, top, right, bottom),
      plotRect: rect,
    );
  }

  const PlotViewport._({
    required this.size,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.padding,
    required this.plotRect,
  });

  double get xSpan => xMax - xMin;
  double get ySpan => yMax - yMin;

  double sx(double x) {
    final safeX = _safeFinite(x, xMin);
    return plotRect.left + ((safeX - xMin) / xSpan) * plotRect.width;
  }

  double sy(double y) {
    final safeY = _safeFinite(y, yMin);
    return plotRect.bottom - ((safeY - yMin) / ySpan) * plotRect.height;
  }

  Offset toPx(double x, double y) => Offset(sx(x), sy(y));

  Offset toData(Offset px) {
    final dx = _safeFinite(px.dx, plotRect.left);
    final dy = _safeFinite(px.dy, plotRect.bottom);
    final x = xMin + ((dx - plotRect.left) / plotRect.width) * xSpan;
    final y = yMin + ((plotRect.bottom - dy) / plotRect.height) * ySpan;
    return Offset(x, y);
  }

  static double _niceNum(double range, {required bool round}) {
    if (!range.isFinite || range <= 0) return 1.0;
    final exp = (math.log(range) / math.ln10).floor();
    final f = range / math.pow(10.0, exp);
    double nf;
    if (round) {
      if (f < 1.5) {
        nf = 1.0;
      } else if (f < 3.0) {
        nf = 2.0;
      } else if (f < 7.0) {
        nf = 5.0;
      } else {
        nf = 10.0;
      }
    } else {
      if (f <= 1.0) {
        nf = 1.0;
      } else if (f <= 2.0) {
        nf = 2.0;
      } else if (f <= 5.0) {
        nf = 5.0;
      } else {
        nf = 10.0;
      }
    }
    return nf * math.pow(10.0, exp);
  }

  static List<double> niceTicks(
    double min,
    double max, {
    int targetCount = 5,
  }) {
    if (!min.isFinite || !max.isFinite) return const [0.0];
    if (max < min) {
      final tmp = min;
      min = max;
      max = tmp;
    }
    final span = max - min;
    if (span.abs() < 1e-12) return [min == 0 ? 0.0 : min];
    final count = math.max(2, targetCount);
    final range = _niceNum(span, round: false);
    final step = _niceNum(range / (count - 1), round: true);
    if (step <= 0 || !step.isFinite) return [min, max];

    final start = (min / step).ceil() * step;
    final ticks = <double>[];
    final eps = step * 1e-6;
    for (var i = 0; i < 64; i++) {
      final v = start + i * step;
      if (v > max + eps) break;
      if (v >= min - eps) {
        ticks.add(v.abs() < step * 1e-9 ? 0.0 : v);
      }
    }
    if (ticks.isEmpty) {
      return [min, max];
    }
    return ticks;
  }

  static String formatTick(double v, {int? decimals}) {
    if (!v.isFinite) return '0';
    if (v.abs() < 1e-12) return '0';
    if (decimals != null) {
      final s = v.toStringAsFixed(decimals);
      return s == '-0' || s == '-0.0' ? '0' : s;
    }
    final abs = v.abs();
    if (abs >= 1e4 || (abs > 0 && abs < 1e-3)) {
      final exp = (math.log(abs) / math.ln10).floor();
      final mant = v / math.pow(10.0, exp);
      final mantStr = (mant - mant.roundToDouble()).abs() < 1e-6
          ? mant.round().toString()
          : mant.toStringAsFixed(1);
      return '${mantStr}e$exp';
    }
    if ((v - v.roundToDouble()).abs() < 1e-6) {
      return v.round().toString();
    }
    final prec = abs >= 100
        ? 1
        : abs >= 1
            ? 2
            : 3;
    var s = v.toStringAsFixed(prec);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s == '-0' ? '0' : s;
  }
}

void paintAxesAndGrid(
  Canvas canvas,
  PlotViewport vp,
  SimPlotStyle style, {
  List<double>? xTicks,
  List<double>? yTicks,
  String? xLabel,
  String? yLabel,
  bool drawZeroAxes = true,
  String Function(double)? xTickFormat,
  String Function(double)? yTickFormat,
}) {
  final rect = vp.plotRect;
  final resolvedXTicks = xTicks ??
      PlotViewport.niceTicks(
        vp.xMin,
        vp.xMax,
        targetCount: math.max(3, (rect.width / 56).floor()),
      );
  final resolvedYTicks = yTicks ??
      PlotViewport.niceTicks(
        vp.yMin,
        vp.yMax,
        targetCount: math.max(3, (rect.height / 36).floor()),
      );

  final gridPaint = Paint()
    ..color = style.grid
    ..strokeWidth = 1.0;

  for (final x in resolvedXTicks) {
    final px = vp.sx(x);
    if (px >= rect.left - 0.5 && px <= rect.right + 0.5) {
      canvas.drawLine(Offset(px, rect.top), Offset(px, rect.bottom), gridPaint);
    }
  }
  for (final y in resolvedYTicks) {
    final py = vp.sy(y);
    if (py >= rect.top - 0.5 && py <= rect.bottom + 0.5) {
      canvas.drawLine(Offset(rect.left, py), Offset(rect.right, py), gridPaint);
    }
  }

  if (drawZeroAxes) {
    final zeroPaint = Paint()
      ..color = style.axis
      ..strokeWidth = 1.3;
    if (vp.xMin <= 0 && vp.xMax >= 0) {
      final zx = vp.sx(0);
      canvas.drawLine(Offset(zx, rect.top), Offset(zx, rect.bottom), zeroPaint);
    }
    if (vp.yMin <= 0 && vp.yMax >= 0) {
      final zy = vp.sy(0);
      canvas.drawLine(Offset(rect.left, zy), Offset(rect.right, zy), zeroPaint);
    }
  }

  canvas.drawRect(
    rect,
    Paint()
      ..color = style.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1,
  );

  // X tick labels
  double lastRight = -1e9;
  for (final x in resolvedXTicks) {
    final px = vp.sx(x);
    if (px < rect.left - 1 || px > rect.right + 1) continue;
    final text = xTickFormat?.call(x) ?? PlotViewport.formatTick(x);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: style.mutedText, fontSize: 10, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = (px - tp.width / 2).clamp(0.0, math.max(0.0, vp.size.width - tp.width)).toDouble();
    if (dx < lastRight + 4) continue;
    lastRight = dx + tp.width;
    final dy = (rect.bottom + 4).clamp(0.0, math.max(0.0, vp.size.height - tp.height)).toDouble();
    tp.paint(canvas, Offset(dx, dy));
  }

  // Y tick labels
  double lastTop = 1e9;
  for (final y in resolvedYTicks) {
    final py = vp.sy(y);
    if (py < rect.top - 1 || py > rect.bottom + 1) continue;
    final text = yTickFormat?.call(y) ?? PlotViewport.formatTick(y);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: style.mutedText, fontSize: 10, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dy = (py - tp.height / 2).clamp(0.0, math.max(0.0, vp.size.height - tp.height)).toDouble();
    if (dy + tp.height > lastTop - 2) continue;
    lastTop = dy;
    final dx = math.max(2.0, rect.left - tp.width - 5);
    tp.paint(canvas, Offset(dx, dy));
  }

  if (xLabel != null && xLabel.isNotEmpty) {
    final tp = TextPainter(
      text: TextSpan(
        text: xLabel,
        style: TextStyle(color: style.mutedText, fontSize: 10.5, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = (rect.center.dx - tp.width / 2).clamp(0.0, math.max(0.0, vp.size.width - tp.width)).toDouble();
    final dy = math.max(0.0, vp.size.height - tp.height - 1);
    tp.paint(canvas, Offset(dx, dy));
  }

  if (yLabel != null && yLabel.isNotEmpty) {
    final tp = TextPainter(
      text: TextSpan(
        text: yLabel,
        style: TextStyle(color: style.mutedText, fontSize: 10.5, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(math.max(4.0, rect.left), math.max(1.0, rect.top - tp.height - 2)));
  }
}

void paintDashedLine(
  Canvas canvas,
  Offset p1,
  Offset p2,
  Paint paint, {
  double dash = 5,
  double gap = 4,
}) {
  if (!p1.dx.isFinite || !p1.dy.isFinite || !p2.dx.isFinite || !p2.dy.isFinite) {
    return;
  }
  final delta = p2 - p1;
  final dist = delta.distance;
  if (!dist.isFinite || dist < 1e-3) return;
  final dir = delta / dist;
  var pos = 0.0;
  final step = math.max(1.0, dash + gap);
  while (pos < dist) {
    final end = math.min(pos + dash, dist);
    canvas.drawLine(p1 + dir * pos, p1 + dir * end, paint);
    pos += step;
  }
}

void paintArrow(
  Canvas canvas,
  Offset from,
  Offset to,
  Color color, {
  double strokeWidth = 2.5,
  double headLength = 10,
  bool dashed = false,
  bool glow = false,
}) {
  if (!from.dx.isFinite ||
      !from.dy.isFinite ||
      !to.dx.isFinite ||
      !to.dy.isFinite) {
    return;
  }
  final delta = to - from;
  final dist = delta.distance;
  if (!dist.isFinite || dist < 1e-3) return;

  final angle = math.atan2(delta.dy, delta.dx);
  final effectiveHead = math.min(headLength, dist * 0.45);
  final lineEnd = Offset(
    to.dx - math.cos(angle) * effectiveHead * 0.65,
    to.dy - math.sin(angle) * effectiveHead * 0.65,
  );

  if (glow) {
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.28)
      ..strokeWidth = strokeWidth + 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, lineEnd, glowPaint);
  }

  final shaftPaint = Paint()
    ..color = color
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round;

  if (dashed) {
    paintDashedLine(canvas, from, lineEnd, shaftPaint);
  } else {
    canvas.drawLine(from, lineEnd, shaftPaint);
  }

  const spread = 0.44;
  final pLeft = Offset(
    to.dx - effectiveHead * math.cos(angle - spread),
    to.dy - effectiveHead * math.sin(angle - spread),
  );
  final pRight = Offset(
    to.dx - effectiveHead * math.cos(angle + spread),
    to.dy - effectiveHead * math.sin(angle + spread),
  );
  final headPath = Path()
    ..moveTo(to.dx, to.dy)
    ..lineTo(pLeft.dx, pLeft.dy)
    ..lineTo(pRight.dx, pRight.dy)
    ..close();
  canvas.drawPath(headPath, Paint()..color = color);
}

/// Extracts marching-squares contour line segments at [level] over a
/// `(ny + 1) x (nx + 1)` grid of scalar values.
List<(Offset, Offset)> extractContourSegments(
  List<List<double>> gridValues,
  double xMin,
  double xMax,
  double yMin,
  double yMax,
  double level,
) {
  if (gridValues.length < 2 || gridValues[0].length < 2 || !level.isFinite) {
    return const [];
  }
  final ny = gridValues.length - 1;
  final nx = gridValues[0].length - 1;
  if (nx <= 0 || ny <= 0 || xMax <= xMin || yMax <= yMin) return const [];

  final dx = (xMax - xMin) / nx;
  final dy = (yMax - yMin) / ny;
  final segments = <(Offset, Offset)>[];

  Offset interp(double x1, double y1, double v1, double x2, double y2, double v2) {
    final denom = v2 - v1;
    final t = denom.abs() < 1e-12 ? 0.5 : ((level - v1) / denom).clamp(0.0, 1.0);
    return Offset(x1 + t * (x2 - x1), y1 + t * (y2 - y1));
  }

  for (var j = 0; j < ny; j++) {
    final row0 = gridValues[j];
    final row1 = gridValues[j + 1];
    if (row0.length <= nx || row1.length <= nx) continue;
    final y0 = yMin + j * dy;
    final y1 = yMin + (j + 1) * dy;

    for (var i = 0; i < nx; i++) {
      final x0 = xMin + i * dx;
      final x1 = xMin + (i + 1) * dx;
      final v0 = row0[i]; // bottom-left (x0, y0)
      final v1 = row0[i + 1]; // bottom-right (x1, y0)
      final v2 = row1[i + 1]; // top-right (x1, y1)
      final v3 = row1[i]; // top-left (x0, y1)
      if (!v0.isFinite || !v1.isFinite || !v2.isFinite || !v3.isFinite) {
        continue;
      }

      var mask = 0;
      if (v0 >= level) mask |= 1;
      if (v1 >= level) mask |= 2;
      if (v2 >= level) mask |= 4;
      if (v3 >= level) mask |= 8;
      if (mask == 0 || mask == 15) continue;

      Offset bottom() => interp(x0, y0, v0, x1, y0, v1);
      Offset right() => interp(x1, y0, v1, x1, y1, v2);
      Offset top() => interp(x0, y1, v3, x1, y1, v2);
      Offset left() => interp(x0, y0, v0, x0, y1, v3);

      switch (mask) {
        case 1:
        case 14:
          segments.add((left(), bottom()));
        case 2:
        case 13:
          segments.add((bottom(), right()));
        case 3:
        case 12:
          segments.add((left(), right()));
        case 4:
        case 11:
          segments.add((right(), top()));
        case 5:
          final center = 0.25 * (v0 + v1 + v2 + v3);
          if (center >= level) {
            segments.add((left(), top()));
            segments.add((bottom(), right()));
          } else {
            segments.add((left(), bottom()));
            segments.add((right(), top()));
          }
        case 6:
        case 9:
          segments.add((bottom(), top()));
        case 7:
        case 8:
          segments.add((left(), top()));
        case 10:
          final center = 0.25 * (v0 + v1 + v2 + v3);
          if (center >= level) {
            segments.add((left(), bottom()));
            segments.add((right(), top()));
          } else {
            segments.add((left(), top()));
            segments.add((bottom(), right()));
          }
      }
    }
  }
  return segments;
}

void paintContourLines(
  Canvas canvas,
  PlotViewport vp,
  List<List<double>> gridValues,
  List<double> levels, {
  Color color = const Color(0x88FFFFFF),
  double strokeWidth = 1.1,
}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round;

  canvas.save();
  canvas.clipRect(vp.plotRect);
  for (final level in levels) {
    final segs = extractContourSegments(
      gridValues,
      vp.xMin,
      vp.xMax,
      vp.yMin,
      vp.yMax,
      level,
    );
    for (final (a, b) in segs) {
      canvas.drawLine(vp.toPx(a.dx, a.dy), vp.toPx(b.dx, b.dy), paint);
    }
  }
  canvas.restore();
}

// ── Plotter Specifications ─────────────────────────────────────────────────

class SimVectorSpec {
  final Offset from;
  final Offset to;
  final Color color;
  final String? label;
  final double strokeWidth;
  final bool dashed;
  final bool glow;

  const SimVectorSpec({
    this.from = Offset.zero,
    required this.to,
    required this.color,
    this.label,
    this.strokeWidth = 2.5,
    this.dashed = false,
    this.glow = false,
  });
}

class SimLineGuideSpec {
  final Offset p1;
  final Offset p2;
  final Color color;
  final String? label;
  final double strokeWidth;
  final bool dashed;

  const SimLineGuideSpec({
    required this.p1,
    required this.p2,
    required this.color,
    this.label,
    this.strokeWidth = 1.5,
    this.dashed = true,
  });
}

class SimTrajectorySpec {
  final List<Offset> points;
  final Color color;
  final String? label;
  final double strokeWidth;
  final bool dashed;
  final bool showMarkers;

  const SimTrajectorySpec({
    required this.points,
    required this.color,
    this.label,
    this.strokeWidth = 2.2,
    this.dashed = false,
    this.showMarkers = false,
  });
}

class SimPointMarker {
  final Offset point;
  final Color color;
  final double radius;
  final String? label;
  final bool ring;
  final bool glow;

  const SimPointMarker({
    required this.point,
    required this.color,
    this.radius = 5.5,
    this.label,
    this.ring = false,
    this.glow = false,
  });
}

class SimSeriesSpec {
  final List<Offset?> points;
  final double Function(double x)? fn;
  final Color color;
  final String? label;
  final double strokeWidth;
  final bool dashed;
  final double fillOpacity;
  final bool showPoints;
  final double pointRadius;

  const SimSeriesSpec({
    this.points = const [],
    this.fn,
    required this.color,
    this.label,
    this.strokeWidth = 2.2,
    this.dashed = false,
    this.fillOpacity = 0.0,
    this.showPoints = false,
    this.pointRadius = 3.0,
  });
}

enum SimShadedBandKind { xRange, yRange, envelope }

class SimShadedBandSpec {
  final SimShadedBandKind kind;
  final double from;
  final double to;
  final Color color;
  final Color? borderColor;
  final int? fillUnderSeriesIndex;
  final List<(double x, double lower, double upper)> envelopePoints;

  const SimShadedBandSpec.xRange({
    required this.from,
    required this.to,
    required this.color,
    this.fillUnderSeriesIndex,
    this.borderColor,
  })  : kind = SimShadedBandKind.xRange,
        envelopePoints = const [];

  const SimShadedBandSpec.yRange({
    required this.from,
    required this.to,
    required this.color,
    this.borderColor,
  })  : kind = SimShadedBandKind.yRange,
        fillUnderSeriesIndex = null,
        envelopePoints = const [];

  const SimShadedBandSpec.envelope({
    required List<(double x, double lower, double upper)> points,
    required this.color,
    this.borderColor,
  })  : kind = SimShadedBandKind.envelope,
        from = 0,
        to = 0,
        fillUnderSeriesIndex = null,
        envelopePoints = points;
}

enum SimReferenceAxis { vertical, horizontal }

class SimReferenceLineSpec {
  final SimReferenceAxis axis;
  final double value;
  final Color color;
  final String? label;
  final bool dashed;
  final double strokeWidth;

  const SimReferenceLineSpec.vertical({
    required this.value,
    required this.color,
    this.label,
    this.dashed = true,
    this.strokeWidth = 1.4,
  }) : axis = SimReferenceAxis.vertical;

  const SimReferenceLineSpec.horizontal({
    required this.value,
    required this.color,
    this.label,
    this.dashed = true,
    this.strokeWidth = 1.4,
  }) : axis = SimReferenceAxis.horizontal;
}

class SimScatterSpec {
  final List<Offset> points;
  final Color color;
  final double radius;
  final Color? ringColor;
  final double ringWidth;
  final bool hollow;
  final bool square;
  final String? label;

  const SimScatterSpec({
    required this.points,
    required this.color,
    this.radius = 4.0,
    this.ringColor,
    this.ringWidth = 1.8,
    this.hollow = false,
    this.square = false,
    this.label,
  });
}

class SimSegmentSpec {
  final Offset p1;
  final Offset p2;
  final Color color;
  final double strokeWidth;
  final bool dashed;

  const SimSegmentSpec({
    required this.p1,
    required this.p2,
    required this.color,
    this.strokeWidth = 1.8,
    this.dashed = false,
  });
}

class SimBarItem {
  final double xStart;
  final double xEnd;
  final double y;
  final Color color;
  final bool highlighted;
  final Color? highlightColor;
  final String? label;

  const SimBarItem({
    required this.xStart,
    required this.xEnd,
    required this.y,
    required this.color,
    this.highlighted = false,
    this.highlightColor,
    this.label,
  });
}

enum SimBarStyle { bars, histogram, stems }

class SimRankedBarItem {
  final String label;
  final String valueText;
  final double fraction;
  final Color color;
  final int? rank;
  final bool selected;

  const SimRankedBarItem({
    required this.label,
    required this.valueText,
    required this.fraction,
    required this.color,
    this.rank,
    this.selected = false,
  });
}

enum SimColorRamp { grayscale, maroonHeat, magma, burgundyAlpha }

class SimDotCell {
  final Color color;
  final Color? ringColor;
  final String? label;

  const SimDotCell({
    required this.color,
    this.ringColor,
    this.label,
  });
}

class SimNetworkNode {
  final String label;
  final String? valueText;
  final Color? color;
  final bool selected;

  const SimNetworkNode({
    required this.label,
    this.valueText,
    this.color,
    this.selected = false,
  });
}

class SimNetworkLayer {
  final String title;
  final List<SimNetworkNode> nodes;

  const SimNetworkLayer({
    required this.title,
    required this.nodes,
  });
}

class SimNetworkEdge {
  final int fromLayer;
  final int fromIndex;
  final int toLayer;
  final int toIndex;
  final double weight;

  const SimNetworkEdge({
    required this.fromLayer,
    required this.fromIndex,
    required this.toLayer,
    required this.toIndex,
    required this.weight,
  });
}

// ── 1. SimCoordinatePlane ──────────────────────────────────────────────────

class SimCoordinatePlane extends StatefulWidget {
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final double aspectRatio;
  final SimPlotStyle style;
  final bool showGrid;
  final bool interactivePanZoom;
  final List<Offset> Function(Offset p)? gridTransform;
  final List<Offset>? parallelogram;
  final Color? parallelogramColor;
  final List<SimLineGuideSpec> guideLines;
  final List<SimVectorSpec> vectors;
  final List<SimTrajectorySpec> trajectories;
  final List<SimPointMarker> markers;
  final ValueChanged<Offset>? onTapData;
  final int? Function(Offset dataPos)? hitTestVectorTip;
  final void Function(int index, Offset dataPos)? onDragVectorTip;

  const SimCoordinatePlane({
    super.key,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    this.aspectRatio = 1.15,
    this.style = const SimPlotStyle.dark(),
    this.showGrid = true,
    this.interactivePanZoom = false,
    this.gridTransform,
    this.parallelogram,
    this.parallelogramColor,
    this.guideLines = const [],
    this.vectors = const [],
    this.trajectories = const [],
    this.markers = const [],
    this.onTapData,
    this.hitTestVectorTip,
    this.onDragVectorTip,
  });

  @override
  State<SimCoordinatePlane> createState() => _SimCoordinatePlaneState();
}

class _SimCoordinatePlaneState extends State<SimCoordinatePlane> {
  double _zoom = 1.0;
  Offset _panOffset = Offset.zero;
  int? _draggingVectorIdx;
  Offset? _downLocal;
  Offset? _lastLocal;
  bool _movedBeyondTap = false;

  (double, double, double, double) _effectiveBounds() {
    final sx0 = _safeFinite(widget.xMin, -5.0);
    final sx1 = _safeFinite(widget.xMax, 5.0);
    final sy0 = _safeFinite(widget.yMin, -5.0);
    final sy1 = _safeFinite(widget.yMax, 5.0);
    final cx = 0.5 * (sx0 + sx1) + _safeFinite(_panOffset.dx, 0.0);
    final cy = 0.5 * (sy0 + sy1) + _safeFinite(_panOffset.dy, 0.0);
    final halfW = 0.5 * (sx1 - sx0).abs().clamp(1e-6, 1e6) / _zoom;
    final halfH = 0.5 * (sy1 - sy0).abs().clamp(1e-6, 1e6) / _zoom;
    return (cx - halfW, cx + halfW, cy - halfH, cy + halfH);
  }

  PlotViewport _viewportFor(Size size) {
    final (x0, x1, y0, y1) = _effectiveBounds();
    return PlotViewport(
      size,
      xMin: x0,
      xMax: x1,
      yMin: y0,
      yMax: y1,
      padding: const EdgeInsets.fromLTRB(36, 12, 12, 24),
    );
  }

  void _zoomBy(double factor) {
    setState(() {
      _zoom = (_zoom * factor).clamp(0.25, 8.0);
    });
  }

  void _resetView() {
    setState(() {
      _zoom = 1.0;
      _panOffset = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return Container(
            decoration: BoxDecoration(
              color: widget.style.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: widget.style.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SimTouch(
                    onDown: (local) {
                      final vp = _viewportFor(size);
                      final dataPos = vp.toData(local);
                      _downLocal = local;
                      _lastLocal = local;
                      _movedBeyondTap = false;
                      _draggingVectorIdx = widget.hitTestVectorTip?.call(dataPos);
                    },
                    onMove: (local) {
                      final vp = _viewportFor(size);
                      if (_downLocal != null &&
                          (local - _downLocal!).distance > 6.0) {
                        _movedBeyondTap = true;
                      }
                      if (_draggingVectorIdx != null &&
                          widget.onDragVectorTip != null) {
                        widget.onDragVectorTip!(
                          _draggingVectorIdx!,
                          vp.toData(local),
                        );
                      } else if (widget.interactivePanZoom &&
                          _lastLocal != null) {
                        final prevData = vp.toData(_lastLocal!);
                        final curData = vp.toData(local);
                        setState(() {
                          _panOffset -= (curData - prevData);
                        });
                      }
                      _lastLocal = local;
                    },
                    onUp: () {
                      if (!_movedBeyondTap &&
                          _draggingVectorIdx == null &&
                          _downLocal != null &&
                          widget.onTapData != null) {
                        final vp = _viewportFor(size);
                        widget.onTapData!(vp.toData(_downLocal!));
                      }
                      _draggingVectorIdx = null;
                      _downLocal = null;
                      _lastLocal = null;
                    },
                    child: CustomPaint(
                      size: size,
                      painter: _CoordinatePlanePainter(
                        viewport: _viewportFor(size),
                        style: widget.style,
                        showGrid: widget.showGrid,
                        gridTransform: widget.gridTransform,
                        parallelogram: widget.parallelogram,
                        parallelogramColor: widget.parallelogramColor,
                        guideLines: widget.guideLines,
                        vectors: widget.vectors,
                        trajectories: widget.trajectories,
                        markers: widget.markers,
                      ),
                    ),
                  ),
                ),
                if (widget.interactivePanZoom)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MiniPlaneButton(
                          icon: Icons.add,
                          tooltip: 'Zoom in',
                          style: widget.style,
                          onTap: () => _zoomBy(1.25),
                        ),
                        const SizedBox(width: 4),
                        _MiniPlaneButton(
                          icon: Icons.remove,
                          tooltip: 'Zoom out',
                          style: widget.style,
                          onTap: () => _zoomBy(0.8),
                        ),
                        const SizedBox(width: 4),
                        _MiniPlaneButton(
                          icon: Icons.center_focus_strong_rounded,
                          tooltip: 'Recenter',
                          style: widget.style,
                          onTap: _resetView,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MiniPlaneButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final SimPlotStyle style;
  final VoidCallback onTap;

  const _MiniPlaneButton({
    required this.icon,
    required this.tooltip,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: style.background.withValues(alpha: 0.88),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: style.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(icon, size: 15, color: style.text),
          ),
        ),
      ),
    );
  }
}

class _CoordinatePlanePainter extends CustomPainter {
  final PlotViewport viewport;
  final SimPlotStyle style;
  final bool showGrid;
  final List<Offset> Function(Offset p)? gridTransform;
  final List<Offset>? parallelogram;
  final Color? parallelogramColor;
  final List<SimLineGuideSpec> guideLines;
  final List<SimVectorSpec> vectors;
  final List<SimTrajectorySpec> trajectories;
  final List<SimPointMarker> markers;

  _CoordinatePlanePainter({
    required this.viewport,
    required this.style,
    required this.showGrid,
    required this.gridTransform,
    required this.parallelogram,
    required this.parallelogramColor,
    required this.guideLines,
    required this.vectors,
    required this.trajectories,
    required this.markers,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final vp = viewport;
    if (showGrid) {
      paintAxesAndGrid(canvas, vp, style);
    }

    canvas.save();
    canvas.clipRect(vp.plotRect);

    if (gridTransform != null) {
      final tPaint = Paint()
        ..color = style.secondary.withValues(alpha: 0.25)
        ..strokeWidth = 1.0;
      final minI = vp.xMin.floor() - 1;
      final maxI = vp.xMax.ceil() + 1;
      final minJ = vp.yMin.floor() - 1;
      final maxJ = vp.yMax.ceil() + 1;
      final spanI = maxI - minI + 1;
      final spanJ = maxJ - minJ + 1;
      final stepI = spanI > 64 ? (spanI / 64).ceil() : 1;
      final stepJ = spanJ > 64 ? (spanJ / 64).ceil() : 1;
      final startI = stepI > 1 ? (minI ~/ stepI) * stepI : minI;
      final startJ = stepJ > 1 ? (minJ ~/ stepJ) * stepJ : minJ;
      for (var i = startI, count = 0; i <= maxI && count < 64; i += stepI, count++) {
        final pts = gridTransform!(Offset(i.toDouble(), 0));
        if (pts.length >= 2 &&
            pts.first.dx.isFinite &&
            pts.first.dy.isFinite &&
            pts.last.dx.isFinite &&
            pts.last.dy.isFinite) {
          final p1 = vp.toPx(pts.first.dx, pts.first.dy);
          final p2 = vp.toPx(pts.last.dx, pts.last.dy);
          canvas.drawLine(p1, p2, tPaint);
        }
      }
      for (var j = startJ, count = 0; j <= maxJ && count < 64; j += stepJ, count++) {
        final pts = gridTransform!(Offset(0, j.toDouble()));
        if (pts.length >= 2 &&
            pts.first.dx.isFinite &&
            pts.first.dy.isFinite &&
            pts.last.dx.isFinite &&
            pts.last.dy.isFinite) {
          final p1 = vp.toPx(pts.first.dx, pts.first.dy);
          final p2 = vp.toPx(pts.last.dx, pts.last.dy);
          canvas.drawLine(p1, p2, tPaint);
        }
      }
    }

    if (parallelogram != null &&
        parallelogram!.length >= 3 &&
        parallelogram!.every((pt) => pt.dx.isFinite && pt.dy.isFinite)) {
      final path = Path();
      for (var i = 0; i < parallelogram!.length; i++) {
        final p = vp.toPx(parallelogram![i].dx, parallelogram![i].dy);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      final c = parallelogramColor ?? style.accent;
      canvas.drawPath(path, Paint()..color = c.withValues(alpha: 0.22));
      canvas.drawPath(
        path,
        Paint()
          ..color = c.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    for (final g in guideLines) {
      if (!g.p1.dx.isFinite ||
          !g.p1.dy.isFinite ||
          !g.p2.dx.isFinite ||
          !g.p2.dy.isFinite) {
        continue;
      }
      final p1 = vp.toPx(g.p1.dx, g.p1.dy);
      final p2 = vp.toPx(g.p2.dx, g.p2.dy);
      final p = Paint()
        ..color = g.color
        ..strokeWidth = g.strokeWidth;
      if (g.dashed) {
        paintDashedLine(canvas, p1, p2, p);
      } else {
        canvas.drawLine(p1, p2, p);
      }
      if (g.label != null && g.label!.isNotEmpty) {
        final mid = Offset((p1.dx + p2.dx) * 0.5, (p1.dy + p2.dy) * 0.5);
        paintLabel(
          canvas,
          g.label!,
          mid + const Offset(4, -12),
          color: g.color,
          size: 10.5,
          bg: style.background.withValues(alpha: 0.78),
        );
      }
    }

    for (final traj in trajectories) {
      final finitePts = [
        for (final pt in traj.points)
          if (pt.dx.isFinite && pt.dy.isFinite) pt,
      ];
      if (finitePts.length >= 2) {
        final paint = Paint()
          ..color = traj.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = traj.strokeWidth
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round;
        if (traj.dashed) {
          for (var i = 1; i < finitePts.length; i++) {
            final a = vp.toPx(finitePts[i - 1].dx, finitePts[i - 1].dy);
            final b = vp.toPx(finitePts[i].dx, finitePts[i].dy);
            paintDashedLine(canvas, a, b, paint, dash: 5, gap: 3);
          }
        } else {
          final path = Path();
          for (var i = 0; i < finitePts.length; i++) {
            final px = vp.toPx(finitePts[i].dx, finitePts[i].dy);
            i == 0 ? path.moveTo(px.dx, px.dy) : path.lineTo(px.dx, px.dy);
          }
          canvas.drawPath(path, paint);
        }
      }
      if (traj.showMarkers) {
        for (final pt in finitePts) {
          final px = vp.toPx(pt.dx, pt.dy);
          canvas.drawCircle(px, 3.0, Paint()..color = traj.color);
        }
      }
    }

    for (final v in vectors) {
      if (!v.from.dx.isFinite ||
          !v.from.dy.isFinite ||
          !v.to.dx.isFinite ||
          !v.to.dy.isFinite) {
        continue;
      }
      final from = vp.toPx(v.from.dx, v.from.dy);
      final to = vp.toPx(v.to.dx, v.to.dy);
      paintArrow(
        canvas,
        from,
        to,
        v.color,
        strokeWidth: v.strokeWidth,
        dashed: v.dashed,
        glow: v.glow,
      );
      if (v.label != null && v.label!.isNotEmpty) {
        paintLabel(
          canvas,
          v.label!,
          Offset(
            (to.dx + 6).clamp(
              vp.plotRect.left + 4,
              math.max(vp.plotRect.left + 4, vp.plotRect.right - 36),
            ),
            (to.dy - 14).clamp(
              vp.plotRect.top + 4,
              math.max(vp.plotRect.top + 4, vp.plotRect.bottom - 18),
            ),
          ),
          color: v.color,
          size: 11,
          weight: FontWeight.w700,
          bg: style.background.withValues(alpha: 0.78),
        );
      }
    }

    for (final m in markers) {
      if (!m.point.dx.isFinite || !m.point.dy.isFinite) continue;
      final px = vp.toPx(m.point.dx, m.point.dy);
      if (m.glow) {
        paintGlowDot(canvas, px, m.color, r: m.radius, ring: m.ring);
      } else {
        canvas.drawCircle(px, m.radius, Paint()..color = m.color);
        if (m.ring) {
          canvas.drawCircle(
            px,
            m.radius + 3.5,
            Paint()
              ..color = style.text
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
        }
      }
      if (m.label != null && m.label!.isNotEmpty) {
        paintLabel(
          canvas,
          m.label!,
          Offset(
            (px.dx + m.radius + 4).clamp(
              vp.plotRect.left + 4,
              math.max(vp.plotRect.left + 4, vp.plotRect.right - 40),
            ),
            (px.dy - 10).clamp(
              vp.plotRect.top + 4,
              math.max(vp.plotRect.top + 4, vp.plotRect.bottom - 18),
            ),
          ),
          color: m.color,
          size: 10.5,
          bg: style.background.withValues(alpha: 0.8),
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoordinatePlanePainter oldDelegate) => true;
}

// ── 2. SimLinePlot ─────────────────────────────────────────────────────────

class SimLinePlot extends StatelessWidget {
  final double xMin;
  final double xMax;
  final double? yMin;
  final double? yMax;
  final bool logY;
  final List<SimSeriesSpec> series;
  final List<SimShadedBandSpec> bands;
  final List<SimReferenceLineSpec> refLines;
  final List<SimScatterSpec> scatters;
  final List<SimSegmentSpec> segments;
  final String? xLabel;
  final String? yLabel;
  final String Function(double)? xTickFormat;
  final String Function(double)? yTickFormat;
  final List<double>? xTicks;
  final List<double>? yTicks;
  final ValueChanged<Offset>? onTapData;
  final double aspectRatio;
  final SimPlotStyle style;

  const SimLinePlot({
    super.key,
    required this.xMin,
    required this.xMax,
    this.yMin,
    this.yMax,
    this.logY = false,
    this.series = const [],
    this.bands = const [],
    this.refLines = const [],
    this.scatters = const [],
    this.segments = const [],
    this.xLabel,
    this.yLabel,
    this.xTickFormat,
    this.yTickFormat,
    this.xTicks,
    this.yTicks,
    this.onTapData,
    this.aspectRatio = 1.65,
    this.style = const SimPlotStyle.light(),
  });

  double _mapY(double v) {
    if (!logY) return _safeFinite(v, 0.0);
    final clamped = math.max(_safeFinite(v, 1e-17), 1e-17);
    return math.log(clamped) / math.ln10;
  }

  double _unmapY(double mapped) {
    if (!logY) return mapped;
    return math.pow(10.0, mapped).toDouble();
  }

  (double, double) _resolveYRange() {
    if (yMin != null && yMax != null) {
      var lo = _mapY(yMin!);
      var hi = _mapY(yMax!);
      if (hi <= lo) hi = lo + 1.0;
      return (lo, hi);
    }

    var lo = double.infinity;
    var hi = double.negativeInfinity;

    void include(double rawY) {
      if (!rawY.isFinite) return;
      final y = _mapY(rawY);
      if (!y.isFinite) return;
      if (y < lo) lo = y;
      if (y > hi) hi = y;
    }

    for (final s in series) {
      for (final p in s.points) {
        if (p != null && p.dx.isFinite) include(p.dy);
      }
      if (s.fn != null) {
        var sXMin = _safeFinite(xMin, 0.0);
        var sXMax = _safeFinite(xMax, 1.0);
        if (sXMax <= sXMin) sXMax = sXMin + 1.0;
        const samples = 64;
        for (var i = 0; i <= samples; i++) {
          final x = sXMin + (sXMax - sXMin) * i / samples;
          include(s.fn!(x));
        }
      }
    }
    for (final sc in scatters) {
      for (final p in sc.points) {
        if (p.dx.isFinite) include(p.dy);
      }
    }
    for (final seg in segments) {
      if (seg.p1.dx.isFinite && seg.p2.dx.isFinite) {
        include(seg.p1.dy);
        include(seg.p2.dy);
      }
    }
    for (final b in bands) {
      if (b.kind == SimShadedBandKind.yRange) {
        include(b.from);
        include(b.to);
      } else if (b.kind == SimShadedBandKind.envelope) {
        for (final (x, lower, upper) in b.envelopePoints) {
          if (x.isFinite) {
            include(lower);
            include(upper);
          }
        }
      }
    }
    for (final r in refLines) {
      if (r.axis == SimReferenceAxis.horizontal) include(r.value);
    }

    if (!lo.isFinite || !hi.isFinite) {
      return (yMin != null ? _mapY(yMin!) : 0.0, yMax != null ? _mapY(yMax!) : 1.0);
    }
    final span = hi - lo;
    final pad = span.abs() < 1e-9 ? 0.5 : span * 0.12;
    final resolvedLo = yMin != null ? _mapY(yMin!) : lo - (logY ? 0.2 : pad * 0.4);
    var resolvedHi = yMax != null ? _mapY(yMax!) : hi + pad;
    if (resolvedHi <= resolvedLo) resolvedHi = resolvedLo + 1.0;
    return (resolvedLo, resolvedHi);
  }

  @override
  Widget build(BuildContext context) {
    final (resolvedYMin, resolvedYMax) = _resolveYRange();
    final mappedRefLines = refLines
        .where((r) => r.value.isFinite)
        .map(
          (r) => r.axis == SimReferenceAxis.horizontal
              ? SimReferenceLineSpec.horizontal(
                  value: _mapY(r.value),
                  color: r.color,
                  label: r.label,
                  dashed: r.dashed,
                  strokeWidth: r.strokeWidth,
                )
              : r,
        )
        .toList();

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final vp = PlotViewport(
            size,
            xMin: xMin,
            xMax: xMax,
            yMin: resolvedYMin,
            yMax: resolvedYMax,
            padding: EdgeInsets.fromLTRB(
              logY ? 50 : 46,
              yLabel != null ? 20 : 12,
              14,
              xLabel != null ? 32 : 24,
            ),
          );

          final painter = _LinePlotPainter(
            vp: vp,
            style: style,
            logY: logY,
            mapY: _mapY,
            series: series,
            bands: bands,
            refLines: mappedRefLines,
            scatters: scatters,
            segments: segments,
            xLabel: xLabel,
            yLabel: yLabel,
            xTickFormat: xTickFormat,
            yTickFormat: yTickFormat ??
                (logY
                    ? (v) => PlotViewport.formatTick(_unmapY(v))
                    : null),
            xTicks: xTicks,
            yTicks: yTicks?.map(_mapY).toList(),
          );

          final paintWidget = CustomPaint(size: size, painter: painter);

          return Container(
            decoration: BoxDecoration(
              color: style.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: style.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: onTapData == null
                ? paintWidget
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      final data = vp.toData(d.localPosition);
                      onTapData!(Offset(data.dx, _unmapY(data.dy)));
                    },
                    child: paintWidget,
                  ),
          );
        },
      ),
    );
  }
}

class _LinePlotPainter extends CustomPainter {
  final PlotViewport vp;
  final SimPlotStyle style;
  final bool logY;
  final double Function(double) mapY;
  final List<SimSeriesSpec> series;
  final List<SimShadedBandSpec> bands;
  final List<SimReferenceLineSpec> refLines;
  final List<SimScatterSpec> scatters;
  final List<SimSegmentSpec> segments;
  final String? xLabel;
  final String? yLabel;
  final String Function(double)? xTickFormat;
  final String Function(double)? yTickFormat;
  final List<double>? xTicks;
  final List<double>? yTicks;

  _LinePlotPainter({
    required this.vp,
    required this.style,
    required this.logY,
    required this.mapY,
    required this.series,
    required this.bands,
    required this.refLines,
    required this.scatters,
    required this.segments,
    required this.xLabel,
    required this.yLabel,
    required this.xTickFormat,
    required this.yTickFormat,
    required this.xTicks,
    required this.yTicks,
  });

  List<List<Offset>> _resolveSeriesPolylines(SimSeriesSpec spec) {
    if (spec.fn != null) {
      final count = math.max(120, vp.plotRect.width.ceil());
      final out = <List<Offset>>[];
      var cur = <Offset>[];
      for (var i = 0; i <= count; i++) {
        final x = vp.xMin + (vp.xMax - vp.xMin) * i / count;
        final rawY = spec.fn!(x);
        if (!rawY.isFinite) {
          if (cur.isNotEmpty) {
            out.add(cur);
            cur = <Offset>[];
          }
          continue;
        }
        final y = mapY(rawY);
        if (!y.isFinite) continue;
        cur.add(Offset(x, y));
      }
      if (cur.isNotEmpty) out.add(cur);
      return out;
    }

    final out = <List<Offset>>[];
    var cur = <Offset>[];
    for (final p in spec.points) {
      if (p == null || !p.dx.isFinite || !p.dy.isFinite) {
        if (cur.isNotEmpty) {
          out.add(cur);
          cur = <Offset>[];
        }
        continue;
      }
      cur.add(Offset(p.dx, mapY(p.dy)));
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    paintAxesAndGrid(
      canvas,
      vp,
      style,
      xTicks: xTicks,
      yTicks: yTicks,
      xLabel: xLabel,
      yLabel: yLabel,
      drawZeroAxes: !logY,
      xTickFormat: xTickFormat,
      yTickFormat: yTickFormat,
    );

    canvas.save();
    canvas.clipRect(vp.plotRect);

    // 1. Shaded bands
    for (final band in bands) {
      if (band.kind == SimShadedBandKind.yRange) {
        if (!band.from.isFinite || !band.to.isFinite) continue;
        final yA = mapY(band.from);
        final yB = mapY(band.to);
        if (!yA.isFinite || !yB.isFinite) continue;
        final top = vp.sy(math.max(yA, yB));
        final bot = vp.sy(math.min(yA, yB));
        final rect = Rect.fromLTRB(vp.plotRect.left, top, vp.plotRect.right, bot);
        canvas.drawRect(rect, Paint()..color = band.color);
      } else if (band.kind == SimShadedBandKind.xRange) {
        if (!band.from.isFinite || !band.to.isFinite) continue;
        final x0 = math.min(band.from, band.to);
        final x1 = math.max(band.from, band.to);
        final idx = band.fillUnderSeriesIndex;
        if (idx != null && idx >= 0 && idx < series.length) {
          final spec = series[idx];
          final baselineDataY =
              logY ? vp.yMin : math.max(vp.yMin, math.min(vp.yMax, 0.0));
          final baselineY = vp.sy(baselineDataY);
          final path = Path()..moveTo(vp.sx(x0), baselineY);
          const steps = 80;
          if (spec.fn != null) {
            for (var i = 0; i <= steps; i++) {
              final x = x0 + (x1 - x0) * i / steps;
              final rawY = spec.fn!(x);
              if (!rawY.isFinite) continue;
              final y = mapY(rawY);
              if (y.isFinite) {
                path.lineTo(vp.sx(x), vp.sy(y));
              }
            }
          } else {
            for (final p in spec.points) {
              if (p != null &&
                  p.dx.isFinite &&
                  p.dx >= x0 &&
                  p.dx <= x1 &&
                  p.dy.isFinite) {
                path.lineTo(vp.sx(p.dx), vp.sy(mapY(p.dy)));
              }
            }
          }
          path
            ..lineTo(vp.sx(x1), baselineY)
            ..close();
          canvas.drawPath(path, Paint()..color = band.color);
        } else {
          final rect = Rect.fromLTRB(
            vp.sx(x0),
            vp.plotRect.top,
            vp.sx(x1),
            vp.plotRect.bottom,
          );
          canvas.drawRect(rect, Paint()..color = band.color);
        }
        if (band.borderColor != null) {
          final bp = Paint()
            ..color = band.borderColor!
            ..strokeWidth = 1.2;
          canvas.drawLine(
            Offset(vp.sx(x0), vp.plotRect.top),
            Offset(vp.sx(x0), vp.plotRect.bottom),
            bp,
          );
          canvas.drawLine(
            Offset(vp.sx(x1), vp.plotRect.top),
            Offset(vp.sx(x1), vp.plotRect.bottom),
            bp,
          );
        }
      } else if (band.kind == SimShadedBandKind.envelope) {
        final valid = [
          for (final pt in band.envelopePoints)
            if (pt.$1.isFinite && pt.$2.isFinite && pt.$3.isFinite) pt,
        ];
        if (valid.length >= 2) {
          final path = Path();
          for (var i = 0; i < valid.length; i++) {
            final (x, _, upper) = valid[i];
            final px = vp.toPx(x, mapY(upper));
            i == 0 ? path.moveTo(px.dx, px.dy) : path.lineTo(px.dx, px.dy);
          }
          for (var i = valid.length - 1; i >= 0; i--) {
            final (x, lower, _) = valid[i];
            final px = vp.toPx(x, mapY(lower));
            path.lineTo(px.dx, px.dy);
          }
          path.close();
          canvas.drawPath(path, Paint()..color = band.color);
        }
      }
    }

    // 2. Reference lines
    for (final r in refLines) {
      if (!r.value.isFinite) continue;
      final p = Paint()
        ..color = r.color
        ..strokeWidth = r.strokeWidth;
      late final Offset a;
      late final Offset b;
      if (r.axis == SimReferenceAxis.vertical) {
        final px = vp.sx(r.value);
        a = Offset(px, vp.plotRect.top);
        b = Offset(px, vp.plotRect.bottom);
      } else {
        final py = vp.sy(r.value);
        a = Offset(vp.plotRect.left, py);
        b = Offset(vp.plotRect.right, py);
      }
      if (r.dashed) {
        paintDashedLine(canvas, a, b, p);
      } else {
        canvas.drawLine(a, b, p);
      }
      if (r.label != null && r.label!.isNotEmpty) {
        final at = r.axis == SimReferenceAxis.vertical
            ? Offset(
                (a.dx + 4).clamp(
                  vp.plotRect.left + 2,
                  math.max(vp.plotRect.left + 2, vp.plotRect.right - 56),
                ),
                vp.plotRect.top + 4,
              )
            : Offset(
                vp.plotRect.left + 6,
                (a.dy - 14).clamp(
                  vp.plotRect.top + 2,
                  math.max(vp.plotRect.top + 2, vp.plotRect.bottom - 16),
                ),
              );
        paintLabel(
          canvas,
          r.label!,
          at,
          color: r.color,
          size: 10,
          bg: style.background.withValues(alpha: 0.85),
        );
      }
    }

    // 3. Segments
    for (final seg in segments) {
      if (!seg.p1.dx.isFinite ||
          !seg.p1.dy.isFinite ||
          !seg.p2.dx.isFinite ||
          !seg.p2.dy.isFinite) {
        continue;
      }
      final a = vp.toPx(seg.p1.dx, mapY(seg.p1.dy));
      final b = vp.toPx(seg.p2.dx, mapY(seg.p2.dy));
      final p = Paint()
        ..color = seg.color
        ..strokeWidth = seg.strokeWidth
        ..strokeCap = StrokeCap.round;
      if (seg.dashed) {
        paintDashedLine(canvas, a, b, p);
      } else {
        canvas.drawLine(a, b, p);
      }
    }

    // 4. Series
    for (final s in series) {
      final segmentsList = _resolveSeriesPolylines(s);
      for (final poly in segmentsList) {
        if (poly.length >= 2) {
          final path = Path();
          for (var i = 0; i < poly.length; i++) {
            final px = vp.toPx(poly[i].dx, poly[i].dy);
            i == 0 ? path.moveTo(px.dx, px.dy) : path.lineTo(px.dx, px.dy);
          }

          if (s.fillOpacity > 0) {
            final baselineDataY =
                logY ? vp.yMin : math.max(vp.yMin, math.min(vp.yMax, 0.0));
            final baselinePy = vp.sy(baselineDataY);
            final fillPath = Path.from(path)
              ..lineTo(vp.sx(poly.last.dx), baselinePy)
              ..lineTo(vp.sx(poly.first.dx), baselinePy)
              ..close();
            canvas.drawPath(
              fillPath,
              Paint()..color = s.color.withValues(alpha: s.fillOpacity.clamp(0.0, 1.0)),
            );
          }

          final strokePaint = Paint()
            ..color = s.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = s.strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round;

          if (s.dashed) {
            for (var i = 1; i < poly.length; i++) {
              final a = vp.toPx(poly[i - 1].dx, poly[i - 1].dy);
              final b = vp.toPx(poly[i].dx, poly[i].dy);
              paintDashedLine(canvas, a, b, strokePaint, dash: 5, gap: 4);
            }
          } else {
            canvas.drawPath(path, strokePaint);
          }
        }
        if (s.showPoints) {
          for (final pt in poly) {
            canvas.drawCircle(
              vp.toPx(pt.dx, pt.dy),
              s.pointRadius,
              Paint()..color = s.color,
            );
          }
        }
      }
    }

    // 5. Scatters
    for (final sc in scatters) {
      for (final pt in sc.points) {
        if (!pt.dx.isFinite || !pt.dy.isFinite) continue;
        final px = vp.toPx(pt.dx, mapY(pt.dy));
        if (sc.square) {
          final rect = Rect.fromCenter(
            center: px,
            width: sc.radius * 2,
            height: sc.radius * 2,
          );
          canvas.drawRect(
            rect,
            Paint()
              ..color = sc.color
              ..style = sc.hollow ? PaintingStyle.stroke : PaintingStyle.fill
              ..strokeWidth = sc.ringWidth,
          );
        } else {
          canvas.drawCircle(
            px,
            sc.radius,
            Paint()
              ..color = sc.color
              ..style = sc.hollow ? PaintingStyle.stroke : PaintingStyle.fill
              ..strokeWidth = sc.ringWidth,
          );
          if (sc.ringColor != null) {
            canvas.drawCircle(
              px,
              sc.radius + 2.5,
              Paint()
                ..color = sc.ringColor!
                ..style = PaintingStyle.stroke
                ..strokeWidth = sc.ringWidth,
            );
          }
        }
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePlotPainter oldDelegate) => true;
}

// ── 3. SimBarPlot & SimRankedBarList ───────────────────────────────────────

class SimBarPlot extends StatelessWidget {
  final List<SimBarItem> bars;
  final SimBarStyle barStyle;
  final double baselineY;
  final List<SimSeriesSpec> overlays;
  final List<SimShadedBandSpec> bands;
  final List<SimReferenceLineSpec> refLines;
  final double? xMin;
  final double? xMax;
  final double? yMin;
  final double? yMax;
  final String? xLabel;
  final String? yLabel;
  final String Function(double)? xTickFormat;
  final String Function(double)? yTickFormat;
  final double aspectRatio;
  final SimPlotStyle style;

  const SimBarPlot({
    super.key,
    required this.bars,
    this.barStyle = SimBarStyle.bars,
    this.baselineY = 0.0,
    this.overlays = const [],
    this.bands = const [],
    this.refLines = const [],
    this.xMin,
    this.xMax,
    this.yMin,
    this.yMax,
    this.xLabel,
    this.yLabel,
    this.xTickFormat,
    this.yTickFormat,
    this.aspectRatio = 1.65,
    this.style = const SimPlotStyle.light(),
  });

  @override
  Widget build(BuildContext context) {
    double? finiteXMin;
    double? finiteXMax;
    for (final b in bars) {
      if (b.xStart.isFinite && b.xEnd.isFinite) {
        final lo = math.min(b.xStart, b.xEnd);
        final hi = math.max(b.xStart, b.xEnd);
        finiteXMin = finiteXMin == null ? lo : math.min(finiteXMin, lo);
        finiteXMax = finiteXMax == null ? hi : math.max(finiteXMax, hi);
      }
    }
    var rXMin = _safeFinite(xMin ?? finiteXMin ?? 0.0, 0.0);
    var rXMax = _safeFinite(xMax ?? finiteXMax ?? 1.0, rXMin + 1.0);
    if (rXMax <= rXMin) rXMax = rXMin + 1.0;

    final safeBaseline = _safeFinite(baselineY, 0.0);
    var loY = safeBaseline;
    var hiY = safeBaseline;
    for (final b in bars) {
      if (b.xStart.isFinite && b.xEnd.isFinite && b.y.isFinite) {
        if (b.y < loY) loY = b.y;
        if (b.y > hiY) hiY = b.y;
      }
    }
    for (final o in overlays) {
      for (final p in o.points) {
        if (p != null && p.dx.isFinite && p.dy.isFinite) {
          if (p.dy < loY) loY = p.dy;
          if (p.dy > hiY) hiY = p.dy;
        }
      }
      if (o.fn != null) {
        for (var i = 0; i <= 40; i++) {
          final x = rXMin + (rXMax - rXMin) * i / 40;
          final y = o.fn!(x);
          if (y.isFinite) {
            if (y < loY) loY = y;
            if (y > hiY) hiY = y;
          }
        }
      }
    }
    final spanY = hiY - loY;
    final padY = spanY.abs() < 1e-9 ? 0.5 : spanY * 0.12;
    final rYMin = _safeFinite(
      yMin ?? (loY < safeBaseline ? loY - padY * 0.5 : loY),
      0.0,
    );
    var rYMax = _safeFinite(yMax ?? hiY + padY, rYMin + 1.0);
    if (rYMax <= rYMin) rYMax = rYMin + 1.0;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final vp = PlotViewport(
            size,
            xMin: rXMin,
            xMax: rXMax,
            yMin: rYMin,
            yMax: rYMax,
            padding: EdgeInsets.fromLTRB(46, yLabel != null ? 20 : 12, 14, xLabel != null ? 32 : 24),
          );
          return Container(
            decoration: BoxDecoration(
              color: style.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: style.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              size: size,
              painter: _BarPlotPainter(
                vp: vp,
                style: style,
                bars: bars,
                barStyle: barStyle,
                baselineY: safeBaseline,
                overlays: overlays,
                bands: bands,
                refLines: refLines,
                xLabel: xLabel,
                yLabel: yLabel,
                xTickFormat: xTickFormat,
                yTickFormat: yTickFormat,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BarPlotPainter extends CustomPainter {
  final PlotViewport vp;
  final SimPlotStyle style;
  final List<SimBarItem> bars;
  final SimBarStyle barStyle;
  final double baselineY;
  final List<SimSeriesSpec> overlays;
  final List<SimShadedBandSpec> bands;
  final List<SimReferenceLineSpec> refLines;
  final String? xLabel;
  final String? yLabel;
  final String Function(double)? xTickFormat;
  final String Function(double)? yTickFormat;

  _BarPlotPainter({
    required this.vp,
    required this.style,
    required this.bars,
    required this.barStyle,
    required this.baselineY,
    required this.overlays,
    required this.bands,
    required this.refLines,
    required this.xLabel,
    required this.yLabel,
    required this.xTickFormat,
    required this.yTickFormat,
  });

  @override
  void paint(Canvas canvas, Size size) {
    paintAxesAndGrid(
      canvas,
      vp,
      style,
      xLabel: xLabel,
      yLabel: yLabel,
      xTickFormat: xTickFormat,
      yTickFormat: yTickFormat,
    );

    canvas.save();
    canvas.clipRect(vp.plotRect);

    for (final band in bands) {
      if (!band.from.isFinite || !band.to.isFinite) continue;
      if (band.kind == SimShadedBandKind.yRange) {
        canvas.drawRect(
          Rect.fromLTRB(
            vp.plotRect.left,
            vp.sy(math.max(band.from, band.to)),
            vp.plotRect.right,
            vp.sy(math.min(band.from, band.to)),
          ),
          Paint()..color = band.color,
        );
      } else if (band.kind == SimShadedBandKind.xRange) {
        canvas.drawRect(
          Rect.fromLTRB(
            vp.sx(math.min(band.from, band.to)),
            vp.plotRect.top,
            vp.sx(math.max(band.from, band.to)),
            vp.plotRect.bottom,
          ),
          Paint()..color = band.color,
        );
      }
    }

    final safeBase = _safeFinite(baselineY, 0.0);
    final basePy = vp.sy(safeBase);
    for (final b in bars) {
      if (!b.xStart.isFinite || !b.xEnd.isFinite || !b.y.isFinite) continue;
      final fillColor = b.highlighted ? (b.highlightColor ?? b.color) : b.color;
      if (barStyle == SimBarStyle.stems) {
        final cx = vp.sx(0.5 * (b.xStart + b.xEnd));
        final topPy = vp.sy(b.y);
        canvas.drawLine(
          Offset(cx, basePy),
          Offset(cx, topPy),
          Paint()
            ..color = fillColor
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(cx, topPy), 4.2, Paint()..color = fillColor);
      } else {
        final x0 = vp.sx(math.min(b.xStart, b.xEnd));
        final x1 = vp.sx(math.max(b.xStart, b.xEnd));
        final inset = barStyle == SimBarStyle.histogram ? 0.5 : math.min(3.0, (x1 - x0) * 0.12);
        final left = x0 + inset;
        final right = math.max(left + 1.0, x1 - inset);
        final yPy = vp.sy(b.y);
        final rect = Rect.fromLTRB(
          left,
          math.min(yPy, basePy),
          right,
          math.max(yPy, basePy),
        );
        if (barStyle == SimBarStyle.histogram) {
          canvas.drawRect(rect, Paint()..color = fillColor);
          canvas.drawRect(
            rect,
            Paint()
              ..color = style.background.withValues(alpha: 0.7)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8,
          );
        } else {
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              rect,
              topLeft: b.y >= safeBase ? const Radius.circular(4) : Radius.zero,
              topRight: b.y >= safeBase ? const Radius.circular(4) : Radius.zero,
            ),
            Paint()..color = fillColor,
          );
        }
      }
    }

    for (final r in refLines) {
      if (!r.value.isFinite) continue;
      final p = Paint()
        ..color = r.color
        ..strokeWidth = r.strokeWidth;
      final a = r.axis == SimReferenceAxis.vertical
          ? Offset(vp.sx(r.value), vp.plotRect.top)
          : Offset(vp.plotRect.left, vp.sy(r.value));
      final b = r.axis == SimReferenceAxis.vertical
          ? Offset(vp.sx(r.value), vp.plotRect.bottom)
          : Offset(vp.plotRect.right, vp.sy(r.value));
      r.dashed ? paintDashedLine(canvas, a, b, p) : canvas.drawLine(a, b, p);
    }

    for (final o in overlays) {
      final path = Path();
      var hasMove = false;
      if (o.fn != null) {
        const steps = 100;
        for (var i = 0; i <= steps; i++) {
          final x = vp.xMin + (vp.xMax - vp.xMin) * i / steps;
          final y = o.fn!(x);
          if (!y.isFinite) continue;
          final px = vp.toPx(x, y);
          if (!hasMove) {
            path.moveTo(px.dx, px.dy);
            hasMove = true;
          } else {
            path.lineTo(px.dx, px.dy);
          }
        }
      } else {
        for (final pt in o.points) {
          if (pt == null || !pt.dx.isFinite || !pt.dy.isFinite) continue;
          final px = vp.toPx(pt.dx, pt.dy);
          if (!hasMove) {
            path.moveTo(px.dx, px.dy);
            hasMove = true;
          } else {
            path.lineTo(px.dx, px.dy);
          }
        }
      }
      if (hasMove) {
        canvas.drawPath(
          path,
          Paint()
            ..color = o.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = o.strokeWidth
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarPlotPainter oldDelegate) => true;
}

class SimRankedBarList extends StatelessWidget {
  final List<SimRankedBarItem> items;
  final void Function(int index)? onTapItem;

  const SimRankedBarList({
    super.key,
    required this.items,
    this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _RankedBarRow(
            item: items[i],
            onTap: onTapItem == null ? null : () => onTapItem!(i),
          ),
        ],
      ],
    );
  }
}

class _RankedBarRow extends StatelessWidget {
  final SimRankedBarItem item;
  final VoidCallback? onTap;

  const _RankedBarRow({required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final frac = item.fraction.isFinite ? item.fraction.clamp(0.0, 1.0) : 0.0;
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: item.selected ? item.color.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.selected ? item.color : AppColors.line,
          width: item.selected ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (item.rank != null) ...[
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${item.rank}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: item.color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                item.valueText,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: item.color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 6,
              color: AppColors.line,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: frac,
                child: Container(color: item.color),
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: content,
    );
  }
}

// ── 4. Contour, Heatmap, DotGrid, AttentionMatrix ──────────────────────────

class SimContourPlot extends StatefulWidget {
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final double Function(double x, double y) field;
  final List<double> contourLevels;
  final int nx;
  final int ny;
  final double? clipMin;
  final double? clipMax;
  final List<SimTrajectorySpec> trajectories;
  final Offset? startPoint;
  final Offset? targetPoint;
  final ValueChanged<Offset>? onTapData;
  final double aspectRatio;
  final SimPlotStyle style;

  const SimContourPlot({
    super.key,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.field,
    required this.contourLevels,
    this.nx = 44,
    this.ny = 38,
    this.clipMin,
    this.clipMax,
    this.trajectories = const [],
    this.startPoint,
    this.targetPoint,
    this.onTapData,
    this.aspectRatio = 1.25,
    this.style = const SimPlotStyle.dark(),
  });

  @override
  State<SimContourPlot> createState() => _SimContourPlotState();
}

class _SimContourPlotState extends State<SimContourPlot> {
  late List<List<double>> _grid;
  late double _vMin;
  late double _vMax;

  @override
  void initState() {
    super.initState();
    _recomputeGrid();
  }

  @override
  void didUpdateWidget(SimContourPlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.field != widget.field ||
        oldWidget.xMin != widget.xMin ||
        oldWidget.xMax != widget.xMax ||
        oldWidget.yMin != widget.yMin ||
        oldWidget.yMax != widget.yMax ||
        oldWidget.nx != widget.nx ||
        oldWidget.ny != widget.ny ||
        oldWidget.clipMin != widget.clipMin ||
        oldWidget.clipMax != widget.clipMax) {
      _recomputeGrid();
    }
  }

  void _recomputeGrid() {
    final nx = math.max(2, widget.nx);
    final ny = math.max(2, widget.ny);
    final grid = <List<double>>[];
    var lo = double.infinity;
    var hi = double.negativeInfinity;

    for (var j = 0; j <= ny; j++) {
      final y = widget.yMin + (widget.yMax - widget.yMin) * j / ny;
      final row = <double>[];
      for (var i = 0; i <= nx; i++) {
        final x = widget.xMin + (widget.xMax - widget.xMin) * i / nx;
        var v = widget.field(x, y);
        if (!v.isFinite) v = 0.0;
        if (widget.clipMin != null && v < widget.clipMin!) v = widget.clipMin!;
        if (widget.clipMax != null && v > widget.clipMax!) v = widget.clipMax!;
        if (v < lo) lo = v;
        if (v > hi) hi = v;
        row.add(v);
      }
      grid.add(row);
    }
    _grid = grid;
    _vMin = lo.isFinite ? lo : 0.0;
    _vMax = hi.isFinite && hi > _vMin ? hi : _vMin + 1.0;
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final vp = PlotViewport(
            size,
            xMin: widget.xMin,
            xMax: widget.xMax,
            yMin: widget.yMin,
            yMax: widget.yMax,
            padding: const EdgeInsets.fromLTRB(36, 12, 12, 24),
          );
          final paintWidget = CustomPaint(
            size: size,
            painter: _ContourPainter(
              vp: vp,
              style: widget.style,
              grid: _grid,
              vMin: _vMin,
              vMax: _vMax,
              contourLevels: widget.contourLevels,
              trajectories: widget.trajectories,
              startPoint: widget.startPoint,
              targetPoint: widget.targetPoint,
            ),
          );

          return Container(
            decoration: BoxDecoration(
              color: widget.style.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: widget.style.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: widget.onTapData == null
                ? paintWidget
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) =>
                        widget.onTapData!(vp.toData(d.localPosition)),
                    child: paintWidget,
                  ),
          );
        },
      ),
    );
  }
}

class _ContourPainter extends CustomPainter {
  final PlotViewport vp;
  final SimPlotStyle style;
  final List<List<double>> grid;
  final double vMin;
  final double vMax;
  final List<double> contourLevels;
  final List<SimTrajectorySpec> trajectories;
  final Offset? startPoint;
  final Offset? targetPoint;

  _ContourPainter({
    required this.vp,
    required this.style,
    required this.grid,
    required this.vMin,
    required this.vMax,
    required this.contourLevels,
    required this.trajectories,
    required this.startPoint,
    required this.targetPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = vp.plotRect;
    final ny = grid.length - 1;
    final nx = grid[0].length - 1;
    final span = vMax - vMin;

    canvas.save();
    canvas.clipRect(rect);

    final cellW = rect.width / nx;
    final cellH = rect.height / ny;
    for (var j = 0; j < ny; j++) {
      for (var i = 0; i < nx; i++) {
        final avg = 0.25 *
            (grid[j][i] + grid[j][i + 1] + grid[j + 1][i] + grid[j + 1][i + 1]);
        final t = ((avg - vMin) / span).clamp(0.0, 1.0);
        final cellRect = Rect.fromLTWH(
          rect.left + i * cellW,
          rect.bottom - (j + 1) * cellH,
          cellW + 0.6,
          cellH + 0.6,
        );
        canvas.drawRect(cellRect, Paint()..color = magma(t));
      }
    }

    paintContourLines(canvas, vp, grid, contourLevels);

    for (final traj in trajectories) {
      if (traj.points.length >= 2) {
        final path = Path();
        for (var i = 0; i < traj.points.length; i++) {
          final px = vp.toPx(traj.points[i].dx, traj.points[i].dy);
          i == 0 ? path.moveTo(px.dx, px.dy) : path.lineTo(px.dx, px.dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = traj.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = traj.strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      if (traj.points.isNotEmpty) {
        final cur = vp.toPx(traj.points.last.dx, traj.points.last.dy);
        paintGlowDot(canvas, cur, traj.color, r: 5);
      }
    }

    if (startPoint != null) {
      paintGlowDot(
        canvas,
        vp.toPx(startPoint!.dx, startPoint!.dy),
        Colors.white,
        r: 5,
      );
    }
    if (targetPoint != null) {
      paintStar(
        canvas,
        vp.toPx(targetPoint!.dx, targetPoint!.dy),
        8,
        AppColors.gold,
      );
    }

    canvas.restore();

    paintAxesAndGrid(
      canvas,
      vp,
      style.copyWithGridTransparent(),
      drawZeroAxes: false,
    );
  }

  @override
  bool shouldRepaint(_ContourPainter oldDelegate) => true;
}

extension on SimPlotStyle {
  SimPlotStyle copyWithGridTransparent() => SimPlotStyle(
        background: background,
        border: border,
        grid: Colors.transparent,
        axis: axis,
        text: text,
        mutedText: mutedText,
        primary: primary,
        secondary: secondary,
        accent: accent,
      );
}

Color _sampleRamp(double t, SimColorRamp ramp) {
  final c = t.isFinite ? t.clamp(0.0, 1.0) : 0.0;
  switch (ramp) {
    case SimColorRamp.grayscale:
      final v = (c * 255).round();
      return Color.fromARGB(255, v, v, v);
    case SimColorRamp.maroonHeat:
      return Color.lerp(
        const Color(0xFFFAF7F2),
        AppColors.maroon,
        c,
      )!;
    case SimColorRamp.magma:
      return magma(c);
    case SimColorRamp.burgundyAlpha:
      return AppColors.maroon.withValues(alpha: 0.08 + 0.88 * c);
  }
}

class SimHeatmapGrid extends StatelessWidget {
  final int rows;
  final int cols;
  final List<double> values;
  final SimColorRamp ramp;
  final bool normalizeMinMax;
  final List<SimScatterSpec> overlays;
  final void Function(int row, int col)? onTapCell;
  final double aspectRatio;

  const SimHeatmapGrid({
    super.key,
    required this.rows,
    required this.cols,
    required this.values,
    this.ramp = SimColorRamp.maroonHeat,
    this.normalizeMinMax = true,
    this.overlays = const [],
    this.onTapCell,
    this.aspectRatio = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final paintWidget = CustomPaint(
              size: size,
              painter: _HeatmapGridPainter(
                rows: rows,
                cols: cols,
                values: values,
                ramp: ramp,
                normalizeMinMax: normalizeMinMax,
                overlays: overlays,
              ),
            );
            return onTapCell == null
                ? paintWidget
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      if (rows <= 0 ||
                          cols <= 0 ||
                          size.width <= 0 ||
                          size.height <= 0) {
                        return;
                      }
                      final col = (d.localPosition.dx / size.width * cols)
                          .floor()
                          .clamp(0, cols - 1);
                      final row = (d.localPosition.dy / size.height * rows)
                          .floor()
                          .clamp(0, rows - 1);
                      onTapCell!(row, col);
                    },
                    child: paintWidget,
                  );
          },
        ),
      ),
    );
  }
}

class _HeatmapGridPainter extends CustomPainter {
  final int rows;
  final int cols;
  final List<double> values;
  final SimColorRamp ramp;
  final bool normalizeMinMax;
  final List<SimScatterSpec> overlays;

  _HeatmapGridPainter({
    required this.rows,
    required this.cols,
    required this.values,
    required this.ramp,
    required this.normalizeMinMax,
    required this.overlays,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (rows <= 0 || cols <= 0 || size.width <= 0 || size.height <= 0) return;
    var lo = 0.0;
    var hi = 1.0;
    if (normalizeMinMax && values.isNotEmpty) {
      lo = double.infinity;
      hi = double.negativeInfinity;
      for (final v in values) {
        if (!v.isFinite) continue;
        if (v < lo) lo = v;
        if (v > hi) hi = v;
      }
      if (!lo.isFinite || !hi.isFinite) {
        lo = 0.0;
        hi = 1.0;
      } else if ((hi - lo).abs() < 1e-12) {
        hi = lo + 1.0;
      }
    }
    final span = hi - lo;
    final cellW = size.width / cols;
    final cellH = size.height / rows;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final idx = r * cols + c;
        final raw = idx < values.length && values[idx].isFinite ? values[idx] : 0.0;
        final t = ((raw - lo) / span).clamp(0.0, 1.0);
        canvas.drawRect(
          Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.5, cellH + 0.5),
          Paint()..color = _sampleRamp(t, ramp),
        );
      }
    }

    for (final sc in overlays) {
      for (final pt in sc.points) {
        if (!pt.dx.isFinite || !pt.dy.isFinite) continue;
        final px = Offset(pt.dx * size.width, (1 - pt.dy) * size.height);
        canvas.drawCircle(
          px,
          sc.radius,
          Paint()
            ..color = sc.color
            ..style = sc.hollow ? PaintingStyle.stroke : PaintingStyle.fill
            ..strokeWidth = sc.ringWidth,
        );
        if (sc.ringColor != null) {
          canvas.drawCircle(
            px,
            sc.radius + 1.5,
            Paint()
              ..color = sc.ringColor!
              ..style = PaintingStyle.stroke
              ..strokeWidth = sc.ringWidth,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HeatmapGridPainter oldDelegate) => true;
}

class SimDotGrid extends StatelessWidget {
  final int rows;
  final int cols;
  final List<SimDotCell> cells;
  final bool square;
  final void Function(int index)? onTapCell;
  final double aspectRatio;

  const SimDotGrid({
    super.key,
    required this.rows,
    required this.cols,
    required this.cells,
    this.square = false,
    this.onTapCell,
    this.aspectRatio = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final paintWidget = CustomPaint(
              size: size,
              painter: _DotGridPainter(
                rows: rows,
                cols: cols,
                cells: cells,
                square: square,
              ),
            );
            return onTapCell == null
                ? paintWidget
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      if (rows <= 0 ||
                          cols <= 0 ||
                          size.width <= 0 ||
                          size.height <= 0) {
                        return;
                      }
                      final col = (d.localPosition.dx / size.width * cols)
                          .floor()
                          .clamp(0, cols - 1);
                      final row = (d.localPosition.dy / size.height * rows)
                          .floor()
                          .clamp(0, rows - 1);
                      final idx = row * cols + col;
                      if (idx >= 0 && idx < cells.length) {
                        onTapCell!(idx);
                      }
                    },
                    child: paintWidget,
                  );
          },
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  final int rows;
  final int cols;
  final List<SimDotCell> cells;
  final bool square;

  _DotGridPainter({
    required this.rows,
    required this.cols,
    required this.cells,
    required this.square,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (rows <= 0 || cols <= 0 || size.width <= 0 || size.height <= 0) return;
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final r = math.max(1.5, math.min(cellW, cellH) * 0.36);

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final idx = row * cols + col;
        if (idx >= cells.length) break;
        final cell = cells[idx];
        final cx = (col + 0.5) * cellW;
        final cy = (row + 0.5) * cellH;
        if (square) {
          final rect = Rect.fromCenter(
            center: Offset(cx, cy),
            width: cellW * 0.78,
            height: cellH * 0.78,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(3)),
            Paint()..color = cell.color,
          );
          if (cell.ringColor != null) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, const Radius.circular(3)),
              Paint()
                ..color = cell.ringColor!
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.6,
            );
          }
        } else {
          canvas.drawCircle(Offset(cx, cy), r, Paint()..color = cell.color);
          if (cell.ringColor != null) {
            canvas.drawCircle(
              Offset(cx, cy),
              r + 1.5,
              Paint()
                ..color = cell.ringColor!
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.6,
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) => true;
}

class SimAttentionMatrix extends StatelessWidget {
  final List<String> tokens;
  final List<List<double>> matrix;
  final Color baseColor;
  final void Function(int row, int col)? onTapCell;

  const SimAttentionMatrix({
    super.key,
    required this.tokens,
    required this.matrix,
    this.baseColor = AppColors.maroon,
    this.onTapCell,
  });

  @override
  Widget build(BuildContext context) {
    final n = tokens.length;
    if (n == 0) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final needsScroll =
            constraints.maxWidth < 380 || (56.0 + 20.0 * n > constraints.maxWidth);
        final gridWidth = needsScroll ? 360.0 : constraints.maxWidth;
        const labelPad = 56.0;
        final cellSize = math.max(20.0, (gridWidth - labelPad) / n);
        final totalW = labelPad + cellSize * n;
        final totalH = 38.0 + cellSize * n;

        final canvasWidget = SizedBox(
          width: totalW,
          height: totalH,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: onTapCell == null
                ? null
                : (d) {
                    final col = ((d.localPosition.dx - labelPad) / cellSize).floor();
                    final row = ((d.localPosition.dy - 38.0) / cellSize).floor();
                    if (row >= 0 && row < n && col >= 0 && col < n) {
                      onTapCell!(row, col);
                    }
                  },
            child: CustomPaint(
              size: Size(totalW, totalH),
              painter: _AttentionMatrixPainter(
                tokens: tokens,
                matrix: matrix,
                baseColor: baseColor,
                labelPad: labelPad,
                topPad: 38.0,
                cellSize: cellSize,
              ),
            ),
          ),
        );

        final decorated = Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: needsScroll
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: canvasWidget,
                )
              : canvasWidget,
        );
        return decorated;
      },
    );
  }
}

class _AttentionMatrixPainter extends CustomPainter {
  final List<String> tokens;
  final List<List<double>> matrix;
  final Color baseColor;
  final double labelPad;
  final double topPad;
  final double cellSize;

  _AttentionMatrixPainter({
    required this.tokens,
    required this.matrix,
    required this.baseColor,
    required this.labelPad,
    required this.topPad,
    required this.cellSize,
  });

  String _shortTok(String t) => t.length <= 6 ? t : '${t.substring(0, 5)}…';

  @override
  void paint(Canvas canvas, Size size) {
    final n = tokens.length;
    for (var i = 0; i < n; i++) {
      // Column header
      final colTp = TextPainter(
        text: TextSpan(
          text: _shortTok(tokens[i]),
          style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: cellSize + 8);
      canvas.save();
      canvas.translate(labelPad + (i + 0.5) * cellSize, topPad - 4);
      canvas.rotate(-math.pi / 4);
      colTp.paint(canvas, Offset(0, -colTp.height / 2));
      canvas.restore();

      // Row header
      final rowTp = TextPainter(
        text: TextSpan(
          text: _shortTok(tokens[i]),
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: labelPad - 6);
      rowTp.paint(
        canvas,
        Offset(
          math.max(2, labelPad - rowTp.width - 5),
          topPad + i * cellSize + (cellSize - rowTp.height) / 2,
        ),
      );

      final row = i < matrix.length ? matrix[i] : const <double>[];
      for (var j = 0; j < n; j++) {
        final raw = j < row.length && row[j].isFinite ? row[j].clamp(0.0, 1.0) : 0.0;
        final rect = Rect.fromLTWH(
          labelPad + j * cellSize,
          topPad + i * cellSize,
          cellSize - 1,
          cellSize - 1,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          Paint()..color = baseColor.withValues(alpha: 0.05 + 0.90 * raw),
        );
        if (cellSize >= 22) {
          final pct = (raw * 100).round();
          final tp = TextPainter(
            text: TextSpan(
              text: '$pct',
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: raw > 0.45 ? Colors.white : AppColors.ink,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(
            canvas,
            Offset(
              rect.center.dx - tp.width / 2,
              rect.center.dy - tp.height / 2,
            ),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_AttentionMatrixPainter oldDelegate) => true;
}

// ── 5. SimNetworkGraph ─────────────────────────────────────────────────────

class SimNetworkGraph extends StatelessWidget {
  final List<SimNetworkLayer> layers;
  final List<SimNetworkEdge> edges;
  final Color positiveColor;
  final Color negativeColor;
  final double height;
  final void Function(int layerIndex, int nodeIndex)? onTapNode;

  const SimNetworkGraph({
    super.key,
    required this.layers,
    required this.edges,
    this.positiveColor = AppColors.maroon,
    this.negativeColor = const Color(0xFFBD806D),
    this.height = 220,
    this.onTapNode,
  });

  Offset _nodeCenter(Size size, int layerIdx, int nodeIdx) {
    final layerCount = layers.length;
    final nodeCount = layers[layerIdx].nodes.length;
    final xPad = 38.0;
    final usableW = math.max(1.0, size.width - xPad * 2);
    final x = layerCount <= 1
        ? size.width * 0.5
        : xPad + usableW * layerIdx / (layerCount - 1);
    const topPad = 28.0;
    const bottomPad = 14.0;
    final usableH = math.max(1.0, size.height - topPad - bottomPad);
    final y = nodeCount <= 1
        ? topPad + usableH * 0.5
        : topPad + usableH * (nodeIdx + 0.5) / nodeCount;
    return Offset(x, y);
  }

  @override
  Widget build(BuildContext context) {
    if (layers.isEmpty) return const SizedBox.shrink();
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, height);
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  size: size,
                  painter: _NetworkGraphPainter(
                    layers: layers,
                    edges: edges,
                    positiveColor: positiveColor,
                    negativeColor: negativeColor,
                    nodeCenter: (l, i) => _nodeCenter(size, l, i),
                  ),
                ),
              ),
              for (var l = 0; l < layers.length; l++)
                for (var n = 0; n < layers[l].nodes.length; n++)
                  _buildNodePill(size, l, n, layers[l].nodes[n]),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNodePill(
    Size size,
    int layerIdx,
    int nodeIdx,
    SimNetworkNode node,
  ) {
    final center = _nodeCenter(size, layerIdx, nodeIdx);
    const pillW = 46.0;
    const pillH = 28.0;
    final color = node.color ?? AppColors.maroon;
    return Positioned(
      left: (center.dx - pillW / 2).clamp(2.0, math.max(2.0, size.width - pillW - 2)),
      top: (center.dy - pillH / 2).clamp(2.0, math.max(2.0, size.height - pillH - 2)),
      width: pillW,
      height: pillH,
      child: GestureDetector(
        onTap: onTapNode == null ? null : () => onTapNode!(layerIdx, nodeIdx),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: node.selected ? color : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: color,
              width: node.selected ? 2.0 : 1.4,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2)),
            ],
          ),
          child: Text(
            node.valueText ?? node.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: node.selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _NetworkGraphPainter extends CustomPainter {
  final List<SimNetworkLayer> layers;
  final List<SimNetworkEdge> edges;
  final Color positiveColor;
  final Color negativeColor;
  final Offset Function(int layer, int index) nodeCenter;

  _NetworkGraphPainter({
    required this.layers,
    required this.edges,
    required this.positiveColor,
    required this.negativeColor,
    required this.nodeCenter,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var l = 0; l < layers.length; l++) {
      final first = layers[l].nodes.isEmpty
          ? Offset(size.width * 0.5, 16)
          : nodeCenter(l, 0);
      paintLabel(
        canvas,
        layers[l].title,
        Offset(first.dx, 10),
        color: AppColors.muted,
        size: 10,
        weight: FontWeight.w700,
        center: true,
      );
    }

    for (final e in edges) {
      if (e.fromLayer < 0 ||
          e.fromLayer >= layers.length ||
          e.toLayer < 0 ||
          e.toLayer >= layers.length) {
        continue;
      }
      if (e.fromIndex < 0 ||
          e.fromIndex >= layers[e.fromLayer].nodes.length ||
          e.toIndex < 0 ||
          e.toIndex >= layers[e.toLayer].nodes.length) {
        continue;
      }
      final a = nodeCenter(e.fromLayer, e.fromIndex);
      final b = nodeCenter(e.toLayer, e.toIndex);
      final w = e.weight.isFinite ? e.weight : 0.0;
      final mag = w.abs().clamp(0.0, 5.0);
      final base = w >= 0 ? positiveColor : negativeColor;
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = base.withValues(alpha: (0.25 + 0.15 * mag).clamp(0.2, 0.92))
          ..strokeWidth = (1.0 + mag * 0.85).clamp(1.0, 4.5)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_NetworkGraphPainter oldDelegate) => true;
}

// ── 6. SimDrawingPad & SimDrawingController ────────────────────────────────

double _distToSegmentSq(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
  if (lenSq <= 1e-6) {
    final d = p - a;
    return d.dx * d.dx + d.dy * d.dy;
  }
  final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
      .clamp(0.0, 1.0);
  final proj = Offset(a.dx + t * ab.dx, a.dy + t * ab.dy);
  final d = p - proj;
  return d.dx * d.dx + d.dy * d.dy;
}

/// Synchronously rasterizes freehand [strokes] on [canvasSize] into a
/// `[targetSize * targetSize]` grayscale [Float32List] in `[0.0, 1.0]`.
Float32List rasterizeStrokesTo28x28(
  List<List<Offset>> strokes, {
  required Size canvasSize,
  int targetSize = 28,
  double strokeWidth = 19,
}) {
  final out = Float32List(targetSize * targetSize);
  if (strokes.isEmpty ||
      canvasSize.width <= 0 ||
      canvasSize.height <= 0 ||
      targetSize <= 0) {
    return out;
  }

  final scaleX = targetSize / canvasSize.width;
  final scaleY = targetSize / canvasSize.height;
  final scaledStroke =
      strokeWidth * (canvasSize.width / 280.0) * math.min(scaleX, scaleY);
  final radius = math.max(0.55, scaledStroke * 0.5);
  final aaFeather = 0.65;

  for (var py = 0; py < targetSize; py++) {
    for (var px = 0; px < targetSize; px++) {
      final sample = Offset(px + 0.5, py + 0.5);
      var minDistSq = double.infinity;

      for (final stroke in strokes) {
        if (stroke.isEmpty) continue;
        if (stroke.length == 1) {
          final pt = Offset(stroke[0].dx * scaleX, stroke[0].dy * scaleY);
          final d = sample - pt;
          final dSq = d.dx * d.dx + d.dy * d.dy;
          if (dSq < minDistSq) minDistSq = dSq;
        } else {
          for (var i = 1; i < stroke.length; i++) {
            final a = Offset(stroke[i - 1].dx * scaleX, stroke[i - 1].dy * scaleY);
            final b = Offset(stroke[i].dx * scaleX, stroke[i].dy * scaleY);
            final dSq = _distToSegmentSq(sample, a, b);
            if (dSq < minDistSq) minDistSq = dSq;
          }
        }
      }

      if (minDistSq.isFinite) {
        final dist = math.sqrt(minDistSq);
        if (dist <= radius) {
          out[py * targetSize + px] = 1.0;
        } else if (dist < radius + aaFeather) {
          out[py * targetSize + px] =
              (1.0 - (dist - radius) / aaFeather).clamp(0.0, 1.0);
        }
      }
    }
  }
  return out;
}

class SimDrawingController extends ChangeNotifier {
  final List<List<Offset>> _strokes = [];
  Size _lastCanvasSize = const Size(280, 280);

  List<List<Offset>> get strokes => List.unmodifiable(_strokes);
  bool get hasDrawing => _strokes.any((s) => s.isNotEmpty);

  void _setCanvasSize(Size size) {
    if (size.width > 0 && size.height > 0) {
      _lastCanvasSize = size;
    }
  }

  void startStroke(Offset local) {
    _strokes.add([local]);
    notifyListeners();
  }

  void appendPoint(Offset local) {
    if (_strokes.isEmpty) {
      _strokes.add([local]);
    } else {
      _strokes.last.add(local);
    }
    notifyListeners();
  }

  void endStroke() {
    notifyListeners();
  }

  void clear() {
    _strokes.clear();
    notifyListeners();
  }

  Float32List toGrayscale28x28({
    Size? canvasSize,
    double strokeWidth = 19,
  }) =>
      rasterizeStrokesTo28x28(
        _strokes,
        canvasSize: canvasSize ?? _lastCanvasSize,
        strokeWidth: strokeWidth,
      );
}

class SimDrawingPad extends StatelessWidget {
  final SimDrawingController controller;
  final VoidCallback? onDrawingChanged;
  final double strokeWidth;

  const SimDrawingPad({
    super.key,
    required this.controller,
    this.onDrawingChanged,
    this.strokeWidth = 19,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          controller._setCanvasSize(size);
          return Container(
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF2E3548), width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: SimTouch(
              onDown: (p) {
                controller.startStroke(p);
                onDrawingChanged?.call();
              },
              onMove: (p) {
                controller.appendPoint(p);
                onDrawingChanged?.call();
              },
              onUp: () {
                controller.endStroke();
                onDrawingChanged?.call();
              },
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) => CustomPaint(
                  size: size,
                  painter: _DrawingPadPainter(
                    strokes: controller.strokes,
                    strokeWidth: strokeWidth * (size.width / 280.0),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DrawingPadPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final double strokeWidth;

  _DrawingPadPainter({required this.strokes, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final guidePaint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      guidePaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      guidePaint,
    );

    final strokePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = strokeWidth.clamp(4.0, 32.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final s in strokes) {
      if (s.isEmpty) continue;
      if (s.length == 1) {
        canvas.drawCircle(
          s.first,
          strokePaint.strokeWidth * 0.5,
          Paint()..color = Colors.white,
        );
      } else {
        final path = Path()..moveTo(s.first.dx, s.first.dy);
        for (var i = 1; i < s.length; i++) {
          path.lineTo(s[i].dx, s[i].dy);
        }
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(_DrawingPadPainter oldDelegate) => true;
}

// ── 7. Responsive Layout Helpers ───────────────────────────────────────────

class SimPlotCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? badge;
  final Widget child;
  final Widget? legend;
  final Widget? footer;

  const SimPlotCard({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    required this.child,
    this.legend,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Flexible(child: badge!),
              ],
            ],
          ),
          const SizedBox(height: 10),
          child,
          if (legend != null) ...[
            const SizedBox(height: 10),
            legend!,
          ],
          if (footer != null) ...[
            const SizedBox(height: 10),
            footer!,
          ],
        ],
      ),
    );
  }
}

class SimLegendItem {
  final String label;
  final Color color;
  final bool dashed;

  const SimLegendItem(this.label, this.color, {this.dashed = false});
}

class SimLegend extends StatelessWidget {
  final List<SimLegendItem> items;

  const SimLegend({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: item.dashed ? 2 : 10,
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(item.dashed ? 1 : 3),
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class SimMetricWrapItem {
  final String label;
  final String value;
  final Color color;

  const SimMetricWrapItem(
    this.label,
    this.value, {
    this.color = AppColors.maroon,
  });
}

class SimMetricWrap extends StatelessWidget {
  final List<SimMetricWrapItem> metrics;
  final int maxColumns;

  const SimMetricWrap({
    super.key,
    required this.metrics,
    this.maxColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    if (metrics.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 8.0;
        final cols = constraints.maxWidth < 380
            ? math.min(2, metrics.length)
            : math.min(maxColumns, metrics.length);
        final itemWidth = math.max(
          80.0,
          (constraints.maxWidth - spacing * (cols - 1)) / cols,
        );
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final m in metrics)
              SizedBox(
                width: itemWidth,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: m.color,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
