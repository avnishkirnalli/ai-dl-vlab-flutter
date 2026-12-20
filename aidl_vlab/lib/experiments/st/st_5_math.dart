import 'dart:math' as math;

/// Pure math for ST-5: Bayesian Inference Simulator (Beta-Binomial model).
/// Ported from `AI-DL-Virtual-Lab/components/simulations/st5/betaMath.ts`.

const List<double> _lanczosCoefficients = [
  676.5203681218851,
  -1259.1392167224028,
  771.3234287776531,
  -176.6150291621406,
  12.507343278686905,
  -0.13857109526572012,
  9.984369578019572e-6,
  1.5056327351493116e-7,
  0.0,
];

class St5PriorPreset {
  final String name;
  final double alpha;
  final double beta;

  const St5PriorPreset(this.name, this.alpha, this.beta);
}

const List<St5PriorPreset> st5Presets = [
  St5PriorPreset('Flat (1, 1)', 1, 1),
  St5PriorPreset('Weak (2, 2)', 2, 2),
  St5PriorPreset('Strong (20, 20)', 20, 20),
];

class St5PosteriorSummary {
  final double alpha;
  final double beta;
  final int heads;
  final int tails;
  final int n;
  final double posteriorAlpha;
  final double posteriorBeta;
  final double totalStrength;
  final double mean;
  final double priorShare;
  final double lower;
  final double upper;

  const St5PosteriorSummary({
    required this.alpha,
    required this.beta,
    required this.heads,
    required this.tails,
    required this.n,
    required this.posteriorAlpha,
    required this.posteriorBeta,
    required this.totalStrength,
    required this.mean,
    required this.priorShare,
    required this.lower,
    required this.upper,
  });
}

/// Natural log of Gamma(z) using Lanczos' g = 7 approximation.
double st5LogGamma(double z) {
  if (!z.isFinite || z <= 0) return double.nan;
  if (z < 0.5) {
    return math.log(math.pi) -
        math.log(math.sin(math.pi * z)) -
        st5LogGamma(1.0 - z);
  }
  final shifted = z - 1.0;
  var sum = 0.9999999999998099;
  for (var i = 0; i < 8; i++) {
    sum += _lanczosCoefficients[i] / (shifted + i + 1);
  }
  final t = shifted + 7.5;
  return 0.5 * math.log(2.0 * math.pi) +
      (shifted + 0.5) * math.log(t) -
      t +
      math.log(sum);
}

double _logBeta(double a, double b) =>
    st5LogGamma(a) + st5LogGamma(b) - st5LogGamma(a + b);

/// Probability density function of Beta(a, b) evaluated at [p].
double st5BetaPdf(double p, double a, double b) {
  if (p < 0 || p > 1 || a <= 0 || b <= 0) return 0.0;
  final logNormalizer = -_logBeta(a, b);
  if (p == 0) {
    if (a < 1) return double.infinity;
    if (a > 1) return 0.0;
    return math.exp(logNormalizer);
  }
  if (p == 1) {
    if (b < 1) return double.infinity;
    if (b > 1) return 0.0;
    return math.exp(logNormalizer);
  }
  return math.exp(
    logNormalizer + (a - 1.0) * math.log(p) + (b - 1.0) * math.log(1.0 - p),
  );
}

double _betaContinuedFraction(double a, double b, double x) {
  const maxIterations = 300;
  const epsilon = 3e-14;
  const minValue = 1e-300;
  final qab = a + b;
  final qap = a + 1.0;
  final qam = a - 1.0;
  var c = 1.0;
  var d = 1.0 - (qab * x) / qap;
  if (d.abs() < minValue) d = minValue;
  d = 1.0 / d;
  var result = d;

  for (var m = 1; m <= maxIterations; m++) {
    final m2 = 2 * m;
    var coeff = (m * (b - m) * x) / ((qam + m2) * (a + m2));
    d = 1.0 + coeff * d;
    if (d.abs() < minValue) d = minValue;
    c = 1.0 + coeff / c;
    if (c.abs() < minValue) c = minValue;
    d = 1.0 / d;
    result *= d * c;

    coeff = (-(a + m) * (qab + m) * x) / ((a + m2) * (qap + m2));
    d = 1.0 + coeff * d;
    if (d.abs() < minValue) d = minValue;
    c = 1.0 + coeff / c;
    if (c.abs() < minValue) c = minValue;
    d = 1.0 / d;
    final delta = d * c;
    result *= delta;
    if ((delta - 1.0).abs() < epsilon) break;
  }
  return result;
}

/// Regularized incomplete beta function I_x(a, b) via Lentz's continued fraction.
double st5RegularizedIncompleteBeta(double x, double a, double b) {
  if (a <= 0 || b <= 0 || x.isNaN) return double.nan;
  if (x <= 0) return 0.0;
  if (x >= 1) return 1.0;

  final front = math.exp(
    a * math.log(x) + b * math.log(1.0 - x) - _logBeta(a, b),
  );
  if (x < (a + 1.0) / (a + b + 2.0)) {
    return (front * _betaContinuedFraction(a, b, x)) / a;
  }
  return 1.0 - (front * _betaContinuedFraction(b, a, 1.0 - x)) / b;
}

/// Cumulative distribution function of Beta(a, b).
double st5BetaCdf(double p, double a, double b) =>
    st5RegularizedIncompleteBeta(p, a, b);

/// Inverts the Beta CDF using 64 bisection steps.
double st5InverseBetaCdf(double probability, double a, double b) {
  if (probability <= 0) return 0.0;
  if (probability >= 1) return 1.0;
  var low = 0.0;
  var high = 1.0;
  for (var i = 0; i < 64; i++) {
    final mid = (low + high) / 2.0;
    if (st5BetaCdf(mid, a, b) < probability) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return (low + high) / 2.0;
}

/// Equal-tailed 95% Bayesian credible interval.
(double lower, double upper) st5CredibleInterval(double a, double b) =>
    (st5InverseBetaCdf(0.025, a, b), st5InverseBetaCdf(0.975, a, b));

double st5PosteriorMean(double alpha, double beta, int heads, int tails) =>
    (alpha + heads) / (alpha + beta + heads + tails);

double st5PriorShare(double alpha, double beta, int heads, int tails) =>
    (alpha + beta) / (alpha + beta + heads + tails);

St5PosteriorSummary st5PosteriorSummary(
  double alpha,
  double beta,
  int heads,
  int tails,
) {
  final postA = alpha + heads;
  final postB = beta + tails;
  final n = heads + tails;
  final (lower, upper) = st5CredibleInterval(postA, postB);
  return St5PosteriorSummary(
    alpha: alpha,
    beta: beta,
    heads: heads,
    tails: tails,
    n: n,
    posteriorAlpha: postA,
    posteriorBeta: postB,
    totalStrength: alpha + beta,
    mean: st5PosteriorMean(alpha, beta, heads, tails),
    priorShare: st5PriorShare(alpha, beta, heads, tails),
    lower: lower,
    upper: upper,
  );
}

String st5FormatCount(double value) =>
    (value - value.roundToDouble()).abs() < 1e-9
        ? '${value.round()}'
        : value.toStringAsFixed(1);

int st5IncrementCount(int value) => math.min(100, value + 1);
