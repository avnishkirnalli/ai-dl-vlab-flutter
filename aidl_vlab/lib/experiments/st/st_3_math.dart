import 'dart:math' as math;

/// Pure math and simulation engine for ST-3: Hypothesis Testing & Statistical Power.
/// Ported from `AI-DL-Virtual-Lab/components/simulations/st3/hypothesisMath.ts`.

typedef St3Rng = double Function();

const int st3PopulationSize = 400;
const double st3ClaimedShare = 0.5;
const int st3StudyCount = 100;
const List<int> st3SampleSizes = [10, 20, 50, 100];
const int st3DefaultSampleSize = 50;

enum St3Preference { tea, coffee }

enum St3TownKind {
  wrong('The café is wrong (65% prefer tea)', 260),
  right('The café is right (50% prefer tea)', 200);

  final String label;
  final int teaCount;
  const St3TownKind(this.label, this.teaCount);
}

enum St3Strictness {
  easygoing('Easygoing', 0.10),
  normal('Normal', 0.05),
  strict('Strict', 0.01);

  final String label;
  final double alpha;
  const St3Strictness(this.label, this.alpha);

  String get shortLabel => '$label (${(alpha * 100).round()}%)';
}

enum St3Call { doubt, keep }

enum St3Outcome { falseAlarm, correctKeep, correctCatch, missedMistake }

class St3TestResult {
  final int n;
  final int tea;
  final double pHat;
  final double p0;
  final int expected;
  final double se;
  final double z;
  final double pValue;
  final double alpha;
  final bool doubt;

  const St3TestResult({
    required this.n,
    required this.tea,
    required this.pHat,
    required this.p0,
    required this.expected,
    required this.se,
    required this.z,
    required this.pValue,
    required this.alpha,
    required this.doubt,
  });
}

class St3HistoryEntry {
  final int id;
  final int tea;
  final int n;

  const St3HistoryEntry({
    required this.id,
    required this.tea,
    required this.n,
  });
}

/// Error function via Abramowitz and Stegun 7.1.26 approximation.
double st3Erf(double x) {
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

/// Standard normal CDF Phi(x) = 0.5 * (1 + erf(x / sqrt(2))).
double st3NormalCdf(double x) {
  return 0.5 * (1.0 + st3Erf(x / math.sqrt2));
}

/// Two-sided p-value 2 * (1 - Phi(|z|)), clamped to [0, 1].
double st3TwoSidedPValue(double z) {
  final p = 2.0 * (1.0 - st3NormalCdf(z.abs()));
  return p.clamp(0.0, 1.0);
}

/// One-proportion z-test of H0: p = p0. Rejects (doubts) when p-value < alpha.
St3TestResult st3ProportionZTest(
  int tea,
  int n,
  double alpha, {
  double p0 = st3ClaimedShare,
}) {
  final pHat = tea / n;
  final se = math.sqrt((p0 * (1.0 - p0)) / n);
  final z = (pHat - p0) / se;
  final pValue = st3TwoSidedPValue(z);
  return St3TestResult(
    n: n,
    tea: tea,
    pHat: pHat,
    p0: p0,
    expected: (n * p0).round(),
    se: se,
    z: z,
    pValue: pValue,
    alpha: alpha,
    doubt: pValue < alpha,
  );
}

/// Full Fisher-Yates shuffle into a new list.
List<T> st3Shuffle<T>(List<T> items, St3Rng rng) {
  final a = List<T>.of(items);
  for (var i = a.length - 1; i > 0; i--) {
    final j = (rng() * (i + 1)).floor();
    final tmp = a[i];
    a[i] = a[j];
    a[j] = tmp;
  }
  return a;
}

/// Shuffled town of exactly 400 residents with the town's fixed tea count.
List<St3Preference> st3MakeTown(St3TownKind kind, St3Rng rng) {
  final tea = kind.teaCount;
  final people = [
    for (var i = 0; i < st3PopulationSize; i++)
      i < tea ? St3Preference.tea : St3Preference.coffee,
  ];
  return st3Shuffle(people, rng);
}

/// Draws [count] distinct indices from 0..size-1 without replacement.
List<int> st3SampleIndices(int size, int count, St3Rng rng) {
  final k = math.min(count, size);
  final pool = [for (var i = 0; i < size; i++) i];
  for (var i = 0; i < k; i++) {
    final j = i + (rng() * (size - i)).floor();
    final tmp = pool[i];
    pool[i] = pool[j];
    pool[j] = tmp;
  }
  return pool.sublist(0, k);
}

int st3CountTea(List<St3Preference> town, List<int> indices) {
  var tea = 0;
  for (final i in indices) {
    if (town[i] == St3Preference.tea) tea++;
  }
  return tea;
}

/// Runs [count] separate studies on one town; true = that study doubted the claim.
List<bool> st3RunStudies(
  St3TownKind kind,
  int n,
  double alpha,
  St3Rng rng, {
  int count = st3StudyCount,
}) {
  final town = st3MakeTown(kind, rng);
  final out = <bool>[];
  for (var s = 0; s < count; s++) {
    final tea = st3CountTea(town, st3SampleIndices(town.length, n, rng));
    out.add(st3ProportionZTest(tea, n, alpha).doubt);
  }
  return out;
}

/// Surprise meter fill = min(1, -log10(p) / 3).
double st3SurpriseFill(double p) {
  if (p <= 0) return 1.0;
  final log10p = math.log(p) / math.ln10;
  return (-log10p / 3.0).clamp(0.0, 1.0);
}

/// Strictness marker position on surprise meter: -log10(alpha) / 3.
double st3StrictnessMark(double alpha) {
  final log10a = math.log(alpha) / math.ln10;
  return math.min(1.0, -log10a / 3.0);
}

String st3SurpriseWord(double fill) {
  if (fill < 0.15) return 'Not surprising';
  if (fill < 0.35) return 'A bit surprising';
  if (fill < 0.6) return 'Quite surprising';
  return 'Very surprising';
}

St3Outcome st3OutcomeOf({required bool claimTrue, required bool doubt}) {
  if (claimTrue) {
    return doubt ? St3Outcome.falseAlarm : St3Outcome.correctKeep;
  }
  return doubt ? St3Outcome.correctCatch : St3Outcome.missedMistake;
}

const String _st3Minus = '\u2212';

/// Formats [x] to [decimals] places with Unicode minus and `-0` normalized to `0`.
String st3FormatFixed(double x, int decimals) {
  final f = math.pow(10, decimals).toDouble();
  var r = (x * f).round() / f;
  if (r == 0) r = 0.0;
  final s = r.toStringAsFixed(decimals);
  return s.startsWith('-') ? '$_st3Minus${s.substring(1)}' : s;
}

/// Formats probability [p] as a friendly percentage string.
String st3FormatPercent(double p) {
  final pct = p * 100.0;
  if (pct >= 10) return '${pct.round()}';
  if (pct >= 0.1) {
    final rounded = (pct * 10).round() / 10.0;
    return (rounded - rounded.roundToDouble()).abs() < 1e-9
        ? '${rounded.round()}'
        : rounded.toStringAsFixed(1);
  }
  if (pct > 0) return 'less than 0.1';
  return '0';
}
