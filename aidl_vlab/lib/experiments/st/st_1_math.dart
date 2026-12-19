import 'dart:math' as math;

/// Typographic minus sign matching the Next.js reference simulator.
const String st1Minus = '\u2212';

/// Supported probability distributions in ST-1.
enum DistributionId { normal, binomial, poisson, exponential }

/// Canonical display order for the distribution picker.
const List<DistributionId> distributionOrder = [
  DistributionId.normal,
  DistributionId.binomial,
  DistributionId.poisson,
  DistributionId.exponential,
];

/// Parameter slider definition for a distribution.
class SliderDef {
  final String key;
  final String label;
  final String hint;
  final double Function(Map<String, double> values) min;
  final double Function(Map<String, double> values) max;
  final double step;

  const SliderDef({
    required this.key,
    required this.label,
    required this.hint,
    required this.min,
    required this.max,
    required this.step,
  });
}

/// Formatted row in the ST-1 Calculation breakdown table.
class St1TableRow {
  final String label;
  final String value;
  final bool highlight;

  const St1TableRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });
}

/// Plot specification for either a continuous PDF curve or a discrete PMF bar chart.
sealed class St1PlotSpec {
  final double mean;
  final String xLabel;
  final String yLabel;

  const St1PlotSpec({
    required this.mean,
    required this.xLabel,
    required this.yLabel,
  });
}

class St1CurvePlotSpec extends St1PlotSpec {
  final double xMin;
  final double xMax;
  final double Function(double x) density;
  final double yPeak;
  final double shadeFrom;
  final double shadeTo;

  const St1CurvePlotSpec({
    required this.xMin,
    required this.xMax,
    required this.density,
    required this.yPeak,
    required this.shadeFrom,
    required this.shadeTo,
    required super.mean,
    required super.xLabel,
    required super.yLabel,
  });
}

class St1BarPlotSpec extends St1PlotSpec {
  final List<({int x, double y})> bars;
  final int highlight;

  const St1BarPlotSpec({
    required this.bars,
    required this.highlight,
    required super.mean,
    required super.xLabel,
    required super.yLabel,
  });
}

/// Complete computed output for a distribution and parameter values.
class St1BuildResult {
  final St1PlotSpec plot;
  final List<St1TableRow> rows;
  final double result;
  final double mean;
  final double variance;
  final String summaryLabel;

  const St1BuildResult({
    required this.plot,
    required this.rows,
    required this.result,
    required this.mean,
    required this.variance,
    required this.summaryLabel,
  });
}

/// Configuration and math rules for a single probability distribution.
class DistributionConfig {
  final DistributionId id;
  final String optionLabel;
  final String name;
  final String description;
  final Map<String, double> defaults;
  final List<SliderDef> sliders;
  final Map<String, double> Function(Map<String, double> next, String changedKey)
      normalize;
  final St1BuildResult Function(Map<String, double> values) build;

  const DistributionConfig({
    required this.id,
    required this.optionLabel,
    required this.name,
    required this.description,
    required this.defaults,
    required this.sliders,
    required this.normalize,
    required this.build,
  });
}

// ── Core Probability Math ──────────────────────────────────────────────────

/// Error function using Abramowitz & Stegun 7.1.26 approximation.
double erf(double x) {
  final sign = x < 0 ? -1.0 : 1.0;
  final ax = x.abs();
  const p = 0.3275911;
  const a1 = 0.254829592;
  const a2 = -0.284496736;
  const a3 = 1.421413741;
  const a4 = -1.453152027;
  const a5 = 1.061405429;
  final t = 1.0 / (1.0 + p * ax);
  final poly = ((((a5 * t + a4) * t + a3) * t + a2) * t + a1) * t;
  return sign * (1.0 - poly * math.exp(-ax * ax));
}

double normalPdf(double x, double mu, double sigma) {
  if (sigma <= 0 || !sigma.isFinite || !x.isFinite || !mu.isFinite) {
    return 0.0;
  }
  final z = x - mu;
  return math.exp(-(z * z) / (2.0 * sigma * sigma)) /
      (sigma * math.sqrt(2.0 * math.pi));
}

double normalCdf(double x, double mu, double sigma) {
  if (sigma <= 0) {
    return x < mu ? 0.0 : 1.0;
  }
  return 0.5 * (1.0 + erf((x - mu) / (sigma * math.sqrt2)));
}

/// Binomial coefficient C(n, k), computed multiplicatively.
int choose(int n, int k) {
  if (k < 0 || k > n) return 0;
  final kk = math.min(k, n - k);
  var result = 1.0;
  for (var i = 0; i < kk; i++) {
    result = (result * (n - i)) / (i + 1);
  }
  return result.round();
}

double binomialPmf(int k, int n, double p) {
  if (k < 0 || k > n || n < 0) return 0.0;
  final clampedP = clampDouble(p, 0.0, 1.0);
  if (clampedP == 0.0) return k == 0 ? 1.0 : 0.0;
  if (clampedP == 1.0) return k == n ? 1.0 : 0.0;
  return choose(n, k) *
      math.pow(clampedP, k).toDouble() *
      math.pow(1.0 - clampedP, n - k).toDouble();
}

double logFactorial(int k) {
  if (k <= 1) return 0.0;
  var s = 0.0;
  for (var i = 2; i <= k; i++) {
    s += math.log(i);
  }
  return s;
}

double poissonPmf(int k, double lambda) {
  if (k < 0) return 0.0;
  if (lambda <= 0.0) return k == 0 ? 1.0 : 0.0;
  return math.exp(-lambda + k * math.log(lambda) - logFactorial(k));
}

double exponentialPdf(double x, double lambda) {
  if (lambda <= 0.0 || x < 0.0) return 0.0;
  return lambda * math.exp(-lambda * x);
}

double exponentialCdf(double x, double lambda) {
  if (lambda <= 0.0 || x < 0.0) return 0.0;
  return 1.0 - math.exp(-lambda * x);
}

// ── Number & Formatting Helpers ────────────────────────────────────────────

double clampDouble(double x, double min, double max) {
  if (x < min) return min;
  if (x > max) return max;
  return x;
}

int decimalsOf(double step) {
  var s = step.toString();
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  final i = s.indexOf('.');
  return i == -1 ? 0 : s.length - i - 1;
}

double roundTo(double x, int decimals) {
  final f = math.pow(10, decimals).toDouble();
  return (x * f).round() / f;
}

String _withMinus(String s) {
  return s.startsWith('-') ? '$st1Minus${s.substring(1)}' : s;
}

String formatNumber(double x, [int maxDecimals = 4]) {
  if (!x.isFinite) return '—';
  var r = roundTo(x, maxDecimals);
  if (r == 0.0) r = 0.0; // Normalize -0.0 to +0.0
  var s = r.toStringAsFixed(maxDecimals);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return _withMinus(s);
}

String formatFixed(double x, int decimals) {
  if (!x.isFinite) return '—';
  var r = roundTo(x, decimals);
  if (r == 0.0) r = 0.0; // Normalize -0.0 to +0.0
  return _withMinus(r.toStringAsFixed(decimals));
}

String formatInteger(num n) {
  final rounded = n.round();
  final negative = rounded < 0;
  final digits = rounded.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buf.write(',');
    }
    buf.write(digits[i]);
  }
  final formatted = buf.toString();
  return negative ? '$st1Minus$formatted' : formatted;
}

String formatProbability(double p) {
  return '${formatFixed(p, 4)} (${formatFixed(p * 100, 2)}%)';
}

String _toSup(String text) {
  const map = {
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
    '-': '⁻',
    st1Minus: '⁻',
    '+': '⁺',
    'k': 'ᵏ',
    'n': 'ⁿ',
    'x': 'ˣ',
  };
  final buf = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final mapped = map[text[i]];
    if (mapped == null) {
      return text.startsWith('(') && text.endsWith(')') ? '^$text' : '^($text)';
    }
    buf.write(mapped);
  }
  return buf.toString();
}

// ── Dynamic Bound Helpers ──────────────────────────────────────────────────

int poissonKMax(double lambda) =>
    math.max(10, (lambda + 5.0 * math.sqrt(lambda) + 2.0).ceil());

int exponentialXMax(double lambda) => (6.0 / lambda).ceil();

// ── Distribution Configurations ────────────────────────────────────────────

double _val(Map<String, double> values, String key) => values[key] ?? 0.0;

final DistributionConfig _normalConfig = DistributionConfig(
  id: DistributionId.normal,
  optionLabel: 'Normal',
  name: 'Normal distribution',
  description: 'A bell curve, like the heights of adults in a city.',
  defaults: const {'mu': 0.0, 'sigma': 1.0, 'a': -1.0, 'b': 1.0},
  sliders: [
    SliderDef(
      key: 'mu',
      label: 'Centre (μ)',
      hint: 'Moves the bell left or right',
      min: (_) => -5.0,
      max: (_) => 5.0,
      step: 0.1,
    ),
    SliderDef(
      key: 'sigma',
      label: 'Spread (σ)',
      hint: 'Bigger makes the bell wider and shorter',
      min: (_) => 0.2,
      max: (_) => 3.0,
      step: 0.1,
    ),
    SliderDef(
      key: 'a',
      label: 'Interval start (a)',
      hint: 'Left edge of the shaded area',
      min: (_) => -8.0,
      max: (_) => 8.0,
      step: 0.1,
    ),
    SliderDef(
      key: 'b',
      label: 'Interval end (b)',
      hint: 'Right edge of the shaded area',
      min: (_) => -8.0,
      max: (_) => 8.0,
      step: 0.1,
    ),
  ],
  normalize: (next, changedKey) {
    final out = Map<String, double>.from(next);
    final mu = clampDouble(_val(out, 'mu'), -5.0, 5.0);
    final sigma = clampDouble(_val(out, 'sigma'), 0.2, 3.0);
    var a = clampDouble(_val(out, 'a'), -8.0, 8.0);
    var b = clampDouble(_val(out, 'b'), -8.0, 8.0);
    if (changedKey == 'a' && a > b) {
      b = a;
    } else if (changedKey == 'b' && b < a) {
      a = b;
    } else if (a > b) {
      b = a;
    }
    out['mu'] = mu;
    out['sigma'] = sigma;
    out['a'] = a;
    out['b'] = b;
    return out;
  },
  build: (values) {
    final mu = _val(values, 'mu');
    final sigma = clampDouble(_val(values, 'sigma'), 0.2, 3.0);
    final a = _val(values, 'a');
    final b = _val(values, 'b');
    final fa = normalCdf(a, mu, sigma);
    final fb = normalCdf(b, mu, sigma);
    final result = (fb - fa).clamp(0.0, 1.0);
    final variance = sigma * sigma;
    return St1BuildResult(
      plot: St1CurvePlotSpec(
        xMin: -10.0,
        xMax: 10.0,
        density: (x) => normalPdf(x, mu, sigma),
        yPeak: normalPdf(mu, mu, sigma),
        shadeFrom: a,
        shadeTo: b,
        mean: mu,
        xLabel: 'x',
        yLabel: 'Density f(x)',
      ),
      rows: [
        const St1TableRow(
          label: 'Formula',
          value: 'P(a < X ≤ b) = F(b) $st1Minus F(a)',
        ),
        St1TableRow(
          label: 'With your numbers',
          value: 'F(${formatNumber(b)}) $st1Minus F(${formatNumber(a)})',
        ),
        St1TableRow(label: 'F(b)', value: formatFixed(fb, 4)),
        St1TableRow(label: 'F(a)', value: formatFixed(fa, 4)),
        St1TableRow(
          label: 'Result',
          value:
              '${formatFixed(fb, 4)} $st1Minus ${formatFixed(fa, 4)} = ${formatProbability(result)}',
          highlight: true,
        ),
        St1TableRow(label: 'Mean (μ)', value: formatNumber(mu)),
        St1TableRow(label: 'Variance (σ²)', value: formatNumber(variance)),
      ],
      result: result,
      mean: mu,
      variance: variance,
      summaryLabel: 'P(${formatNumber(a)} < X ≤ ${formatNumber(b)})',
    );
  },
);

final DistributionConfig _binomialConfig = DistributionConfig(
  id: DistributionId.binomial,
  optionLabel: 'Binomial',
  name: 'Binomial distribution',
  description: 'The number of heads when you flip n coins.',
  defaults: const {'n': 10.0, 'p': 0.5, 'k': 5.0},
  sliders: [
    SliderDef(
      key: 'n',
      label: 'Coins flipped (n)',
      hint: 'How many independent trials',
      min: (_) => 1.0,
      max: (_) => 50.0,
      step: 1.0,
    ),
    SliderDef(
      key: 'p',
      label: 'Chance of heads (p)',
      hint: 'Chance of success on each flip',
      min: (_) => 0.0,
      max: (_) => 1.0,
      step: 0.05,
    ),
    SliderDef(
      key: 'k',
      label: 'Heads wanted (k)',
      hint: 'The bar we calculate',
      min: (_) => 0.0,
      max: (vals) => clampDouble(_val(vals, 'n').roundToDouble(), 1.0, 50.0),
      step: 1.0,
    ),
  ],
  normalize: (next, changedKey) {
    final out = Map<String, double>.from(next);
    final n = clampDouble(_val(out, 'n').roundToDouble(), 1.0, 50.0);
    final p = clampDouble(_val(out, 'p'), 0.0, 1.0);
    final k = clampDouble(_val(out, 'k').roundToDouble(), 0.0, n);
    out['n'] = n;
    out['p'] = p;
    out['k'] = k;
    return out;
  },
  build: (values) {
    final n = clampDouble(_val(values, 'n').roundToDouble(), 1.0, 50.0).round();
    final p = clampDouble(_val(values, 'p'), 0.0, 1.0);
    final k = clampDouble(_val(values, 'k').roundToDouble(), 0.0, n.toDouble())
        .round();
    final q = roundTo(1.0 - p, 2);
    final c = choose(n, k);
    final result = binomialPmf(k, n, p);
    final mean = n * p;
    final variance = n * p * (1.0 - p);
    final bars = [
      for (var i = 0; i <= n; i++) (x: i, y: binomialPmf(i, n, p)),
    ];
    return St1BuildResult(
      plot: St1BarPlotSpec(
        bars: bars,
        highlight: k,
        mean: mean,
        xLabel: 'Number of heads',
        yLabel: 'P(X = k)',
      ),
      rows: [
        const St1TableRow(
          label: 'Formula',
          value: 'P(X=k) = C(n,k) pᵏ (1${st1Minus}p)ⁿ⁻ᵏ',
        ),
        St1TableRow(
          label: 'With your numbers',
          value:
              'C($n,$k) × ${formatNumber(p)}${_toSup('$k')} × ${formatNumber(q)}${_toSup('${n - k}')}, where C($n,$k) = ${formatInteger(c)}',
        ),
        St1TableRow(
          label: 'Result',
          value: formatProbability(result),
          highlight: true,
        ),
        St1TableRow(label: 'Mean (np)', value: formatNumber(mean)),
        St1TableRow(
          label: 'Variance (np(1${st1Minus}p))',
          value: formatNumber(variance),
        ),
      ],
      result: result,
      mean: mean,
      variance: variance,
      summaryLabel: 'P(X = $k)',
    );
  },
);

final DistributionConfig _poissonConfig = DistributionConfig(
  id: DistributionId.poisson,
  optionLabel: 'Poisson',
  name: 'Poisson distribution',
  description: 'How many calls reach a help desk in one hour.',
  defaults: const {'lambda': 3.0, 'k': 2.0},
  sliders: [
    SliderDef(
      key: 'lambda',
      label: 'Average count (λ)',
      hint: 'Typical number of events per interval',
      min: (_) => 0.5,
      max: (_) => 15.0,
      step: 0.5,
    ),
    SliderDef(
      key: 'k',
      label: 'Count wanted (k)',
      hint: 'The bar we calculate',
      min: (_) => 0.0,
      max: (vals) => poissonKMax(clampDouble(_val(vals, 'lambda'), 0.5, 15.0))
          .toDouble(),
      step: 1.0,
    ),
  ],
  normalize: (next, changedKey) {
    final out = Map<String, double>.from(next);
    final lambda = clampDouble(_val(out, 'lambda'), 0.5, 15.0);
    final maxK = poissonKMax(lambda).toDouble();
    final k = clampDouble(_val(out, 'k').roundToDouble(), 0.0, maxK);
    out['lambda'] = lambda;
    out['k'] = k;
    return out;
  },
  build: (values) {
    final lambda = clampDouble(_val(values, 'lambda'), 0.5, 15.0);
    final maxK = poissonKMax(lambda);
    final k =
        clampDouble(_val(values, 'k').roundToDouble(), 0.0, maxK.toDouble())
            .round();
    final result = poissonPmf(k, lambda);
    final bars = [
      for (var i = 0; i <= maxK; i++) (x: i, y: poissonPmf(i, lambda)),
    ];
    final lStr = formatNumber(lambda);
    return St1BuildResult(
      plot: St1BarPlotSpec(
        bars: bars,
        highlight: k,
        mean: lambda,
        xLabel: 'Number of events',
        yLabel: 'P(X = k)',
      ),
      rows: [
        const St1TableRow(
          label: 'Formula',
          value: 'P(X=k) = e^($st1Minus\u03BB) λᵏ / k!',
        ),
        St1TableRow(
          label: 'With your numbers',
          value: 'e${_toSup('$st1Minus$lStr')} × $lStr${_toSup('$k')} / $k!',
        ),
        St1TableRow(
          label: 'Result',
          value: formatProbability(result),
          highlight: true,
        ),
        St1TableRow(label: 'Mean (λ)', value: lStr),
        St1TableRow(label: 'Variance (λ)', value: lStr),
      ],
      result: result,
      mean: lambda,
      variance: lambda,
      summaryLabel: 'P(X = $k)',
    );
  },
);

final DistributionConfig _exponentialConfig = DistributionConfig(
  id: DistributionId.exponential,
  optionLabel: 'Exponential',
  name: 'Exponential distribution',
  description: 'How long you wait for the next call.',
  defaults: const {'lambda': 0.5, 'x': 2.0},
  sliders: [
    SliderDef(
      key: 'lambda',
      label: 'Rate (λ)',
      hint: 'Events per unit of time; bigger means shorter waits',
      min: (_) => 0.1,
      max: (_) => 3.0,
      step: 0.1,
    ),
    SliderDef(
      key: 'x',
      label: 'Waiting time (x)',
      hint: 'Shaded area is the chance of waiting longer than x',
      min: (_) => 0.0,
      max: (vals) =>
          exponentialXMax(clampDouble(_val(vals, 'lambda'), 0.1, 3.0))
              .toDouble(),
      step: 0.1,
    ),
  ],
  normalize: (next, changedKey) {
    final out = Map<String, double>.from(next);
    final lambda = clampDouble(_val(out, 'lambda'), 0.1, 3.0);
    final xMax = exponentialXMax(lambda).toDouble();
    final x = clampDouble(_val(out, 'x'), 0.0, xMax);
    out['lambda'] = lambda;
    out['x'] = x;
    return out;
  },
  build: (values) {
    final lambda = clampDouble(_val(values, 'lambda'), 0.1, 3.0);
    final xMax = exponentialXMax(lambda).toDouble();
    final x = clampDouble(_val(values, 'x'), 0.0, xMax);
    final result = 1.0 - exponentialCdf(x, lambda);
    final product = roundTo(lambda * x, 4);
    final lStr = formatNumber(lambda);
    final mean = 1.0 / lambda;
    final variance = 1.0 / (lambda * lambda);
    final prodStr = product == 0.0 ? '0' : '$st1Minus${formatNumber(product)}';
    return St1BuildResult(
      plot: St1CurvePlotSpec(
        xMin: 0.0,
        xMax: xMax,
        density: (t) => exponentialPdf(t, lambda),
        yPeak: lambda,
        shadeFrom: x,
        shadeTo: xMax,
        mean: mean,
        xLabel: 'Waiting time x',
        yLabel: 'Density f(x)',
      ),
      rows: [
        const St1TableRow(
          label: 'Formula',
          value: 'P(X > x) = e^($st1Minus\u03BBx)',
        ),
        St1TableRow(
          label: 'With your numbers',
          value:
              'e${_toSup('($st1Minus$lStr × ${formatNumber(x)})')} = e${_toSup(prodStr)}',
        ),
        St1TableRow(
          label: 'Result',
          value: formatProbability(result),
          highlight: true,
        ),
        St1TableRow(label: 'Mean (1/λ)', value: formatNumber(mean)),
        St1TableRow(label: 'Variance (1/λ²)', value: formatNumber(variance)),
      ],
      result: result,
      mean: mean,
      variance: variance,
      summaryLabel: 'P(X > ${formatNumber(x)})',
    );
  },
);

/// Registry of all ST-1 distributions keyed by [DistributionId].
final Map<DistributionId, DistributionConfig> st1Distributions = {
  DistributionId.normal: _normalConfig,
  DistributionId.binomial: _binomialConfig,
  DistributionId.poisson: _poissonConfig,
  DistributionId.exponential: _exponentialConfig,
};
