import 'dart:math' as math;

enum St8SeriesPreset { ar1, randomWalk, trend, seasonal, combined }

enum St8DecompMode { additive, multiplicative }

enum St8AdfDeterministic { none, constant, trend }

class St8TimeSeriesData {
  final List<double> values;
  final List<String> labels;
  final String description;

  const St8TimeSeriesData({
    required this.values,
    required this.labels,
    required this.description,
  });
}

class St8SeriesConfig {
  final St8SeriesPreset preset;
  final int length;
  final int seed;
  final double intercept;
  final double trend;
  final double amplitude;
  final int period;
  final double noiseSd;
  final double phi;

  const St8SeriesConfig({
    this.preset = St8SeriesPreset.combined,
    this.length = 96,
    this.seed = 2026,
    this.intercept = 50,
    this.trend = 0.25,
    this.amplitude = 8,
    this.period = 12,
    this.noiseSd = 2.0,
    this.phi = 0.7,
  });
}

class St8Decomposition {
  final List<double?> trend;
  final List<double> seasonal;
  final List<double?> remainder;
  final St8DecompMode mode;
  final int period;

  const St8Decomposition({
    required this.trend,
    required this.seasonal,
    required this.remainder,
    required this.mode,
    required this.period,
  });
}

class St8CorrelogramPoint {
  final int lag;
  final double value;
  final bool significant;

  const St8CorrelogramPoint({
    required this.lag,
    required this.value,
    required this.significant,
  });
}

class St8AcfPacfResult {
  final List<St8CorrelogramPoint> acf;
  final List<St8CorrelogramPoint> pacf;
  final double confidence;

  const St8AcfPacfResult({
    required this.acf,
    required this.pacf,
    required this.confidence,
  });
}

class St8AdfCriticalValues {
  final double one;
  final double five;
  final double ten;

  const St8AdfCriticalValues({
    required this.one,
    required this.five,
    required this.ten,
  });
}

class St8AdfResult {
  final double statistic;
  final String pValueBand;
  final St8AdfCriticalValues criticalValues;
  final int lags;
  final int observations;
  final St8AdfDeterministic deterministic;
  final String decision;
  final bool rejected;

  const St8AdfResult({
    required this.statistic,
    required this.pValueBand,
    required this.criticalValues,
    required this.lags,
    required this.observations,
    required this.deterministic,
    required this.decision,
    required this.rejected,
  });
}

class St8ArimaConfig {
  final int p;
  final int d;
  final int q;
  final int horizon;
  final int interval; // 80 or 95
  final bool includeConstant;

  const St8ArimaConfig({
    this.p = 1,
    this.d = 0,
    this.q = 0,
    this.horizon = 12,
    this.interval = 95,
    this.includeConstant = true,
  });
}

class St8ForecastPoint {
  final int step;
  final double value;
  final double lower;
  final double upper;
  final double standardError;

  const St8ForecastPoint({
    required this.step,
    required this.value,
    required this.lower,
    required this.upper,
    required this.standardError,
  });
}

class St8ArimaFit {
  final St8ArimaConfig config;
  final double constant;
  final List<double> ar;
  final List<double> ma;
  final List<double> residuals;
  final double sigma2;
  final double sse;
  final double aic;
  final int observationsUsed;
  final List<St8ForecastPoint> forecasts;
  final bool converged;
  final List<String> warnings;

  const St8ArimaFit({
    required this.config,
    required this.constant,
    required this.ar,
    required this.ma,
    required this.residuals,
    required this.sigma2,
    required this.sse,
    required this.aic,
    required this.observationsUsed,
    required this.forecasts,
    required this.converged,
    required this.warnings,
  });
}

double _mean(List<double> x) =>
    x.fold<double>(0, (s, v) => s + v) / x.length;

double _variance(List<double> x) {
  final m = _mean(x);
  return x.fold<double>(0, (s, v) => s + (v - m) * (v - m)) /
      math.max(1, x.length - 1);
}

int _imul32(int a, int b) {
  final aHi = (a >> 16) & 0xFFFF;
  final aLo = a & 0xFFFF;
  final bHi = (b >> 16) & 0xFFFF;
  final bLo = b & 0xFFFF;
  return ((aLo * bLo) + (((aHi * bLo + aLo * bHi) & 0xFFFF) << 16)) & 0xFFFFFFFF;
}

double Function() _mulberry32(int seed) {
  var t = seed & 0xFFFFFFFF;
  return () {
    t = (t + 0x6D2B79F5) & 0xFFFFFFFF;
    var x = t;
    x = _imul32(x ^ (x >> 15), x | 1);
    x = (x ^ ((x + _imul32(x ^ (x >> 7), x | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    return ((x ^ (x >> 14)) & 0xFFFFFFFF) / 4294967296.0;
  };
}

double Function() _gaussian(double Function() random) {
  double? spare;
  return () {
    if (spare != null) {
      final x = spare!;
      spare = null;
      return x;
    }
    var u = 0.0;
    while (u <= 2.220446049250313e-16) {
      u = random();
    }
    final v = random();
    final mag = math.sqrt(-2.0 * math.log(u));
    spare = mag * math.sin(2.0 * math.pi * v);
    return mag * math.cos(2.0 * math.pi * v);
  };
}

double _tanh(double x) {
  if (x > 20) return 1.0;
  if (x < -20) return -1.0;
  final e2x = math.exp(2 * x);
  return (e2x - 1) / (e2x + 1);
}

St8TimeSeriesData st8GenerateSeries(St8SeriesConfig c) {
  if (c.length < 24 || c.length > 1000) {
    throw ArgumentError('Series length must be between 24 and 1,000.');
  }
  final random = _mulberry32(c.seed);
  final noise = _gaussian(random);
  final values = <double>[];
  var previous = c.intercept;
  final safePhi = c.phi.clamp(-0.97, 0.97);
  final safePeriod = c.period.clamp(2, c.length ~/ 2);

  for (var t = 0; t < c.length; t++) {
    final e = c.noiseSd * noise();
    final double y;
    switch (c.preset) {
      case St8SeriesPreset.ar1:
        y = c.intercept * (1 - safePhi) + safePhi * previous + e;
        previous = y;
      case St8SeriesPreset.randomWalk:
        y = (t == 0 ? c.intercept : previous) + e;
        previous = y;
      case St8SeriesPreset.trend:
        y = c.intercept + c.trend * t + e;
      case St8SeriesPreset.seasonal:
        y = c.intercept +
            c.amplitude * math.sin(2 * math.pi * t / safePeriod) +
            e;
      case St8SeriesPreset.combined:
        y = c.intercept +
            c.trend * t +
            c.amplitude * math.sin(2 * math.pi * t / safePeriod) +
            e;
    }
    values.add(y);
  }

  return St8TimeSeriesData(
    values: values,
    labels: [for (var i = 0; i < values.length; i++) '${i + 1}'],
    description: c.preset.name,
  );
}

List<double> st8FirstDifference(List<double> values, [int order = 1]) {
  if (order < 0 || order > 2) {
    throw ArgumentError('Differencing order must be 0, 1, or 2.');
  }
  var out = List<double>.from(values);
  for (var d = 0; d < order; d++) {
    final next = <double>[];
    for (var i = 1; i < out.length; i++) {
      next.add(out[i] - out[i - 1]);
    }
    out = next;
  }
  return out;
}

List<double?> _movingAverageCentered(List<double> values, int period) {
  final n = values.length;
  final out = List<double?>.filled(n, null);
  if (period % 2 == 1) {
    final half = period ~/ 2;
    for (var t = half; t < n - half; t++) {
      out[t] = _mean(values.sublist(t - half, t + half + 1));
    }
  } else {
    final half = period ~/ 2;
    final ma = <double>[
      for (var i = 0; i <= n - period; i++)
        _mean(values.sublist(i, i + period)),
    ];
    for (var t = half; t < n - half; t++) {
      out[t] = (ma[t - half] + ma[t - half + 1]) / 2.0;
    }
  }
  return out;
}

St8Decomposition st8DecomposeSeries(
  List<double> values,
  int period, {
  St8DecompMode mode = St8DecompMode.additive,
}) {
  if (period < 2 || period > values.length ~/ 2) {
    throw ArgumentError('Seasonal period must be between 2 and floor(n/2).');
  }
  if (mode == St8DecompMode.multiplicative && values.any((v) => v <= 0)) {
    throw ArgumentError(
      'Multiplicative decomposition requires strictly positive observations.',
    );
  }
  final trend = _movingAverageCentered(values, period);
  final buckets = List.generate(period, (_) => <double>[]);
  for (var i = 0; i < values.length; i++) {
    final tr = trend[i];
    if (tr != null && tr != 0) {
      buckets[i % period].add(
        mode == St8DecompMode.additive ? values[i] - tr : values[i] / tr,
      );
    }
  }
  var seasonal = [
    for (final b in buckets)
      b.isNotEmpty
          ? _mean(b)
          : (mode == St8DecompMode.additive ? 0.0 : 1.0),
  ];
  final correction = _mean(seasonal);
  if (mode == St8DecompMode.additive) {
    seasonal = [for (final v in seasonal) v - correction];
  } else {
    seasonal = [for (final v in seasonal) v / correction];
  }
  final remainder = <double?>[
    for (var i = 0; i < values.length; i++)
      trend[i] == null
          ? null
          : (mode == St8DecompMode.additive
              ? values[i] - trend[i]! - seasonal[i % period]
              : values[i] / (trend[i]! * seasonal[i % period])),
  ];
  return St8Decomposition(
    trend: trend,
    seasonal: seasonal,
    remainder: remainder,
    mode: mode,
    period: period,
  );
}

List<double> st8SeasonallyAdjust(
  List<double> values,
  St8Decomposition decomp,
) {
  return [
    for (var i = 0; i < values.length; i++)
      decomp.mode == St8DecompMode.additive
          ? values[i] - decomp.seasonal[i % decomp.period]
          : values[i] / decomp.seasonal[i % decomp.period],
  ];
}

double st8ReapplySeasonality(
  double value,
  int futureIndex,
  St8Decomposition decomp,
) {
  final s = decomp.seasonal[futureIndex % decomp.period];
  return decomp.mode == St8DecompMode.additive ? value + s : value * s;
}

St8AcfPacfResult st8CalculateAcfPacf(List<double> values, {int? maxLag}) {
  if (values.length < 8) {
    throw ArgumentError('ACF/PACF requires at least 8 finite observations.');
  }
  final targetMax = maxLag ?? math.min(24, values.length ~/ 3);
  final maxL = targetMax.clamp(1, values.length - 2);
  final avg = _mean(values);
  final centered = [for (final v in values) v - avg];
  final denom = centered.fold<double>(0, (s, v) => s + v * v);
  if (denom <= 1e-20) {
    throw ArgumentError('ACF/PACF is undefined for a constant series.');
  }

  final acfValues = <double>[1.0];
  for (var lag = 1; lag <= maxL; lag++) {
    var sum = 0.0;
    for (var t = lag; t < values.length; t++) {
      sum += centered[t] * centered[t - lag];
    }
    acfValues.add(sum / denom);
  }

  // Durbin-Levinson recursion for PACF.
  final pacfValues = <double>[1.0];
  var phi = <double>[];
  var variance = 1.0;
  for (var k = 1; k <= maxL; k++) {
    var numerator = acfValues[k];
    for (var j = 1; j < k; j++) {
      numerator -= (j - 1 < phi.length ? phi[j - 1] : 0.0) * acfValues[k - j];
    }
    final reflection =
        (numerator / math.max(variance, 1e-12)).clamp(-1.0, 1.0);
    final next = List<double>.filled(k, 0.0);
    for (var j = 1; j < k; j++) {
      next[j - 1] = phi[j - 1] - reflection * phi[k - j - 1];
    }
    next[k - 1] = reflection;
    phi = next;
    variance *= math.max(1e-12, 1 - reflection * reflection);
    pacfValues.add(reflection);
  }

  final conf = 1.96 / math.sqrt(values.length);
  return St8AcfPacfResult(
    acf: [
      for (var i = 1; i <= maxL; i++)
        St8CorrelogramPoint(
          lag: i,
          value: acfValues[i],
          significant: acfValues[i].abs() > conf,
        ),
    ],
    pacf: [
      for (var i = 1; i <= maxL; i++)
        St8CorrelogramPoint(
          lag: i,
          value: pacfValues[i],
          significant: pacfValues[i].abs() > conf,
        ),
    ],
    confidence: conf,
  );
}

List<double> _solveLinearSystem(
  List<List<double>> matrix,
  List<double> vector,
) {
  final n = vector.length;
  final a = [
    for (var i = 0; i < n; i++) [...matrix[i], vector[i]],
  ];
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var row = col + 1; row < n; row++) {
      if (a[row][col].abs() > a[pivot][col].abs()) pivot = row;
    }
    if (a[pivot][col].abs() < 1e-12) {
      throw ArgumentError('Regression design matrix is singular.');
    }
    final tmp = a[col];
    a[col] = a[pivot];
    a[pivot] = tmp;
    final div = a[col][col];
    for (var j = col; j <= n; j++) {
      a[col][j] /= div;
    }
    for (var row = 0; row < n; row++) {
      if (row == col) continue;
      final f = a[row][col];
      for (var j = col; j <= n; j++) {
        a[row][j] -= f * a[col][j];
      }
    }
  }
  return [for (var i = 0; i < n; i++) a[i][n]];
}

List<List<double>> _invertMatrix(List<List<double>> matrix) {
  final n = matrix.length;
  final a = [
    for (var i = 0; i < n; i++)
      [...matrix[i], for (var j = 0; j < n; j++) i == j ? 1.0 : 0.0],
  ];
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var row = col + 1; row < n; row++) {
      if (a[row][col].abs() > a[pivot][col].abs()) pivot = row;
    }
    if (a[pivot][col].abs() < 1e-12) {
      throw ArgumentError('Regression design matrix is singular.');
    }
    final tmp = a[col];
    a[col] = a[pivot];
    a[pivot] = tmp;
    final d = a[col][col];
    for (var j = 0; j < 2 * n; j++) {
      a[col][j] /= d;
    }
    for (var row = 0; row < n; row++) {
      if (row == col) continue;
      final f = a[row][col];
      for (var j = 0; j < 2 * n; j++) {
        a[row][j] -= f * a[col][j];
      }
    }
  }
  return [for (var i = 0; i < n; i++) a[i].sublist(n)];
}

const Map<St8AdfDeterministic, St8AdfCriticalValues> _adfCritical = {
  St8AdfDeterministic.none:
      St8AdfCriticalValues(one: -2.58, five: -1.95, ten: -1.62),
  St8AdfDeterministic.constant:
      St8AdfCriticalValues(one: -3.43, five: -2.86, ten: -2.57),
  St8AdfDeterministic.trend:
      St8AdfCriticalValues(one: -3.96, five: -3.41, ten: -3.12),
};

St8AdfResult st8AugmentedDickeyFuller(
  List<double> values, {
  int lags = 0,
  St8AdfDeterministic deterministic = St8AdfDeterministic.constant,
}) {
  if (values.length < 20) {
    throw ArgumentError('ADF requires at least 20 observations.');
  }
  final maxLags = math.min(12, values.length ~/ 4);
  final safeLags = lags.clamp(0, maxLags);
  final diff = st8FirstDifference(values, 1);

  final rows = <List<double>>[];
  final target = <double>[];
  final start = safeLags + 1;
  for (var t = start; t < values.length; t++) {
    final row = <double>[];
    if (deterministic != St8AdfDeterministic.none) row.add(1.0);
    if (deterministic == St8AdfDeterministic.trend) row.add((t + 1).toDouble());
    row.add(values[t - 1]);
    for (var j = 1; j <= safeLags; j++) {
      row.add(diff[t - j - 1]);
    }
    rows.add(row);
    target.add(diff[t - 1]);
  }

  final n = rows.length;
  final k = rows[0].length;
  final xtx = List.generate(k, (_) => List<double>.filled(k, 0.0));
  final xty = List<double>.filled(k, 0.0);
  for (var i = 0; i < n; i++) {
    for (var a = 0; a < k; a++) {
      xty[a] += rows[i][a] * target[i];
      for (var b = 0; b < k; b++) {
        xtx[a][b] += rows[i][a] * rows[i][b];
      }
    }
  }

  final coeffs = _solveLinearSystem(xtx, xty);
  var sse = 0.0;
  for (var i = 0; i < n; i++) {
    var pred = 0.0;
    for (var j = 0; j < k; j++) {
      pred += rows[i][j] * coeffs[j];
    }
    final err = target[i] - pred;
    sse += err * err;
  }
  final df = n - k;
  final inv = _invertMatrix(xtx);
  final sigma2 = sse / df;
  final gammaIdx = deterministic == St8AdfDeterministic.none
      ? 0
      : deterministic == St8AdfDeterministic.constant
          ? 1
          : 2;
  final se = math.sqrt(math.max(0.0, inv[gammaIdx][gammaIdx] * sigma2));
  if (!(se > 0)) {
    throw ArgumentError('ADF statistic is undefined (zero standard error).');
  }

  final stat = coeffs[gammaIdx] / se;
  final crit = _adfCritical[deterministic]!;
  final pBand = stat <= crit.one
      ? '< 0.01'
      : stat <= crit.five
          ? '0.01–0.05'
          : stat <= crit.ten
              ? '0.05–0.10'
              : '> 0.10';
  final rejected = stat < crit.five;
  final decision = rejected
      ? 'Reject unit-root null at 5% (evidence of stationarity).'
      : 'Do not reject unit-root null at 5% (consider differencing d).';

  return St8AdfResult(
    statistic: stat,
    pValueBand: pBand,
    criticalValues: crit,
    lags: safeLags,
    observations: n,
    deterministic: deterministic,
    decision: decision,
    rejected: rejected,
  );
}

List<double> _stableCoefficients(List<double> raw, int order) {
  var coeff = <double>[];
  for (var m = 1; m <= order; m++) {
    final reflection = 0.98 * _tanh(m - 1 < raw.length ? raw[m - 1] : 0.0);
    final next = List<double>.filled(m, 0.0);
    for (var j = 0; j < m - 1; j++) {
      next[j] = coeff[j] - reflection * coeff[m - j - 2];
    }
    next[m - 1] = reflection;
    coeff = next;
  }
  return coeff;
}

({double constant, List<double> ar, List<double> ma}) _unpack(
  List<double> params,
  St8ArimaConfig config,
) {
  var at = 0;
  final constant = config.includeConstant ? params[at++] : 0.0;
  final ar = _stableCoefficients(params.sublist(at, at + config.p), config.p);
  at += config.p;
  final ma = _stableCoefficients(params.sublist(at, at + config.q), config.q)
      .map((v) => -v)
      .toList();
  return (constant: constant, ar: ar, ma: ma);
}

({List<double> residuals, List<double> allResiduals, int burn}) _cssResiduals(
  List<double> values,
  double constant,
  List<double> ar,
  List<double> ma,
) {
  final e = List<double>.filled(values.length, 0.0);
  for (var t = 0; t < values.length; t++) {
    var pred = constant;
    for (var i = 1; i <= ar.length; i++) {
      pred += ar[i - 1] * (t - i >= 0 ? values[t - i] : 0.0);
    }
    for (var i = 1; i <= ma.length; i++) {
      pred += ma[i - 1] * (t - i >= 0 ? e[t - i] : 0.0);
    }
    e[t] = values[t] - pred;
  }
  final burn = math.max(ar.length, ma.length);
  return (residuals: e.sublist(burn), allResiduals: e, burn: burn);
}

double _objective(
  List<double> params,
  List<double> values,
  St8ArimaConfig config,
) {
  final model = _unpack(params, config);
  final fit = _cssResiduals(values, model.constant, model.ar, model.ma);
  final sse = fit.residuals.fold<double>(0, (s, v) => s + v * v);
  return sse.isFinite && fit.residuals.isNotEmpty ? sse : 1e300;
}

({List<double> x, double value, bool converged}) _nelderMead(
  double Function(List<double>) fn,
  List<double> start,
  List<double> steps, {
  int maxIterations = 800,
}) {
  final n = start.length;
  if (n == 0) return (x: <double>[], value: fn(<double>[]), converged: true);
  final simplex = <List<double>>[List<double>.from(start)];
  for (var i = 0; i < n; i++) {
    final p = List<double>.from(start);
    p[i] += steps[i];
    simplex.add(p);
  }
  var vals = [for (final p in simplex) fn(p)];
  var converged = false;

  for (var iter = 0; iter < maxIterations; iter++) {
    final order = [for (var i = 0; i <= n; i++) i]
      ..sort((a, b) => vals[a].compareTo(vals[b]));
    final sortedPts = [for (final i in order) simplex[i]];
    final sortedVals = [for (final i in order) vals[i]];
    for (var i = 0; i <= n; i++) {
      simplex[i] = sortedPts[i];
      vals[i] = sortedVals[i];
    }
    final spread = vals[n] - vals[0];
    var size = 0.0;
    for (var i = 1; i <= n; i++) {
      var dist2 = 0.0;
      for (var j = 0; j < n; j++) {
        final d = simplex[i][j] - simplex[0][j];
        dist2 += d * d;
      }
      size = math.max(size, math.sqrt(dist2));
    }
    if (spread < 1e-10 * (1 + vals[0].abs()) && size < 1e-5) {
      converged = true;
      break;
    }

    final centroid = List<double>.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        centroid[j] += simplex[i][j] / n;
      }
    }
    final worst = simplex[n];
    final reflected = [
      for (var i = 0; i < n; i++) centroid[i] + (centroid[i] - worst[i]),
    ];
    final fr = fn(reflected);
    if (fr < vals[0]) {
      final expanded = [
        for (var i = 0; i < n; i++)
          centroid[i] + 2 * (reflected[i] - centroid[i]),
      ];
      final fe = fn(expanded);
      if (fe < fr) {
        simplex[n] = expanded;
        vals[n] = fe;
      } else {
        simplex[n] = reflected;
        vals[n] = fr;
      }
    } else if (fr < vals[n - 1]) {
      simplex[n] = reflected;
      vals[n] = fr;
    } else {
      final contracted = [
        for (var i = 0; i < n; i++)
          centroid[i] + 0.5 * (worst[i] - centroid[i]),
      ];
      final fc = fn(contracted);
      if (fc < vals[n]) {
        simplex[n] = contracted;
        vals[n] = fc;
      } else {
        for (var i = 1; i <= n; i++) {
          simplex[i] = [
            for (var j = 0; j < n; j++)
              simplex[0][j] + 0.5 * (simplex[i][j] - simplex[0][j]),
          ];
          vals[i] = fn(simplex[i]);
        }
      }
    }
  }

  var bestIdx = 0;
  for (var i = 1; i < vals.length; i++) {
    if (vals[i] < vals[bestIdx]) bestIdx = i;
  }
  return (x: simplex[bestIdx], value: vals[bestIdx], converged: converged);
}

List<double> _impulseWeights(List<double> ar, List<double> ma, int count) {
  final psi = List<double>.filled(count, 0.0);
  psi[0] = 1.0;
  for (var j = 1; j < count; j++) {
    var value = j <= ma.length ? ma[j - 1] : 0.0;
    for (var i = 1; i <= math.min(ar.length, j); i++) {
      value += ar[i - 1] * psi[j - i];
    }
    psi[j] = value;
  }
  return psi;
}

St8ArimaFit st8FitArima(List<double> values, St8ArimaConfig config) {
  if (values.length < 20) {
    throw ArgumentError('ARIMA fitting requires at least 20 observations.');
  }
  final differenced = st8FirstDifference(values, config.d);
  final paramCount = (config.includeConstant ? 1 : 0) + config.p + config.q;
  final burn = math.max(config.p, config.q);
  if (differenced.length - burn <= paramCount + 2) {
    throw ArgumentError('Too few observations for this ARIMA order.');
  }

  final scale = math.sqrt(math.max(_variance(differenced), 1e-8));
  final start = <double>[];
  final steps = <double>[];
  if (config.includeConstant) {
    start.add(_mean(differenced));
    steps.add(math.max(scale * 0.05, 0.001));
  }
  for (var i = 0; i < config.p + config.q; i++) {
    start.add(0.0);
    steps.add(0.12);
  }

  final optimized = _nelderMead(
    (x) => _objective(x, differenced, config),
    start,
    steps,
  );
  final model = _unpack(optimized.x, config);
  final resFit =
      _cssResiduals(differenced, model.constant, model.ar, model.ma);
  final residuals = resFit.residuals;
  final sse = residuals.fold<double>(0, (s, e) => s + e * e);
  final sigma2 = sse / math.max(1, residuals.length - paramCount);
  final aic = residuals.length * math.log(math.max(sse / residuals.length, 1e-12)) +
      2 * (paramCount + 1);

  final predDiff = <double>[];
  final z = List<double>.from(differenced);
  final errors = List<double>.from(resFit.allResiduals);
  for (var h = 0; h < config.horizon; h++) {
    var pred = model.constant;
    for (var i = 1; i <= model.ar.length; i++) {
      pred += model.ar[i - 1] * (z.length - i >= 0 ? z[z.length - i] : 0.0);
    }
    for (var i = 1; i <= model.ma.length; i++) {
      pred += model.ma[i - 1] *
          (errors.length - i >= 0 ? errors[errors.length - i] : 0.0);
    }
    predDiff.add(pred);
    z.add(pred);
    errors.add(0.0);
  }

  final diffLevels = <List<double>>[List<double>.from(values)];
  for (var level = 1; level <= config.d; level++) {
    diffLevels.add(st8FirstDifference(diffLevels[level - 1], 1));
  }
  final forecasts = <double>[];
  for (final df in predDiff) {
    var val = df;
    for (var level = config.d - 1; level >= 0; level--) {
      val = diffLevels[level].last + val;
      diffLevels[level].add(val);
    }
    forecasts.add(val);
  }

  var weights = _impulseWeights(model.ar, model.ma, config.horizon);
  for (var level = 0; level < config.d; level++) {
    final integrated = List<double>.filled(weights.length, 0.0);
    var running = 0.0;
    for (var i = 0; i < weights.length; i++) {
      running += weights[i];
      integrated[i] = running;
    }
    weights = integrated;
  }

  final zCrit =
      config.interval == 80 ? 1.2815515655446004 : 1.959963984540054;
  final points = <St8ForecastPoint>[];
  var cumW2 = 0.0;
  for (var i = 0; i < forecasts.length; i++) {
    cumW2 += weights[i] * weights[i];
    final se = math.sqrt(sigma2 * cumW2);
    points.add(
      St8ForecastPoint(
        step: i + 1,
        value: forecasts[i],
        lower: forecasts[i] - zCrit * se,
        upper: forecasts[i] + zCrit * se,
        standardError: se,
      ),
    );
  }

  final warnings = <String>[];
  if (!optimized.converged) {
    warnings.add('Optimizer reached iteration limit; treat estimates cautiously.');
  }
  if (config.d > 0 && config.includeConstant) {
    warnings.add('The constant acts as a drift term in the differenced model.');
  }

  return St8ArimaFit(
    config: config,
    constant: model.constant,
    ar: model.ar,
    ma: model.ma,
    residuals: residuals,
    sigma2: sigma2,
    sse: sse,
    aic: aic,
    observationsUsed: residuals.length,
    forecasts: points,
    converged: optimized.converged,
    warnings: warnings,
  );
}

String st8Fmt(double? v, [int digits = 2]) {
  if (v == null || !v.isFinite) return '—';
  return v.toStringAsFixed(digits);
}
