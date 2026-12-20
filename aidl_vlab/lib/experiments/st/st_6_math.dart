import 'dart:math' as math;

/// One rational subgroup of size [values.length] in an X-bar / R chart run.
class St6SubgroupData {
  final int subgroupId; // 1 .. k
  final List<double> values;
  final double mean;
  final double range;
  final double min;
  final double max;
  final bool isShifted;
  final bool outOfControlXbar;
  final bool outOfControlR;

  const St6SubgroupData({
    required this.subgroupId,
    required this.values,
    required this.mean,
    required this.range,
    required this.min,
    required this.max,
    required this.isShifted,
    required this.outOfControlXbar,
    required this.outOfControlR,
  });
}

/// 3-sigma control limits for an X-bar chart.
class St6ControlLimits {
  final double center;
  final double ucl;
  final double lcl;
  final double se;
  final double sigma1Upper;
  final double sigma1Lower;
  final double sigma2Upper;
  final double sigma2Lower;

  const St6ControlLimits({
    required this.center,
    required this.ucl,
    required this.lcl,
    required this.se,
    required this.sigma1Upper,
    required this.sigma1Lower,
    required this.sigma2Upper,
    required this.sigma2Lower,
  });
}

/// Control limits for an R (range) dispersion chart.
class St6RLimits {
  final double center;
  final double ucl;
  final double lcl;

  const St6RLimits({
    required this.center,
    required this.ucl,
    required this.lcl,
  });
}

/// Standard ASTM / Montgomery SPC constants for subgroup size [n] (2..10).
class St6Factors {
  final int n;
  final double d2;
  final double d3;
  final double d4;
  final double a2;

  const St6Factors({
    required this.n,
    required this.d2,
    required this.d3,
    required this.d4,
    required this.a2,
  });
}

/// Theoretical Average Run Length result for a given shift delta and size n.
class St6ArlResult {
  final double arl1;
  final double detectionProb;

  const St6ArlResult({
    required this.arl1,
    required this.detectionProb,
  });
}

/// Guided preset scenario matching `AI-DL-Virtual-Lab/components/simulations/st6/types.ts`.
class St6Preset {
  final String id;
  final String shortLabel;
  final String name;
  final String description;
  final double mu0;
  final double sigma0;
  final int subgroupSize;
  final int totalSubgroups;
  final double shiftDelta;
  final int shiftStart;

  const St6Preset({
    required this.id,
    required this.shortLabel,
    required this.name,
    required this.description,
    required this.mu0,
    required this.sigma0,
    required this.subgroupSize,
    required this.totalSubgroups,
    required this.shiftDelta,
    required this.shiftStart,
  });
}

/// Standard ASTM / Montgomery SPC factors table for n = 2 .. 10.
const Map<int, St6Factors> st6SpcFactors = {
  2: St6Factors(n: 2, d2: 1.128, d3: 0.0, d4: 3.267, a2: 1.88),
  3: St6Factors(n: 3, d2: 1.693, d3: 0.0, d4: 2.574, a2: 1.023),
  4: St6Factors(n: 4, d2: 2.059, d3: 0.0, d4: 2.282, a2: 0.729),
  5: St6Factors(n: 5, d2: 2.326, d3: 0.0, d4: 2.114, a2: 0.577),
  6: St6Factors(n: 6, d2: 2.534, d3: 0.0, d4: 2.004, a2: 0.483),
  7: St6Factors(n: 7, d2: 2.704, d3: 0.076, d4: 1.924, a2: 0.419),
  8: St6Factors(n: 8, d2: 2.847, d3: 0.136, d4: 1.864, a2: 0.373),
  9: St6Factors(n: 9, d2: 2.97, d3: 0.184, d4: 1.816, a2: 0.337),
  10: St6Factors(n: 10, d2: 3.078, d3: 0.223, d4: 1.777, a2: 0.308),
};

const List<St6Preset> st6Presets = [
  St6Preset(
    id: 'worked_example',
    shortLabel: 'Worked Example',
    name: 'Worked Example from Theory Notes (mu0 = 50, sigma = 2, n = 5, delta = 1.0)',
    description:
        'Standard error = 2/sqrt(5) = 0.8944, limits = [47.32, 52.68]. At subgroup 12, mean shifts by 1 sigma. Theoretical ARL1 ≈ 4.5 subgroups.',
    mu0: 50,
    sigma0: 2,
    subgroupSize: 5,
    totalSubgroups: 28,
    shiftDelta: 1.0,
    shiftStart: 12,
  ),
  St6Preset(
    id: 'in_control_baseline',
    shortLabel: 'In-Control',
    name: 'In-Control Baseline (delta = 0, Pure Common Cause)',
    description:
        'Process operates in stable statistical control with only common-cause variation. False alarms are rare (ARL0 ≈ 370).',
    mu0: 50,
    sigma0: 2,
    subgroupSize: 5,
    totalSubgroups: 25,
    shiftDelta: 0.0,
    shiftStart: 25,
  ),
  St6Preset(
    id: 'small_shift_challenge',
    shortLabel: 'Small Shift',
    name: 'Small Shift Challenge (delta = 0.5 sigma, Slow Detection)',
    description:
        'Subtle 0.5 sigma shift introduced at subgroup 10. The 3-sigma Shewhart chart requires on average ARL1 ≈ 15.5 subgroups to signal.',
    mu0: 50,
    sigma0: 2,
    subgroupSize: 5,
    totalSubgroups: 35,
    shiftDelta: 0.5,
    shiftStart: 10,
  ),
  St6Preset(
    id: 'large_severe_shift',
    shortLabel: 'Severe Shift',
    name: 'Severe Sudden Shift (delta = 2.0 sigma, Immediate Alarm)',
    description:
        'Major tool breakage or raw material change causes a 2.0 sigma jump at subgroup 8. Almost immediately triggers alarm (ARL1 ≈ 1.2).',
    mu0: 50,
    sigma0: 2,
    subgroupSize: 5,
    totalSubgroups: 25,
    shiftDelta: 2.0,
    shiftStart: 8,
  ),
  St6Preset(
    id: 'large_subgroup_size',
    shortLabel: 'Larger n = 9',
    name: 'Increased Subgroup Size (n = 9, Faster Detection)',
    description:
        'By increasing subgroup size to n = 9, the standard error drops to 2/sqrt(9) = 0.667, making the chart much more sensitive to moderate shifts.',
    mu0: 50,
    sigma0: 2,
    subgroupSize: 9,
    totalSubgroups: 28,
    shiftDelta: 0.8,
    shiftStart: 12,
  ),
];

/// Box-Muller standard normal generator.
double st6RandomNormal({
  double mean = 0,
  double sd = 1,
  math.Random? rng,
}) {
  final r = rng ?? math.Random();
  final u1 = math.max(1e-10, r.nextDouble());
  final u2 = r.nextDouble();
  final z0 = math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2);
  return mean + z0 * sd;
}

/// Standard normal CDF (Abramowitz & Stegun approximation, exact parity with `sqcMath.ts`).
double st6StandardNormalCdf(double z) {
  if (z < -8) return 0;
  if (z > 8) return 1;

  const b1 = 0.31938153;
  const b2 = -0.356563782;
  const b3 = 1.781477937;
  const b4 = -1.821255978;
  const b5 = 1.330274429;
  const p = 0.2316419;
  const c = 0.39894228; // 1 / sqrt(2 * pi)

  final absZ = z.abs();
  final t = 1.0 / (1.0 + p * absZ);
  final poly = ((((b5 * t + b4) * t + b3) * t + b2) * t + b1) * t;
  final pdf = c * math.exp(-0.5 * absZ * absZ);
  final tail = pdf * poly;

  return z >= 0 ? 1.0 - tail : tail;
}

St6ControlLimits st6ComputeXbarLimits(double mu0, double sigma0, int n) {
  final safeN = n < 1 ? 1 : n;
  final safeSigma = sigma0 <= 0 ? 0.1 : sigma0;
  final se = safeSigma / math.sqrt(safeN);
  return St6ControlLimits(
    center: mu0,
    ucl: mu0 + 3 * se,
    lcl: mu0 - 3 * se,
    se: se,
    sigma1Upper: mu0 + se,
    sigma1Lower: mu0 - se,
    sigma2Upper: mu0 + 2 * se,
    sigma2Lower: mu0 - 2 * se,
  );
}

St6Factors st6FactorsFor(int n) => st6SpcFactors[n] ?? st6SpcFactors[5]!;

St6RLimits st6ComputeRLimits(double meanR, int n) {
  final factors = st6FactorsFor(n);
  return St6RLimits(
    center: meanR,
    ucl: factors.d4 * meanR,
    lcl: factors.d3 * meanR,
  );
}

St6ArlResult st6CalculateTheoreticalArl(double delta, int n) {
  if (delta.abs() < 1e-6) {
    final p0 = 2 * (1 - st6StandardNormalCdf(3.0)); // ~0.0026998
    return St6ArlResult(arl1: 1 / p0, detectionProb: p0);
  }
  final safeN = n < 1 ? 1 : n;
  final shiftInSE = delta * math.sqrt(safeN);
  final pUpper = 1.0 - st6StandardNormalCdf(3.0 - shiftInSE);
  final pLower = st6StandardNormalCdf(-3.0 - shiftInSE);
  final p = pUpper + pLower;
  final arl1 = p > 0 ? 1 / p : double.infinity;
  return St6ArlResult(arl1: arl1, detectionProb: p);
}

List<St6SubgroupData> st6GenerateSubgroups({
  required int k,
  required int n,
  required double mu0,
  required double sigma0,
  required double delta,
  required int shiftStart,
  required St6ControlLimits xbarLimits,
  required St6RLimits rLimits,
  math.Random? rng,
}) {
  final r = rng ?? math.Random();
  final subgroups = <St6SubgroupData>[];

  for (var i = 1; i <= k; i++) {
    final isShifted = i >= shiftStart && delta != 0;
    final currentMean = isShifted ? mu0 + delta * sigma0 : mu0;

    final values = <double>[];
    var sum = 0.0;
    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;

    for (var j = 0; j < n; j++) {
      final val = st6RandomNormal(mean: currentMean, sd: sigma0, rng: r);
      values.add(val);
      sum += val;
      if (val < minVal) minVal = val;
      if (val > maxVal) maxVal = val;
    }

    final mean = sum / n;
    final range = maxVal - minVal;
    final outOfControlXbar = mean > xbarLimits.ucl || mean < xbarLimits.lcl;
    final outOfControlR = range > rLimits.ucl || range < rLimits.lcl;

    subgroups.add(
      St6SubgroupData(
        subgroupId: i,
        values: values,
        mean: mean,
        range: range,
        min: minVal,
        max: maxVal,
        isShifted: isShifted,
        outOfControlXbar: outOfControlXbar,
        outOfControlR: outOfControlR,
      ),
    );
  }

  return subgroups;
}

String st6Fmt(double val, [int decimals = 2]) {
  if (!val.isFinite) return '—';
  return val.toStringAsFixed(decimals);
}
