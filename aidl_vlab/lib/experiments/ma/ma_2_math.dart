import 'dart:math' as math;

enum RootStatus {
  converged,
  maxIter,
  zeroDerivative,
  cycle,
  diverged,
  noBracket,
}

typedef ScalarFn = double Function(double x);

class Ma2Preset {
  final String id;
  final String label;
  final ScalarFn f;
  final ScalarFn df;
  final double root;
  final double a;
  final double b;
  final double x0;
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final String hint;

  const Ma2Preset({
    required this.id,
    required this.label,
    required this.f,
    required this.df,
    required this.root,
    required this.a,
    required this.b,
    required this.x0,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.hint,
  });
}

double _sq(double x) => x * x - 2;
double _dsq(double x) => 2 * x;
double _cosEq(double x) => math.cos(x) - x;
double _dcosEq(double x) => -math.sin(x) - 1;
double _cycleEq(double x) => x * x * x - 2 * x + 2;
double _dcycleEq(double x) => 3 * x * x - 2;
double _repEq(double x) => (x - 1) * (x - 1);
double _drepEq(double x) => 2 * (x - 1);
double _wildEq(double x) => x * x * x - x - 1;
double _dwildEq(double x) => 3 * x * x - 1;

final List<Ma2Preset> ma2Presets = [
  const Ma2Preset(
    id: 'sqrt2',
    label: 'x^2 - 2 = 0 (start here)',
    f: _sq,
    df: _dsq,
    root: math.sqrt2,
    a: 1,
    b: 2,
    x0: 1,
    xMin: 0,
    xMax: 2.5,
    yMin: -2.5,
    yMax: 4.5,
    hint:
        'The worked example. Newton-Raphson has six correct decimals after 4 steps; bisection has only narrowed the interval to 0.0625.',
  ),
  const Ma2Preset(
    id: 'cos',
    label: 'cos(x) - x = 0',
    f: _cosEq,
    df: _dcosEq,
    root: 0.7390851332151607,
    a: 0,
    b: 1,
    x0: 0.5,
    xMin: -0.5,
    xMax: 1.5,
    yMin: -1.8,
    yMax: 1.8,
    hint:
        'No algebra can solve this one, but both methods find the root without trouble.',
  ),
  const Ma2Preset(
    id: 'cycle',
    label: 'x^3 - 2x + 2 = 0 (cycling)',
    f: _cycleEq,
    df: _dcycleEq,
    root: -1.7692923542386314,
    a: -2.5,
    b: 0,
    x0: 0,
    xMin: -2.5,
    xMax: 2,
    yMin: -10,
    yMax: 8,
    hint:
        'From x0 = 0 Newton-Raphson bounces 0, 1, 0, 1 ... forever. Bisection on [-2.5, 0] still succeeds.',
  ),
  const Ma2Preset(
    id: 'zero',
    label: 'x^2 - 2 = 0 from x0 = 0 (zero derivative)',
    f: _sq,
    df: _dsq,
    root: math.sqrt2,
    a: 1,
    b: 2,
    x0: 0,
    xMin: -2.5,
    xMax: 2.5,
    yMin: -3,
    yMax: 5,
    hint:
        'At x0 = 0 the tangent is horizontal, so Newton-Raphson cannot take a step. Bisection is unaffected.',
  ),
  const Ma2Preset(
    id: 'repeated',
    label: '(x - 1)^2 = 0 (repeated root)',
    f: _repEq,
    df: _drepEq,
    root: 1,
    a: 0,
    b: 2,
    x0: 3,
    xMin: -0.5,
    xMax: 3,
    yMin: -1,
    yMax: 4,
    hint:
        'The curve touches zero without crossing, so bisection finds no sign change. Newton-Raphson works, but only linearly.',
  ),
  const Ma2Preset(
    id: 'wild',
    label: 'x^3 - x - 1 = 0 from x0 = 0.5 (wild jump)',
    f: _wildEq,
    df: _dwildEq,
    root: 1.324717957244746,
    a: 1,
    b: 2,
    x0: 0.5,
    xMin: -2,
    xMax: 2.5,
    yMin: -8,
    yMax: 13,
    hint:
        'x0 = 0.5 sits near a flat spot, so the first tangent throws the iterate far to the left before it recovers.',
  ),
];

class BisectionStep {
  final int n;
  final double a;
  final double b;
  final double c;
  final double fc;
  final double na;
  final double nb;
  final double err;

  const BisectionStep({
    required this.n,
    required this.a,
    required this.b,
    required this.c,
    required this.fc,
    required this.na,
    required this.nb,
    required this.err,
  });
}

class NewtonStep {
  final int n;
  final double x;
  final double fx;
  final double dfx;
  final double? next;
  final double err;

  const NewtonStep({
    required this.n,
    required this.x,
    required this.fx,
    required this.dfx,
    required this.next,
    required this.err,
  });
}

class BisectionResult {
  final List<BisectionStep> steps;
  final RootStatus status;

  const BisectionResult({required this.steps, required this.status});
}

class NewtonResult {
  final List<NewtonStep> steps;
  final RootStatus status;

  const NewtonResult({required this.steps, required this.status});
}

BisectionResult bisection(
  Ma2Preset p,
  double a,
  double b,
  double tol, {
  int maxIter = 100,
}) {
  final steps = <BisectionStep>[];
  var lo = math.min(a, b);
  var hi = math.max(a, b);
  var fl = p.f(lo);
  if (!(fl * p.f(hi) < 0)) {
    return BisectionResult(steps: steps, status: RootStatus.noBracket);
  }
  var status = RootStatus.maxIter;
  for (var n = 1; n <= maxIter; n++) {
    final c = (lo + hi) / 2.0;
    final fc = p.f(c);
    final half = (hi - lo) / 2.0;
    var na = lo;
    var nb = hi;
    if (fl * fc < 0) {
      nb = c;
    } else {
      na = c;
      fl = fc;
    }
    steps.add(
      BisectionStep(
        n: n,
        a: lo,
        b: hi,
        c: c,
        fc: fc,
        na: na,
        nb: nb,
        err: (c - p.root).abs(),
      ),
    );
    final stuck = c == lo || c == hi;
    lo = na;
    hi = nb;
    if (fc == 0 || half < tol || stuck) {
      status = RootStatus.converged;
      break;
    }
  }
  return BisectionResult(steps: steps, status: status);
}

NewtonResult newton(
  Ma2Preset p,
  double x0,
  double tol, {
  int maxIter = 50,
}) {
  final steps = <NewtonStep>[];
  var x = x0;
  var status = RootStatus.maxIter;
  for (var n = 0; n <= maxIter; n++) {
    final fx = p.f(x);
    final d = p.df(x);
    if (!x.isFinite || x.abs() > 1e6) {
      steps.add(
        NewtonStep(
          n: n,
          x: x,
          fx: fx,
          dfx: d,
          next: null,
          err: (x - p.root).abs(),
        ),
      );
      status = RootStatus.diverged;
      break;
    }
    if (d.abs() < 1e-12) {
      steps.add(
        NewtonStep(
          n: n,
          x: x,
          fx: fx,
          dfx: d,
          next: null,
          err: (x - p.root).abs(),
        ),
      );
      status = RootStatus.zeroDerivative;
      break;
    }
    final next = x - fx / d;
    steps.add(
      NewtonStep(
        n: n,
        x: x,
        fx: fx,
        dfx: d,
        next: next,
        err: (x - p.root).abs(),
      ),
    );
    if ((next - x).abs() < tol) {
      steps.add(
        NewtonStep(
          n: n + 1,
          x: next,
          fx: p.f(next),
          dfx: p.df(next),
          next: null,
          err: (next - p.root).abs(),
        ),
      );
      status = RootStatus.converged;
      break;
    }
    if (n >= 1 &&
        (next - steps[n - 1].x).abs() < 1e-9 &&
        (next - x).abs() > 1e-6) {
      steps.add(
        NewtonStep(
          n: n + 1,
          x: next,
          fx: p.f(next),
          dfx: p.df(next),
          next: null,
          err: (next - p.root).abs(),
        ),
      );
      status = RootStatus.cycle;
      break;
    }
    x = next;
  }
  return NewtonResult(steps: steps, status: status);
}

double digitsOfAccuracy(double err) =>
    err <= 0 ? 16.0 : math.min(16.0, math.max(0.0, -math.log(err) / math.ln10));

String fmtErr(double? v) {
  if (v == null || !v.isFinite) return '—';
  if (v == 0) return '0';
  return v.toStringAsExponential(2);
}

String fmtVal(double? v, [int d = 6]) {
  if (v == null || !v.isFinite) return '—';
  if (v.abs() >= 1e6 || (v != 0 && v.abs() < 1e-4)) {
    return v.toStringAsExponential(2);
  }
  return v.toStringAsFixed(d);
}

List<double> niceTicks(double min, double max, [int target = 6]) {
  final raw = (max - min) / target;
  if (raw <= 0) return [min, max];
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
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
    out.add(t.abs() < step * 1e-9 ? 0.0 : double.parse(t.toStringAsFixed(10)));
  }
  return out;
}

String rootStatusLabel(RootStatus s) => switch (s) {
      RootStatus.converged => 'Converged',
      RootStatus.maxIter => 'Iteration limit reached',
      RootStatus.zeroDerivative => 'Failed: zero derivative',
      RootStatus.cycle => 'Failed: cycling',
      RootStatus.diverged => 'Failed: diverged',
      RootStatus.noBracket => 'Cannot start: no sign change',
    };

String explainRootStatus({
  required bool isBisection,
  required RootStatus status,
  required int count,
  double? lastX,
  required String presetId,
}) {
  switch (status) {
    case RootStatus.noBracket:
      return 'f(a) and f(b) have the same sign, so a root is not guaranteed between them. Choose a and b where f changes sign.';
    case RootStatus.zeroDerivative:
      return "f'(x) = 0 at x = ${fmtVal(lastX, 3)}. The tangent is horizontal and never crosses the axis, so the update would divide by zero.";
    case RootStatus.cycle:
      return 'The iterates return to a value already visited, so Newton-Raphson repeats the same loop forever. Bisection does not have this problem.';
    case RootStatus.diverged:
      return 'The iterate flew off to ${fmtVal(lastX, 3)}. A nearly flat tangent throws the next guess far away.';
    case RootStatus.maxIter:
      return 'Reached the iteration limit before the step fell below the tolerance.';
    case RootStatus.converged:
      var t = isBisection
          ? 'Interval narrower than the tolerance after $count steps.'
          : 'Last step smaller than the tolerance after $count steps.';
      if (!isBisection && presetId == 'repeated') {
        t +=
            " Because f'(r) = 0 at a repeated root, convergence is only linear: the error roughly halves each step instead of squaring.";
      }
      return t;
  }
}

String newtonStepStory(
  NewtonStep s,
  int n,
  bool done,
  RootStatus status,
) {
  if (s.next == null) {
    if (!done) return '';
    return status == RootStatus.converged
        ? "Finished! x_$n = ${fmtVal(s.x, 8)}. The curve's height here is f = ${fmtVal(s.fx, 6)}, essentially zero."
        : 'The method had to stop at this point. See the explanation below.';
  }
  final first = n == 0
      ? 'Starting guess: x_0 = ${fmtVal(s.x, 6)}. '
      : 'Current guess: x_$n = ${fmtVal(s.x, 6)}. ';
  return '$first'
      "Height f = ${fmtVal(s.fx, 6)}, slope f' = ${fmtVal(s.dfx, 6)}. "
      'Following the tangent line to the axis lands at '
      'x_${n + 1} = ${fmtVal(s.x, 6)} - (${fmtVal(s.fx, 6)}) / (${fmtVal(s.dfx, 6)}) = ${fmtVal(s.next, 6)}.';
}
