import 'dart:math' as math;

enum GdStatus {
  convergedGlobal,
  convergedLocal,
  stalledPeak,
  diverged,
  oscillating,
  maxIter,
}

enum CriticalPointType { globalMin, localMax, localMin }

class CriticalPoint {
  final String name;
  final double x;
  final double fx;
  final double d2fx;
  final CriticalPointType type;
  final double stabilityLimit;

  const CriticalPoint({
    required this.name,
    required this.x,
    required this.fx,
    required this.d2fx,
    required this.type,
    required this.stabilityLimit,
  });
}

const List<CriticalPoint> ma3CriticalPoints = [
  CriticalPoint(
    name: 'Global Minimum',
    x: -1.484,
    fx: -1.435,
    d2fx: 4.61,
    type: CriticalPointType.globalMin,
    stabilityLimit: 0.434,
  ),
  CriticalPoint(
    name: 'Local Maximum (Ridge)',
    x: 0.152,
    fx: 0.023,
    d2fx: -1.93,
    type: CriticalPointType.localMax,
    stabilityLimit: double.infinity,
  ),
  CriticalPoint(
    name: 'Local Minimum (Trap)',
    x: 1.332,
    fx: -0.588,
    d2fx: 3.32,
    type: CriticalPointType.localMin,
    stabilityLimit: 0.602,
  ),
];

class Ma3Preset {
  final String id;
  final String label;
  final double x0;
  final double lr;
  final double momentum;
  final int maxIter;
  final String hint;

  const Ma3Preset({
    required this.id,
    required this.label,
    required this.x0,
    required this.lr,
    required this.momentum,
    required this.maxIter,
    required this.hint,
  });
}

const List<Ma3Preset> ma3Presets = [
  Ma3Preset(
    id: 'worked_local_trap',
    label: 'x0 = 1.0, eta = 0.1, beta = 0 (Worked Example: Local Min Trap)',
    x0: 1.0,
    lr: 0.1,
    momentum: 0.0,
    maxIter: 35,
    hint:
        'Start at x0 = 1.0 with eta = 0.1. Gradient is negative, so it moves right and falls into the local minimum trap at x ~ 1.332 instead of finding the global minimum.',
  ),
  Ma3Preset(
    id: 'worked_global_escape',
    label: 'x0 = -0.5, eta = 0.1, beta = 0 (Worked Example: Global Minimum)',
    x0: -0.5,
    lr: 0.1,
    momentum: 0.0,
    maxIter: 35,
    hint:
        'Starting at x0 = -0.5 puts the iterate to the left of the hill (x ~ 0.152), rolling smoothly down into the true global minimum at x ~ -1.484.',
  ),
  Ma3Preset(
    id: 'momentum_escape',
    label: 'x0 = 1.0, eta = 0.08, beta = 0.85 (Momentum Escapes the Trap!)',
    x0: 1.0,
    lr: 0.08,
    momentum: 0.85,
    maxIter: 60,
    hint:
        'High momentum beta = 0.85 builds accumulated velocity. It rolls into the right valley, climbs up and over the hill at x ~ 0.152, and reaches the deeper global minimum!',
  ),
  Ma3Preset(
    id: 'high_lr_divergence',
    label: 'x0 = 1.0, eta = 0.72, beta = 0 (Unstable: Exceeds 2/L Limit)',
    x0: 1.0,
    lr: 0.72,
    momentum: 0.0,
    maxIter: 25,
    hint:
        'Near the local min, curvature L ~ 3.32, so stability requires eta < 2/L ~ 0.60. With eta = 0.72, the updates overshoot violently and diverge to infinity.',
  ),
  Ma3Preset(
    id: 'critical_start_peak',
    label: "x0 = 0.152, eta = 0.1, beta = 0 (Unstable Peak: f'(x) ~ 0)",
    x0: 0.152,
    lr: 0.1,
    momentum: 0.0,
    maxIter: 30,
    hint:
        "Starts at the local maximum. Because f'(0.152) ~ 0, gradient descent takes almost zero step initially, highlighting that f'=0 does NOT guarantee a minimum!",
  ),
  Ma3Preset(
    id: 'small_lr_slow',
    label: 'x0 = 1.0, eta = 0.015, beta = 0 (Small Learning Rate: Crawling)',
    x0: 1.0,
    lr: 0.015,
    momentum: 0.0,
    maxIter: 80,
    hint:
        'A tiny learning rate takes minuscule safe steps, requiring many iterations to reach the bottom of the basin.',
  ),
];

class GdStep {
  final int k;
  final double x;
  final double fx;
  final double dfx;
  final double d2fx;
  final double v;
  final double? nextX;

  const GdStep({
    required this.k,
    required this.x,
    required this.fx,
    required this.dfx,
    required this.d2fx,
    required this.v,
    required this.nextX,
  });
}

class GdResult {
  final List<GdStep> steps;
  final GdStatus status;

  const GdResult({required this.steps, required this.status});
}

/// Objective function: f(x) = x^4/4 - x^2 + 0.3x.
double ma3F(double x) => (x * x * x * x) / 4.0 - x * x + 0.3 * x;

/// Gradient: f'(x) = x^3 - 2x + 0.3.
double ma3Df(double x) => x * x * x - 2.0 * x + 0.3;

/// Curvature: f''(x) = 3x^2 - 2.
double ma3D2f(double x) => 3.0 * x * x - 2.0;

/// Run Gradient Descent with optional Polyak Momentum:
/// v_{k+1} = beta * v_k - lr * f'(x_k)
/// x_{k+1} = x_k + v_{k+1}
GdResult runGradientDescent(
  double x0,
  double lr,
  double momentum, {
  int maxIter = 50,
  double tol = 1e-4,
}) {
  final steps = <GdStep>[];
  var x = x0;
  var v = 0.0;
  var status = GdStatus.maxIter;

  for (var k = 0; k <= maxIter; k++) {
    final fx = ma3F(x);
    final grad = ma3Df(x);
    final curv = ma3D2f(x);

    if (!x.isFinite || x.abs() > 25) {
      steps.add(
        GdStep(k: k, x: x, fx: fx, dfx: grad, d2fx: curv, v: v, nextX: null),
      );
      status = GdStatus.diverged;
      break;
    }

    final vNext = momentum * v - lr * grad;
    final nextX = x + vNext;
    steps.add(
      GdStep(k: k, x: x, fx: fx, dfx: grad, d2fx: curv, v: v, nextX: nextX),
    );

    final stepMag = (nextX - x).abs();
    final gradMag = grad.abs();

    if (k > 0 && gradMag < tol && stepMag < tol) {
      if ((x - ma3CriticalPoints[0].x).abs() < 0.15) {
        status = GdStatus.convergedGlobal;
      } else if ((x - ma3CriticalPoints[2].x).abs() < 0.15) {
        status = GdStatus.convergedLocal;
      } else if ((x - ma3CriticalPoints[1].x).abs() < 0.15) {
        status = GdStatus.stalledPeak;
      } else {
        status = GdStatus.convergedLocal;
      }
      break;
    }

    if (k >= 8 && steps.length >= 5) {
      final last5 = steps.sublist(steps.length - 5);
      final diffs = <double>[
        for (var i = 1; i < last5.length; i++) last5[i].x - last5[i - 1].x,
      ];
      var signChanges = 0;
      for (var i = 1; i < diffs.length; i++) {
        if (diffs[i] * diffs[i - 1] < 0) signChanges++;
      }
      if (signChanges >= 3 && stepMag > 0.3) {
        status = GdStatus.oscillating;
      }
    }

    x = nextX;
    v = vNext;
  }

  if (status == GdStatus.maxIter && steps.isNotEmpty) {
    final last = steps.last;
    if (last.dfx.abs() < 0.05) {
      if ((last.x - ma3CriticalPoints[0].x).abs() < 0.15) {
        status = GdStatus.convergedGlobal;
      } else if ((last.x - ma3CriticalPoints[2].x).abs() < 0.15) {
        status = GdStatus.convergedLocal;
      } else if ((last.x - ma3CriticalPoints[1].x).abs() < 0.15) {
        status = GdStatus.stalledPeak;
      }
    }
  }

  return GdResult(steps: steps, status: status);
}

double ma3Round(double v, [int decimals = 3]) {
  if (v.abs() < 1e-9) return 0.0;
  final factor = math.pow(10, decimals).toDouble();
  return (v * factor).round() / factor;
}

String ma3Fmt(double? v, [int d = 4]) {
  if (v == null || !v.isFinite) return '—';
  if (v.abs() >= 1e5 || (v != 0 && v.abs() < 1e-4)) {
    return v.toStringAsExponential(2);
  }
  return v.toStringAsFixed(d);
}

List<double> ma3NiceTicks(double min, double max, [int target = 6]) {
  final raw = (max - min) / target;
  final mag = math.pow(10, (math.log(math.max(raw, 1e-6)) / math.ln10).floor()).toDouble();
  final norm = raw / mag;
  final step = (norm < 1.5
          ? 1
          : norm < 3.5
              ? 2
              : norm < 7.5
                  ? 5
                  : 10) *
      mag;
  final out = <double>[];
  for (var t = (min / step).ceil() * step;
      t <= max + step * 1e-9;
      t += step) {
    out.add(t.abs() < step * 1e-9 ? 0.0 : double.parse(t.toStringAsFixed(6)));
  }
  return out;
}

String gdStatusLabel(GdStatus s) => switch (s) {
      GdStatus.convergedGlobal => 'Converged: Global Minimum Reached!',
      GdStatus.convergedLocal => 'Stalled: Trapped in Local Minimum',
      GdStatus.stalledPeak => "Stalled: Stuck on Ridge / Peak (f' ~ 0)",
      GdStatus.diverged => 'Failed: Diverged to Infinity (Unstable)',
      GdStatus.oscillating => 'Warning: Oscillating / Overshooting',
      GdStatus.maxIter => 'Iteration Limit Reached',
    };

String explainGdStatus(GdStatus status, GdStep? step, double lr) {
  if (step == null) return '';
  switch (status) {
    case GdStatus.convergedGlobal:
      return "Successfully reached the global minimum at x ~ -1.484, f(x) ~ -1.435. Here |f'(x)| is virtually 0 and curvature f''(x) ~ 4.61 > 0.";
    case GdStatus.convergedLocal:
      return 'Trapped in the shallow local minimum at x ~ 1.332, f(x) ~ -0.588. Plain gradient descent cannot climb back out. Try Momentum (beta > 0.7) to cross the ridge!';
    case GdStatus.stalledPeak:
      return "Landed near the local maximum at x ~ 0.152. Because the slope is flat (f' ~ 0), gradient descent stops, even though this is the highest point between the two valleys!";
    case GdStatus.diverged:
      return 'The iterate blew up to ${ma3Fmt(step.x, 2)}. The learning rate eta = $lr exceeds the stability limit 2/L, causing steps to grow uncontrollably.';
    case GdStatus.oscillating:
      return 'The step size is near the edge of stability. The iterate bounces back and forth across the valley walls instead of settling smoothly.';
    case GdStatus.maxIter:
      return 'Reached the maximum number of iterations before the gradient dropped below the convergence threshold. Try increasing max iterations or adjusting eta.';
  }
}
