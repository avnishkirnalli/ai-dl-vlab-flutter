import 'dart:math' as math;

enum PopulationId { skewed, uniform, bimodal, normal }

const List<int> st2SampleSizes = [2, 5, 10, 25, 30, 50, 100, 120];

final math.Random _defaultRng = math.Random();

class PopulationConfig {
  final PopulationId id;
  final String name;
  final String shortName;
  final String description;
  final double mean;
  final double sd;
  final double skewness;
  final double domainMin;
  final double domainMax;
  final double Function(math.Random rng) _sampleFn;
  final double Function(double x) _pdfFn;

  const PopulationConfig(
    this._sampleFn,
    this._pdfFn, {
    required this.id,
    required this.name,
    required this.shortName,
    required this.description,
    required this.mean,
    required this.sd,
    required this.skewness,
    required this.domainMin,
    required this.domainMax,
  });

  double sample(math.Random rng) => _sampleFn(rng);

  double pdf(double x) => _pdfFn(x);
}

class SampleRun {
  final List<double> points;
  final double mean;

  const SampleRun({required this.points, required this.mean});
}

class PresetScenario {
  final String id;
  final String title;
  final PopulationId populationId;
  final int sampleSize;
  final int samplesToAdd;
  final String description;

  const PresetScenario({
    required this.id,
    required this.title,
    required this.populationId,
    required this.sampleSize,
    required this.samplesToAdd,
    required this.description,
  });
}

class SummaryStats {
  final int count;
  final double mean;
  final double sd;
  final double skewness;
  final double min;
  final double max;

  const SummaryStats({
    required this.count,
    required this.mean,
    required this.sd,
    required this.skewness,
    required this.min,
    required this.max,
  });
}

class HistogramBin {
  final double x0;
  final double x1;
  final double mid;
  final int count;
  final double density;

  const HistogramBin({
    required this.x0,
    required this.x1,
    required this.mid,
    required this.count,
    required this.density,
  });
}

double cltNormalPdf(double x, double mean, double sd) {
  if (!x.isFinite || !mean.isFinite || !sd.isFinite || sd <= 1e-9) {
    return 0.0;
  }
  final z = (x - mean) / sd;
  return math.exp(-0.5 * z * z) / (sd * math.sqrt(2.0 * math.pi));
}

double _sampleStandardNormal(math.Random rng) {
  final u1 = math.max(1e-10, rng.nextDouble());
  final u2 = rng.nextDouble();
  return math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2);
}

final Map<PopulationId, PopulationConfig> st2Populations = {
  PopulationId.skewed: PopulationConfig(
    (rng) => -math.log(math.max(1e-12, 1.0 - rng.nextDouble())),
    (x) => x < 0.0 ? 0.0 : math.exp(-x),
    id: PopulationId.skewed,
    name: 'Skewed (Exponential, μ = 1, σ = 1)',
    shortName: 'Skewed',
    description:
        'Heavily right-skewed with long positive tail (skewness = 2.0). Ideal for seeing CLT rapidly symmetrize averages.',
    mean: 1.0,
    sd: 1.0,
    skewness: 2.0,
    domainMin: 0.0,
    domainMax: 6.0,
  ),
  PopulationId.uniform: PopulationConfig(
    (rng) => rng.nextDouble() * 10.0,
    (x) => (x >= 0.0 && x <= 10.0) ? 0.1 : 0.0,
    id: PopulationId.uniform,
    name: 'Uniform (Flat [0, 10], μ = 5)',
    shortName: 'Uniform',
    description:
        'Equal probability everywhere on [0, 10]. Symmetric but flat-topped (skewness = 0). Becomes bell-shaped even for n = 3.',
    mean: 5.0,
    sd: 10.0 / math.sqrt(12.0),
    skewness: 0.0,
    domainMin: 0.0,
    domainMax: 10.0,
  ),
  PopulationId.bimodal: PopulationConfig(
    (rng) {
      final mode = rng.nextDouble() < 0.5 ? 2.0 : 8.0;
      return mode + _sampleStandardNormal(rng) * 0.7;
    },
    (x) => 0.5 * (cltNormalPdf(x, 2.0, 0.7) + cltNormalPdf(x, 8.0, 0.7)),
    id: PopulationId.bimodal,
    name: 'Bimodal (Two Peaks at 2 and 8, μ = 5)',
    shortName: 'Bimodal',
    description:
        'Mixture of two distinct groups (e.g. day vs night shifts). The middle has few observations, yet sample means cluster right at μ = 5!',
    mean: 5.0,
    sd: math.sqrt(0.7 * 0.7 + 3.0 * 3.0),
    skewness: 0.0,
    domainMin: 0.0,
    domainMax: 10.0,
  ),
  PopulationId.normal: PopulationConfig(
    (rng) => 5.0 + _sampleStandardNormal(rng) * 1.5,
    (x) => cltNormalPdf(x, 5.0, 1.5),
    id: PopulationId.normal,
    name: 'Normal (Bell curve, μ = 5, σ = 1.5)',
    shortName: 'Normal',
    description:
        'Standard Gaussian population. Averages are perfectly normal for any sample size n ≥ 1.',
    mean: 5.0,
    sd: 1.5,
    skewness: 0.0,
    domainMin: 0.0,
    domainMax: 10.0,
  ),
};

const List<PresetScenario> st2PresetScenarios = [
  PresetScenario(
    id: 'worked_example_n30',
    title: 'Worked Example: Skewed (n = 30)',
    populationId: PopulationId.skewed,
    sampleSize: 30,
    samplesToAdd: 1000,
    description:
        'From Theory Section: μ = 1, σ = 1. Theoretical SE = 1/√30 = 0.1826. Skewness drops from 2.0 to 2/√30 = 0.365.',
  ),
  PresetScenario(
    id: 'worked_example_n120',
    title: 'Quadruple Sample Size (n = 120)',
    populationId: PopulationId.skewed,
    sampleSize: 120,
    samplesToAdd: 1000,
    description:
        'To halve SE (from 0.1826 to 0.0913), sample size must be quadrupled from 30 to 120! Notice the razor-thin spread.',
  ),
  PresetScenario(
    id: 'small_n_skewed',
    title: 'Small Sample Trap (n = 2)',
    populationId: PopulationId.skewed,
    sampleSize: 2,
    samplesToAdd: 500,
    description:
        'With n = 2, the sampling distribution remains clearly skewed. CLT requires larger n when population is asymmetric.',
  ),
  PresetScenario(
    id: 'bimodal_averages',
    title: 'Bimodal Paradox (n = 25)',
    populationId: PopulationId.bimodal,
    sampleSize: 25,
    samplesToAdd: 1000,
    description:
        'The population has almost no data around x = 5. Yet the sampling distribution peaks right at 5.0!',
  ),
];

SampleRun drawSample(PopulationConfig pop, int n, {math.Random? rng}) {
  final random = rng ?? _defaultRng;
  final safeN = math.max(1, n);
  final points = List<double>.filled(safeN, 0.0);
  var sum = 0.0;
  for (var i = 0; i < safeN; i++) {
    final val = pop.sample(random);
    points[i] = val;
    sum += val;
  }
  return SampleRun(points: points, mean: sum / safeN);
}

List<double> drawMultipleSampleMeans(
  PopulationConfig pop,
  int n,
  int count, {
  math.Random? rng,
}) {
  if (count <= 0) return [];
  final random = rng ?? _defaultRng;
  final safeN = math.max(1, n);
  final means = List<double>.filled(count, 0.0);
  for (var c = 0; c < count; c++) {
    var sum = 0.0;
    for (var i = 0; i < safeN; i++) {
      sum += pop.sample(random);
    }
    means[c] = sum / safeN;
  }
  return means;
}

SummaryStats computeSummaryStats(List<double> data) {
  final count = data.length;
  if (count == 0) {
    return const SummaryStats(
      count: 0,
      mean: 0.0,
      sd: 0.0,
      skewness: 0.0,
      min: 0.0,
      max: 0.0,
    );
  }

  var sum = 0.0;
  var minVal = data[0];
  var maxVal = data[0];
  for (var i = 0; i < count; i++) {
    final v = data[i];
    sum += v;
    if (v < minVal) minVal = v;
    if (v > maxVal) maxVal = v;
  }
  final mean = sum / count;

  var sumSq = 0.0;
  var sumCube = 0.0;
  for (var i = 0; i < count; i++) {
    final diff = data[i] - mean;
    sumSq += diff * diff;
    sumCube += diff * diff * diff;
  }

  final variance = count > 1 ? sumSq / (count - 1) : 0.0;
  final sd = math.sqrt(variance);

  var skewness = 0.0;
  if (count > 2 && sd > 1e-9) {
    final m3 = sumCube / count;
    final s3 = math.pow(sumSq / count, 1.5);
    skewness = s3 > 0 ? m3 / s3 : 0.0;
  }

  return SummaryStats(
    count: count,
    mean: mean,
    sd: sd,
    skewness: skewness,
    min: minVal,
    max: maxVal,
  );
}

({List<HistogramBin> bins, double maxDensity}) computeHistogram(
  List<double> data, {
  int numBins = 30,
  double? xMin,
  double? xMax,
}) {
  if (data.isEmpty) {
    return (bins: const [], maxDensity: 0.0);
  }

  final safeBins = math.max(1, numBins);
  var minVal = xMin ?? data[0];
  var maxVal = xMax ?? data[0];
  if (xMin == null || xMax == null) {
    for (var i = 1; i < data.length; i++) {
      if (xMin == null && data[i] < minVal) minVal = data[i];
      if (xMax == null && data[i] > maxVal) maxVal = data[i];
    }
  }

  final range = math.max(1e-6, maxVal - minVal);
  final binWidth = range / safeBins;
  final counts = List<int>.filled(safeBins, 0);

  for (var i = 0; i < data.length; i++) {
    final v = data[i];
    var binIdx = ((v - minVal) / binWidth).floor();
    if (binIdx < 0) binIdx = 0;
    if (binIdx >= safeBins) binIdx = safeBins - 1;
    counts[binIdx]++;
  }

  final total = data.length;
  var maxDensity = 0.0;
  final bins = List<HistogramBin>.generate(safeBins, (i) {
    final x0 = minVal + i * binWidth;
    final x1 = x0 + binWidth;
    final c = counts[i];
    final density = c / (total * binWidth);
    if (density > maxDensity) {
      maxDensity = density;
    }
    return HistogramBin(
      x0: x0,
      x1: x1,
      mid: (x0 + x1) * 0.5,
      count: c,
      density: density,
    );
  });

  return (bins: bins, maxDensity: maxDensity);
}

({
  double xMin,
  double xMax,
  int numBins,
  double theoreticalSE,
  double theoreticalSkew,
})
samplingWindow(PopulationConfig pop, int sampleSize, int sampleCount) {
  final safeN = math.max(1, sampleSize);
  final theoreticalSE = pop.sd / math.sqrt(safeN);
  final theoreticalSkew = pop.skewness / math.sqrt(safeN);
  final halfSpan = math.max(0.5, theoreticalSE * 4.2);
  final xMin = math.max(0.0, pop.mean - halfSpan);
  final xMax = pop.mean + halfSpan;
  final numBins = math.min(
    40,
    math.max(18, (math.sqrt(math.max(1, sampleCount)) * 2.2).floor()),
  );
  return (
    xMin: xMin,
    xMax: xMax,
    numBins: numBins,
    theoreticalSE: theoreticalSE,
    theoreticalSkew: theoreticalSkew,
  );
}

String st2Fmt(double val, [int decimals = 4]) {
  if (!val.isFinite) return '—';
  final normalized = val == 0.0 ? 0.0 : val;
  return normalized.toStringAsFixed(decimals);
}
