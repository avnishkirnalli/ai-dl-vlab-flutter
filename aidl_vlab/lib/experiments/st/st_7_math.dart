import 'dart:math' as math;

/// Specification of one 2-level factor (low = -1, high = +1).
class St7FactorSpec {
  final String name;
  final double low;
  final double high;

  const St7FactorSpec({
    required this.name,
    required this.low,
    required this.high,
  });

  St7FactorSpec copyWith({double? low, double? high}) => St7FactorSpec(
        name: name,
        low: low ?? this.low,
        high: high ?? this.high,
      );
}

/// Configuration for a balanced 2^k full-factorial experiment.
class St7DesignConfig {
  final List<St7FactorSpec> factors;
  final int replicates;
  final double noiseSd;
  final int seed;
  final double intercept;
  final Map<String, double> effects;

  const St7DesignConfig({
    required this.factors,
    required this.replicates,
    required this.noiseSd,
    required this.seed,
    required this.intercept,
    required this.effects,
  });
}

/// One randomized experimental run.
class St7DesignRun {
  final int run;
  final String combination;
  final Map<String, int> levels; // -1 or +1
  final int replicate;
  final double response;

  const St7DesignRun({
    required this.run,
    required this.combination,
    required this.levels,
    required this.replicate,
    required this.response,
  });
}

/// One 1-df row in the factorial ANOVA table.
class St7EffectResult {
  final String term;
  final double effect;
  final double contrast;
  final double sumSquares;
  final int df;
  final double meanSquare;
  final double? fStatistic;
  final double? pValue;

  const St7EffectResult({
    required this.term,
    required this.effect,
    required this.contrast,
    required this.sumSquares,
    required this.df,
    required this.meanSquare,
    required this.fStatistic,
    required this.pValue,
  });
}

/// Full ANOVA decomposition for a balanced replicated 2^k factorial design.
class St7AnovaResult {
  final List<St7EffectResult> rows;
  final double errorSS;
  final int errorDf;
  final double? errorMS;
  final double totalSS;
  final int totalDf;
  final double modelSS;
  final int modelDf;
  final double grandMean;
  final bool canTest;
  final String message;

  const St7AnovaResult({
    required this.rows,
    required this.errorSS,
    required this.errorDf,
    required this.errorMS,
    required this.totalSS,
    required this.totalDf,
    required this.modelSS,
    required this.modelDf,
    required this.grandMean,
    required this.canTest,
    required this.message,
  });
}

/// Summary row for a factor's main-effects plot.
class St7MainEffectRow {
  final String factor;
  final double low;
  final double high;
  final double effect;

  const St7MainEffectRow({
    required this.factor,
    required this.low,
    required this.high,
    required this.effect,
  });
}

/// Summary row for one level of the secondary factor in an interaction plot.
class St7InteractionRow {
  final int levelB; // -1 or +1
  final double low;
  final double high;

  const St7InteractionRow({
    required this.levelB,
    required this.low,
    required this.high,
  });
}

const List<St7FactorSpec> st7InitialFactors = [
  St7FactorSpec(name: 'A', low: 20, high: 40),
  St7FactorSpec(name: 'B', low: 1, high: 3),
  St7FactorSpec(name: 'C', low: 10, high: 30),
  St7FactorSpec(name: 'D', low: 5, high: 15),
];

Map<String, double> st7DefaultEffects(List<String> names) {
  final terms = st7FactorialTerms(names);
  const defaults = <String, double>{'A': 8, 'B': -4, 'AB': 6};
  return {for (final t in terms) t: defaults[t] ?? 0};
}

List<String> st7FactorialTerms(List<String> names) {
  final out = <String>[];
  final total = 1 << names.length;
  for (var mask = 1; mask < total; mask++) {
    final buf = StringBuffer();
    for (var i = 0; i < names.length; i++) {
      if ((mask & (1 << i)) != 0) buf.write(names[i]);
    }
    out.add(buf.toString());
  }
  out.sort((a, b) {
    final lenCmp = a.length.compareTo(b.length);
    return lenCmp != 0 ? lenCmp : a.compareTo(b);
  });
  return out;
}

/// Mulberry32 PRNG matching `design.ts` exactly.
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

int _imul32(int a, int b) {
  final aHi = (a >> 16) & 0xFFFF;
  final aLo = a & 0xFFFF;
  final bHi = (b >> 16) & 0xFFFF;
  final bLo = b & 0xFFFF;
  return (((aLo * bLo) + (((aHi * bLo + aLo * bHi) & 0xFFFF) << 16))) &
      0xFFFFFFFF;
}

double Function() _normalGenerator(double Function() random) {
  double? spare;
  return () {
    if (spare != null) {
      final value = spare!;
      spare = null;
      return value;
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

List<St7DesignRun> st7GenerateFactorialDesign(St7DesignConfig config) {
  final k = config.factors.length;
  if (k < 2 || k > 4) {
    throw ArgumentError('A full factorial design requires 2 to 4 factors.');
  }
  if (config.replicates < 1 || config.replicates > 30) {
    throw ArgumentError('Replicates must be an integer from 1 to 30.');
  }
  if (!config.noiseSd.isFinite || config.noiseSd < 0) {
    throw ArgumentError('Noise standard deviation must be non-negative.');
  }
  if (!config.intercept.isFinite) {
    throw ArgumentError('Baseline response must be finite.');
  }
  final names = config.factors.map((f) => f.name).toList();
  for (final f in config.factors) {
    if (!f.low.isFinite || !f.high.isFinite || f.low >= f.high) {
      throw ArgumentError('Factor ${f.name}: high level must exceed low level.');
    }
  }
  final terms = st7FactorialTerms(names);

  final random = _mulberry32(config.seed);
  final normal = _normalGenerator(random);
  final rawRuns = <St7DesignRun>[];
  final combinations = 1 << k;

  for (var mask = 0; mask < combinations; mask++) {
    final levels = <String, int>{};
    for (var i = 0; i < k; i++) {
      levels[config.factors[i].name] = (mask & (1 << i)) != 0 ? 1 : -1;
    }

    var meanResponse = config.intercept;
    for (final term in terms) {
      var product = 1;
      for (var i = 0; i < term.length; i++) {
        product *= levels[term[i]]!;
      }
      meanResponse += ((config.effects[term] ?? 0) / 2.0) * product;
    }

    final comboLabel =
        names.map((n) => '$n${levels[n]! > 0 ? "+" : "−"}').join(' ');

    for (var rep = 1; rep <= config.replicates; rep++) {
      rawRuns.add(
        St7DesignRun(
          run: 0,
          combination: comboLabel,
          levels: Map<String, int>.unmodifiable(levels),
          replicate: rep,
          response: meanResponse + config.noiseSd * normal(),
        ),
      );
    }
  }

  // Fisher-Yates shuffle to randomize run order.
  for (var i = rawRuns.length - 1; i > 0; i--) {
    final j = (random() * (i + 1)).floor();
    final tmp = rawRuns[i];
    rawRuns[i] = rawRuns[j];
    rawRuns[j] = tmp;
  }

  return [
    for (var i = 0; i < rawRuns.length; i++)
      St7DesignRun(
        run: i + 1,
        combination: rawRuns[i].combination,
        levels: rawRuns[i].levels,
        replicate: rawRuns[i].replicate,
        response: rawRuns[i].response,
      ),
  ];
}

double _logGamma(double z) {
  const p = [
    676.5203681218851,
    -1259.1392167224028,
    771.3234287776531,
    -176.6150291621406,
    12.507343278686905,
    -0.13857109526572012,
    9.984369578019572e-6,
    1.5056327351493116e-7,
  ];
  if (z < 0.5) {
    return math.log(math.pi) -
        math.log(math.sin(math.pi * z)) -
        _logGamma(1 - z);
  }
  final z1 = z - 1;
  var x = 0.9999999999998099;
  for (var i = 0; i < p.length; i++) {
    x += p[i] / (z1 + i + 1);
  }
  final t = z1 + p.length - 0.5;
  return 0.5 * math.log(2 * math.pi) + (z1 + 0.5) * math.log(t) - t + math.log(x);
}

double _betaFraction(double a, double b, double x) {
  const maxIter = 200;
  const eps = 3e-14;
  const fpmin = 1e-300;
  final qab = a + b;
  final qap = a + 1;
  final qam = a - 1;
  var c = 1.0;
  var d = 1 - qab * x / qap;
  if (d.abs() < fpmin) d = fpmin;
  d = 1 / d;
  var h = d;
  for (var m = 1; m <= maxIter; m++) {
    final m2 = 2 * m;
    var aa = m * (b - m) * x / ((qam + m2) * (a + m2));
    d = 1 + aa * d;
    if (d.abs() < fpmin) d = fpmin;
    c = 1 + aa / c;
    if (c.abs() < fpmin) c = fpmin;
    d = 1 / d;
    h *= d * c;
    aa = -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2));
    d = 1 + aa * d;
    if (d.abs() < fpmin) d = fpmin;
    c = 1 + aa / c;
    if (c.abs() < fpmin) c = fpmin;
    d = 1 / d;
    final del = d * c;
    h *= del;
    if ((del - 1).abs() < eps) break;
  }
  return h;
}

double _regularizedBeta(double x, double a, double b) {
  if (x <= 0) return 0;
  if (x >= 1) return 1;
  final bt = math.exp(
    _logGamma(a + b) -
        _logGamma(a) -
        _logGamma(b) +
        a * math.log(x) +
        b * math.log(1 - x),
  );
  if (x < (a + 1) / (a + b + 2)) {
    return bt * _betaFraction(a, b, x) / a;
  }
  return 1 - bt * _betaFraction(b, a, 1 - x) / b;
}

/// Upper-tail survival probability P(F_{df1, df2} >= f).
double st7FSurvivalProbability(double f, double df1, double df2) {
  if (f < 0 || df1 <= 0 || df2 <= 0 || !f.isFinite || !df1.isFinite || !df2.isFinite) {
    return double.nan;
  }
  if (f == 0) return 1;
  final x = df2 / (df2 + df1 * f);
  return _regularizedBeta(x, df2 / 2.0, df1 / 2.0).clamp(0.0, 1.0);
}

St7AnovaResult st7AnalyzeFactorial(
  List<St7DesignRun> runs,
  List<String> factorNames,
  int replicates,
) {
  final k = factorNames.length;
  final nComb = 1 << k;
  if (runs.length != nComb * replicates) {
    throw ArgumentError('The dataset is not a balanced full-factorial design.');
  }

  final byCell = <String, List<double>>{};
  for (final run in runs) {
    final key = factorNames.map((n) => run.levels[n]! > 0 ? '+' : '-').join();
    byCell.putIfAbsent(key, () => <double>[]).add(run.response);
  }

  final totalN = runs.length;
  final grandMean =
      runs.fold<double>(0, (s, r) => s + r.response) / totalN;
  final totalSS = runs.fold<double>(
    0,
    (s, r) => s + math.pow(r.response - grandMean, 2).toDouble(),
  );

  var errorSS = 0.0;
  final cellMeans = <String, double>{};
  byCell.forEach((key, values) {
    final mean = values.fold<double>(0, (a, b) => a + b) / values.length;
    cellMeans[key] = mean;
    errorSS += values.fold<double>(
      0,
      (s, v) => s + math.pow(v - mean, 2).toDouble(),
    );
  });

  final errorDf = nComb * (replicates - 1);
  final errorMS = errorDf > 0 ? errorSS / errorDf : null;
  final terms = st7FactorialTerms(factorNames);

  final rows = <St7EffectResult>[];
  for (final term in terms) {
    var contrast = 0.0;
    cellMeans.forEach((key, mean) {
      var sign = 1;
      for (var i = 0; i < term.length; i++) {
        final idx = factorNames.indexOf(term[i]);
        sign *= key[idx] == '+' ? 1 : -1;
      }
      contrast += sign * mean;
    });
    final ss = (contrast * contrast * replicates) / nComb;
    final effect = (2 * contrast) / nComb;
    const df = 1;
    final f = (errorMS != null && errorMS > 0) ? ss / errorMS : null;
    final p = f != null ? st7FSurvivalProbability(f, df.toDouble(), errorDf.toDouble()) : null;
    rows.add(
      St7EffectResult(
        term: term,
        effect: effect,
        contrast: contrast,
        sumSquares: ss,
        df: df,
        meanSquare: ss,
        fStatistic: f,
        pValue: p,
      ),
    );
  }

  final modelSS = rows.fold<double>(0, (s, r) => s + r.sumSquares);
  final modelDf = terms.length;
  final canTest = errorDf > 0 && errorMS != null && errorMS > 0;
  final message = errorDf == 0
      ? 'ANOVA F-tests and p-values are unavailable: 1 replicate leaves no pure-error df. Add replicates.'
      : errorMS == 0
          ? 'The estimated pure error is zero. F-statistics are undefined; increase noise SD.'
          : 'F-tests compare each factorial effect with replicated within-combination pure error.';

  return St7AnovaResult(
    rows: rows,
    errorSS: errorSS,
    errorDf: errorDf,
    errorMS: errorMS,
    totalSS: totalSS,
    totalDf: totalN - 1,
    modelSS: modelSS,
    modelDf: modelDf,
    grandMean: grandMean,
    canTest: canTest,
    message: message,
  );
}

List<St7MainEffectRow> st7AggregateMainEffects(
  List<St7DesignRun> runs,
  List<String> factorNames,
) {
  return [
    for (final factor in factorNames)
      () {
        final lowRows = runs.where((r) => r.levels[factor] == -1).toList();
        final highRows = runs.where((r) => r.levels[factor] == 1).toList();
        final low =
            lowRows.fold<double>(0, (s, r) => s + r.response) / lowRows.length;
        final high =
            highRows.fold<double>(0, (s, r) => s + r.response) / highRows.length;
        return St7MainEffectRow(
          factor: factor,
          low: low,
          high: high,
          effect: high - low,
        );
      }(),
  ];
}

List<St7InteractionRow> st7AggregateInteraction(
  List<St7DesignRun> runs,
  String factorA,
  String factorB,
) {
  return [
    for (final levelB in const [-1, 1])
      () {
        final rows = runs.where((r) => r.levels[factorB] == levelB).toList();
        final lowRows = rows.where((r) => r.levels[factorA] == -1).toList();
        final highRows = rows.where((r) => r.levels[factorA] == 1).toList();
        final low =
            lowRows.fold<double>(0, (s, r) => s + r.response) / lowRows.length;
        final high =
            highRows.fold<double>(0, (s, r) => s + r.response) / highRows.length;
        return St7InteractionRow(levelB: levelB, low: low, high: high);
      }(),
  ];
}

String st7Fmt(double? v, [int digits = 3]) {
  if (v == null || !v.isFinite) return '—';
  return v.toStringAsFixed(digits);
}
