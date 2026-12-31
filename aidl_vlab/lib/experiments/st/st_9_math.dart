import 'dart:math' as math;

/// Mode for ST-9 Linear and Multiple Linear Regression.
enum St9Mode { simple, multiple }

/// Preset datasets matching website `components/simulations/st9/index.tsx`.
enum St9Preset {
  linear(
    label: 'Study Hours vs Score',
    shortLabel: 'Linear',
    points: [
      St9Point(1, 2.8),
      St9Point(2, 4.9),
      St9Point(3, 6.2),
      St9Point(4, 8.5),
      St9Point(5, 9.7),
      St9Point(6, 12.1),
      St9Point(7, 13.8),
    ],
  ),
  outlier(
    label: 'High-Leverage Outlier',
    shortLabel: 'Outlier',
    points: [
      St9Point(1, 2.6),
      St9Point(2, 4.2),
      St9Point(3, 5.8),
      St9Point(4, 7.4),
      St9Point(5, 9.1),
      St9Point(8, 4.5),
    ],
  ),
  curved(
    label: 'Non-Linear (Curved)',
    shortLabel: 'Curved',
    points: [
      St9Point(1, 1.5),
      St9Point(2, 2.4),
      St9Point(3, 4.1),
      St9Point(4, 6.8),
      St9Point(5, 10.2),
      St9Point(6, 14.5),
    ],
  );

  const St9Preset({
    required this.label,
    required this.shortLabel,
    required this.points,
  });

  final String label;
  final String shortLabel;
  final List<St9Point> points;
}

class St9Point {
  const St9Point(this.x, this.y);
  final double x;
  final double y;
}

class St9Residual {
  const St9Residual({
    required this.x,
    required this.y,
    required this.yhat,
    required this.e,
  });

  final double x;
  final double y;
  final double yhat;
  final double e;
}

class St9SimpleStats {
  const St9SimpleStats({
    required this.n,
    required this.meanX,
    required this.meanY,
    required this.olsB0,
    required this.olsB1,
    required this.b0,
    required this.b1,
    required this.residuals,
    required this.sse,
    required this.sst,
    required this.r2,
    required this.rmse,
  });

  final int n;
  final double meanX;
  final double meanY;
  final double olsB0;
  final double olsB1;
  final double b0;
  final double b1;
  final List<St9Residual> residuals;
  final double sse;
  final double sst;
  final double r2;
  final double rmse;
}

class St9MultiRow {
  const St9MultiRow({required this.x1, required this.x2, required this.y});
  final double x1;
  final double x2;
  final double y;
}

class St9MultiStats {
  const St9MultiStats({
    required this.rows,
    required this.b0,
    required this.b1,
    required this.b2,
    required this.r2,
    required this.adjR2,
    required this.rmse,
    required this.vif,
    required this.residuals,
  });

  final List<St9MultiRow> rows;
  final double b0;
  final double b1;
  final double b2;
  final double r2;
  final double adjR2;
  final double rmse;
  final double vif;
  final List<St9Residual> residuals;
}

/// Gaussian elimination with partial pivoting for 3x3 normal equations.
List<double> solve3x3(List<List<double>> a, List<double> b) {
  final m = List.generate(3, (r) => [...a[r], b[r]]);
  for (var col = 0; col < 3; col++) {
    var pivot = col;
    for (var r = col + 1; r < 3; r++) {
      if (m[r][col].abs() > m[pivot][col].abs()) {
        pivot = r;
      }
    }
    final tmp = m[col];
    m[col] = m[pivot];
    m[pivot] = tmp;

    final div = m[col][col].abs() > 1e-12 ? m[col][col] : 1e-9;
    for (var c = col; c < 4; c++) {
      m[col][c] /= div;
    }
    for (var r = 0; r < 3; r++) {
      if (r == col) continue;
      final factor = m[r][col];
      for (var c = col; c < 4; c++) {
        m[r][c] -= factor * m[col][c];
      }
    }
  }
  return [m[0][3], m[1][3], m[2][3]];
}

/// Exact simple linear regression statistics matching website `st9/index.tsx`.
St9SimpleStats computeSimpleRegression(
  List<St9Point> points, {
  bool useManualLine = false,
  double manualB0 = 1.0,
  double manualB1 = 1.8,
}) {
  if (points.isEmpty) {
    return const St9SimpleStats(
      n: 0,
      meanX: 0,
      meanY: 0,
      olsB0: 0,
      olsB1: 0,
      b0: 0,
      b1: 0,
      residuals: [],
      sse: 0,
      sst: 0,
      r2: 1,
      rmse: 0,
    );
  }

  final n = points.length;
  final meanX = points.fold<double>(0, (s, p) => s + p.x) / n;
  final meanY = points.fold<double>(0, (s, p) => s + p.y) / n;

  var sxx = 0.0;
  var sxy = 0.0;
  var sst = 0.0;
  for (final p in points) {
    final dx = p.x - meanX;
    final dy = p.y - meanY;
    sxx += dx * dx;
    sxy += dx * dy;
    sst += dy * dy;
  }

  final olsB1 = sxx > 0 ? sxy / sxx : 0.0;
  final olsB0 = meanY - olsB1 * meanX;

  final b0 = useManualLine ? manualB0 : olsB0;
  final b1 = useManualLine ? manualB1 : olsB1;

  final residuals = <St9Residual>[];
  var sse = 0.0;
  for (final p in points) {
    final yhat = b0 + b1 * p.x;
    final e = p.y - yhat;
    sse += e * e;
    residuals.add(St9Residual(x: p.x, y: p.y, yhat: yhat, e: e));
  }

  final r2 = sst > 0 ? math.max(0.0, 1.0 - sse / sst) : 1.0;
  final rmse = math.sqrt(sse / n);

  return St9SimpleStats(
    n: n,
    meanX: meanX,
    meanY: meanY,
    olsB0: olsB0,
    olsB1: olsB1,
    b0: b0,
    b1: b1,
    residuals: residuals,
    sse: sse,
    sst: sst,
    r2: r2,
    rmse: rmse,
  );
}

/// Exact multiple linear regression normal-equation fit matching `st9/index.tsx`.
St9MultiStats computeMultipleRegression({
  required double trueB2,
  required double noiseStd,
  required double collinearity,
}) {
  const n = 24;
  final rows = <St9MultiRow>[];
  for (var i = 0; i < n; i++) {
    final x1 = 1.0 + (i / (n - 1)) * 7.0;
    final z = math.sin(i * 2.1) * 2.2;
    final x2 = collinearity * (x1 - 4.5) +
        math.sqrt(math.max(0.05, 1.0 - collinearity * collinearity)) * z +
        3.0;
    final eps = math.cos(i * 3.7) * noiseStd;
    final y = 2.0 + 1.5 * x1 + trueB2 * x2 + eps;
    rows.add(St9MultiRow(x1: x1, x2: x2, y: y));
  }

  final xtx = List.generate(3, (_) => List<double>.filled(3, 0.0));
  final xty = List<double>.filled(3, 0.0);
  for (final r in rows) {
    final vec = [1.0, r.x1, r.x2];
    for (var i = 0; i < 3; i++) {
      xty[i] += vec[i] * r.y;
      for (var j = 0; j < 3; j++) {
        xtx[i][j] += vec[i] * vec[j];
      }
    }
  }

  final beta = solve3x3(xtx, xty);
  final b0 = beta[0];
  final b1 = beta[1];
  final b2 = beta[2];

  final meanY = rows.fold<double>(0, (s, r) => s + r.y) / n;
  var sse = 0.0;
  var sst = 0.0;
  final residuals = <St9Residual>[];
  for (final r in rows) {
    final yhat = b0 + b1 * r.x1 + b2 * r.x2;
    final e = r.y - yhat;
    sse += e * e;
    final dy = r.y - meanY;
    sst += dy * dy;
    residuals.add(St9Residual(x: r.x1, y: r.y, yhat: yhat, e: e));
  }

  final r2 = sst > 0 ? 1.0 - sse / sst : 1.0;
  final adjR2 = 1.0 - ((1.0 - r2) * (n - 1)) / (n - 2 - 1);
  final rmse = math.sqrt(sse / (n - 3));
  final vif = 1.0 / math.max(0.05, 1.0 - collinearity * collinearity);

  return St9MultiStats(
    rows: rows,
    b0: b0,
    b1: b1,
    b2: b2,
    r2: r2,
    adjR2: adjR2,
    rmse: rmse,
    vif: vif,
    residuals: residuals,
  );
}
