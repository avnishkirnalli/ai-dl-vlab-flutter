import 'dart:math' as math;

/// Pure math and resampling engine for ST-4: Bootstrap and Permutation Testing.
/// Ported from `AI-DL-Virtual-Lab/components/simulations/st4/resampleMath.ts` & `types.ts`.

enum St4ResampleMode {
  bootstrap('Bootstrap (CIs)'),
  permutation('Permutation Test');

  final String label;
  const St4ResampleMode(this.label);
}

enum St4StatisticId {
  diffMeans(
    'Difference in Means (X̄_B − X̄_A)',
    'Δ Mean',
    'mean(B) − mean(A)',
  ),
  diffMedians(
    'Difference in Medians (Median_B − Median_A)',
    'Δ Median',
    'median(B) − median(A)',
  ),
  trimmedDiff(
    'Trimmed Mean Difference (20% Trimmed)',
    'Trimmed Δ',
    'trimmedMean(B, 0.2) − trimmedMean(A, 0.2)',
  ),
  ratioMeans(
    'Ratio of Means (X̄_B / X̄_A)',
    'Ratio',
    'mean(B) / mean(A)',
  );

  final String fullName;
  final String shortName;
  final String formula;
  const St4StatisticId(this.fullName, this.shortName, this.formula);

  double compute(List<double> a, List<double> b) {
    switch (this) {
      case St4StatisticId.diffMeans:
        return _mean(b) - _mean(a);
      case St4StatisticId.diffMedians:
        return _median(b) - _median(a);
      case St4StatisticId.trimmedDiff:
        return _trimmedMean(b, 0.2) - _trimmedMean(a, 0.2);
      case St4StatisticId.ratioMeans:
        final meanA = _mean(a);
        return meanA.abs() > 1e-9 ? _mean(b) / meanA : 1.0;
    }
  }
}

double _mean(List<double> arr) {
  if (arr.isEmpty) return 0.0;
  return arr.fold(0.0, (s, x) => s + x) / arr.length;
}

double _median(List<double> arr) {
  if (arr.isEmpty) return 0.0;
  final sorted = List<double>.of(arr)..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2.0;
}

double _trimmedMean(List<double> arr, double trim) {
  if (arr.length < 3) return _mean(arr);
  final sorted = List<double>.of(arr)..sort();
  final k = (arr.length * trim).floor();
  final sliced = sorted.sublist(k, sorted.length - k);
  return _mean(sliced);
}

class St4DatasetPreset {
  final String id;
  final String name;
  final String shortLabel;
  final String description;
  final String groupAName;
  final String groupBName;
  final List<double> groupA;
  final List<double> groupB;

  const St4DatasetPreset({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.description,
    required this.groupAName,
    required this.groupBName,
    required this.groupA,
    required this.groupB,
  });
}

const List<St4DatasetPreset> st4Presets = [
  St4DatasetPreset(
    id: 'worked_example',
    name: 'Worked Example from Theory Notes (n₁ = 5, n₂ = 5)',
    shortLabel: 'Worked (5 vs 5)',
    description:
        'Group A = [12, 15, 14, 10, 13] (mean 12.8) and Group B = [16, 18, 15, 17, 19] (mean 17.0). Observed Δ = 4.2. Exact p = 4/252 = 0.016.',
    groupAName: 'Group A (Control)',
    groupBName: 'Group B (Treatment)',
    groupA: [12, 15, 14, 10, 13],
    groupB: [16, 18, 15, 17, 19],
  ),
  St4DatasetPreset(
    id: 'clinical_recovery',
    name: 'Clinical Drug Trial: Recovery Days (n₁ = 8, n₂ = 8)',
    shortLabel: 'Clinical (8 vs 8)',
    description:
        'Comparing recovery speed under standard care vs new therapy. Moderate variance with slight positive skew.',
    groupAName: 'Placebo / Standard',
    groupBName: 'New Compound',
    groupA: [14.2, 18.5, 12.0, 16.4, 21.0, 13.5, 17.8, 15.1],
    groupB: [9.8, 11.5, 14.0, 8.5, 10.2, 12.4, 11.0, 9.1],
  ),
  St4DatasetPreset(
    id: 'web_conversion',
    name: 'Website A/B Checkout Latency (Skewed Seconds)',
    shortLabel: 'Latency (10 vs 10)',
    description:
        'Server response latency with heavy right-tail outliers. Ideal for testing difference in Medians or Trimmed Means.',
    groupAName: 'Layout A (Legacy)',
    groupBName: 'Layout B (Optimized)',
    groupA: [1.8, 2.1, 2.4, 1.9, 8.5, 2.0, 2.3, 1.7, 2.2, 6.2],
    groupB: [1.2, 1.5, 1.3, 1.4, 1.6, 1.1, 1.7, 1.3, 1.5, 1.2],
  ),
];

class St4BootstrapResult {
  final List<double> resampleValues;
  final double observed;
  final double bootstrapSE;
  final double ciLower;
  final double ciUpper;
  final double ciCoverage;

  const St4BootstrapResult({
    required this.resampleValues,
    required this.observed,
    required this.bootstrapSE,
    required this.ciLower,
    required this.ciUpper,
    this.ciCoverage = 0.95,
  });
}

class St4PermutationResult {
  final List<double> nullValues;
  final double observed;
  final int extremeCount;
  final int totalShuffles;
  final double pValue;
  final bool exactAvailable;
  final double? exactPValue;

  const St4PermutationResult({
    required this.nullValues,
    required this.observed,
    required this.extremeCount,
    required this.totalShuffles,
    required this.pValue,
    required this.exactAvailable,
    this.exactPValue,
  });
}

class St4HistBin {
  final double x0;
  final double x1;
  final int count;

  const St4HistBin({
    required this.x0,
    required this.x1,
    required this.count,
  });
}

List<double> st4ResampleWithReplacement(List<double> arr, math.Random rng) {
  final n = arr.length;
  return [for (var i = 0; i < n; i++) arr[rng.nextInt(n)]];
}

List<T> st4ShuffleList<T>(List<T> arr, math.Random rng) {
  final a = List<T>.of(arr);
  for (var i = a.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final tmp = a[i];
    a[i] = a[j];
    a[j] = tmp;
  }
  return a;
}

/// Runs [b] bootstrap resamples independently with replacement from [groupA] and [groupB].
St4BootstrapResult st4RunBootstrap(
  List<double> groupA,
  List<double> groupB,
  St4StatisticId stat,
  int b, {
  math.Random? rng,
}) {
  final random = rng ?? math.Random();
  final observed = stat.compute(groupA, groupB);
  final values = List<double>.generate(b, (_) {
    final bootA = st4ResampleWithReplacement(groupA, random);
    final bootB = st4ResampleWithReplacement(groupB, random);
    return stat.compute(bootA, bootB);
  })..sort();

  final bootMean = _mean(values);
  var sumSq = 0.0;
  for (final v in values) {
    final d = v - bootMean;
    sumSq += d * d;
  }
  final bootstrapSE = math.sqrt(sumSq / (b > 1 ? b - 1 : 1));

  final idxLower = (0.025 * b).floor().clamp(0, b - 1);
  final idxUpper = (0.975 * b).floor().clamp(0, b - 1);

  return St4BootstrapResult(
    resampleValues: values,
    observed: observed,
    bootstrapSE: bootstrapSE,
    ciLower: values[idxLower],
    ciUpper: values[idxUpper],
  );
}

/// Binomial coefficient C(n, k).
int st4Combinations(int n, int k) {
  if (k < 0 || k > n) return 0;
  if (k == 0 || k == n) return 1;
  final kk = math.min(k, n - k);
  var c = 1;
  for (var i = 1; i <= kk; i++) {
    c = (c * (n - kk + i)) ~/ i;
  }
  return c;
}

Iterable<List<int>> _chooseIndices(int n, int k) sync* {
  final indices = <int>[];
  Iterable<List<int>> helper(int start, int depth) sync* {
    if (depth == k) {
      yield List<int>.of(indices);
      return;
    }
    for (var i = start; i <= n - (k - depth); i++) {
      indices.add(i);
      yield* helper(i + 1, depth + 1);
      indices.removeLast();
    }
  }

  yield* helper(0, 0);
}

/// Runs exact permutation enumeration when C(nA+nB, nA) <= 5000,
/// otherwise Monte Carlo shuffling with Phipson-Smyth (b + 1) / (M + 1) p-value.
St4PermutationResult st4RunPermutationTest(
  List<double> groupA,
  List<double> groupB,
  St4StatisticId stat,
  int m, {
  math.Random? rng,
}) {
  final observed = stat.compute(groupA, groupB);
  final absObserved = observed.abs();
  final nA = groupA.length;
  final nB = groupB.length;
  final pooled = [...groupA, ...groupB];
  final totalN = nA + nB;
  final totalCombs = st4Combinations(totalN, nA);

  if (totalCombs <= 5000) {
    final nullValues = <double>[];
    var extremeCount = 0;

    for (final aIndices in _chooseIndices(totalN, nA)) {
      final setA = aIndices.toSet();
      final permA = <double>[];
      final permB = <double>[];
      for (var i = 0; i < totalN; i++) {
        if (setA.contains(i)) {
          permA.add(pooled[i]);
        } else {
          permB.add(pooled[i]);
        }
      }
      final t = stat.compute(permA, permB);
      nullValues.add(t);
      if (t.abs() >= absObserved - 1e-9) {
        extremeCount++;
      }
    }

    nullValues.sort();
    final exactP = extremeCount / totalCombs;
    return St4PermutationResult(
      nullValues: nullValues,
      observed: observed,
      extremeCount: extremeCount,
      totalShuffles: totalCombs,
      pValue: exactP,
      exactAvailable: true,
      exactPValue: exactP,
    );
  }

  final random = rng ?? math.Random();
  final nullValues = <double>[];
  var extremeCount = 0;

  for (var i = 0; i < m; i++) {
    final shuffled = st4ShuffleList(pooled, random);
    final permA = shuffled.sublist(0, nA);
    final permB = shuffled.sublist(nA);
    final t = stat.compute(permA, permB);
    nullValues.add(t);
    if (t.abs() >= absObserved - 1e-9) {
      extremeCount++;
    }
  }

  nullValues.sort();
  final pValue = (extremeCount + 1) / (m + 1);
  return St4PermutationResult(
    nullValues: nullValues,
    observed: observed,
    extremeCount: extremeCount,
    totalShuffles: m,
    pValue: pValue,
    exactAvailable: false,
  );
}

({List<St4HistBin> bins, int maxCount}) st4BuildHistogram(
  List<double> data, {
  int numBins = 28,
}) {
  if (data.isEmpty) return (bins: const [], maxCount: 0);
  final minVal = data.reduce(math.min);
  final maxVal = data.reduce(math.max);
  final range = math.max(1e-6, maxVal - minVal);
  final binWidth = range / numBins;

  final counts = List<int>.filled(numBins, 0);
  for (final v in data) {
    final idx = ((v - minVal) / binWidth).floor().clamp(0, numBins - 1);
    counts[idx]++;
  }

  final bins = <St4HistBin>[
    for (var i = 0; i < numBins; i++)
      St4HistBin(
        x0: minVal + i * binWidth,
        x1: minVal + (i + 1) * binWidth,
        count: counts[i],
      ),
  ];
  final maxCount = counts.reduce(math.max);
  return (bins: bins, maxCount: maxCount);
}

String st4Fmt(double val, {int decimals = 3}) {
  if (!val.isFinite) return '—';
  return val.toStringAsFixed(decimals);
}

double st4Mean(List<double> arr) => _mean(arr);
double st4Median(List<double> arr) => _median(arr);
