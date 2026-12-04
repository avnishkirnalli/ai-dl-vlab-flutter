import 'dart:math' as math;

enum LandscapeId { bowl, saddle, rosenbrock, rastrigin }

enum OptimizerId { gd, momentum, adam }

enum OptimizerStatus { converged, stationaryPoint, maxIterations, diverged }

class Point2 {
  final double x;
  final double y;

  const Point2(this.x, this.y);
}

class OptimizerPoint {
  final double x;
  final double y;
  final double loss;
  final double gradNorm;

  const OptimizerPoint({
    required this.x,
    required this.y,
    required this.loss,
    required this.gradNorm,
  });
}

class Trajectory {
  final Point2 start;
  final List<OptimizerPoint> points;
  final OptimizerStatus status;
  final String message;
  final OptimizerId optimizer;

  const Trajectory({
    required this.start,
    required this.points,
    required this.status,
    required this.message,
    required this.optimizer,
  });
}

class Landscape {
  final LandscapeId id;
  final String label;
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final String description;
  final List<double> contourLevels;
  final double Function(Point2) f;
  final Point2 Function(Point2) gradient;
  final Point2? globalMinimum;
  final double? globalMinimumValue;

  const Landscape({
    required this.id,
    required this.label,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.description,
    required this.contourLevels,
    required this.f,
    required this.gradient,
    required this.globalMinimum,
    required this.globalMinimumValue,
  });
}

const double _twoPi = 2.0 * math.pi;
double _rastrigin1d(double x) => x * x - 10.0 * math.cos(_twoPi * x);

double _bowlF(Point2 p) => 0.5 * (p.x * p.x + p.y * p.y);
Point2 _bowlG(Point2 p) => Point2(p.x, p.y);

double _saddleF(Point2 p) => p.x * p.x - p.y * p.y;
Point2 _saddleG(Point2 p) => Point2(2.0 * p.x, -2.0 * p.y);

double _rosenF(Point2 p) =>
    (1.0 - p.x) * (1.0 - p.x) + 100.0 * math.pow(p.y - p.x * p.x, 2);
Point2 _rosenG(Point2 p) => Point2(
      2.0 * (p.x - 1.0) - 400.0 * p.x * (p.y - p.x * p.x),
      200.0 * (p.y - p.x * p.x),
    );

double _rastF(Point2 p) => 20.0 + _rastrigin1d(p.x) + _rastrigin1d(p.y);
Point2 _rastG(Point2 p) => Point2(
      2.0 * p.x + 20.0 * math.pi * math.sin(_twoPi * p.x),
      2.0 * p.y + 20.0 * math.pi * math.sin(_twoPi * p.y),
    );

final Map<LandscapeId, Landscape> ma5Landscapes = {
  LandscapeId.bowl: const Landscape(
    id: LandscapeId.bowl,
    label: 'Convex bowl',
    xMin: -4,
    xMax: 4,
    yMin: -4,
    yMax: 4,
    description:
        'A smooth convex surface with one global minimum. Every direction curves upward away from the origin.',
    contourLevels: [0.2, 0.5, 1, 2, 3, 4.5, 6.5, 9, 12],
    f: _bowlF,
    gradient: _bowlG,
    globalMinimum: Point2(0, 0),
    globalMinimumValue: 0,
  ),
  LandscapeId.saddle: const Landscape(
    id: LandscapeId.saddle,
    label: 'Saddle surface',
    xMin: -4,
    xMax: 4,
    yMin: -4,
    yMax: 4,
    description:
        'The origin is a stationary saddle, not a minimum: the function rises along x but falls along y. In the downhill direction this surface is unbounded.',
    contourLevels: [-12, -8, -5, -3, -1, 1, 3, 5, 8, 12],
    f: _saddleF,
    gradient: _saddleG,
    globalMinimum: null,
    globalMinimumValue: null,
  ),
  LandscapeId.rosenbrock: const Landscape(
    id: LandscapeId.rosenbrock,
    label: 'Rosenbrock valley',
    xMin: -2.5,
    xMax: 2.5,
    yMin: -1.5,
    yMax: 3.5,
    description:
        'A narrow, curved valley leads to the global minimum at (1, 1). A long, zig-zagging path can result even when the loss decreases.',
    contourLevels: [0.05, 0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100, 200],
    f: _rosenF,
    gradient: _rosenG,
    globalMinimum: Point2(1, 1),
    globalMinimumValue: 0,
  ),
  LandscapeId.rastrigin: const Landscape(
    id: LandscapeId.rastrigin,
    label: 'Many local minima (Rastrigin)',
    xMin: -5.12,
    xMax: 5.12,
    yMin: -5.12,
    yMax: 5.12,
    description:
        'A non-convex, periodic surface with many local minima. An optimizer may reach a nearby minimum rather than the global minimum at the origin.',
    contourLevels: [2, 5, 8, 12, 16, 20, 25, 30, 38, 48, 60, 75],
    f: _rastF,
    gradient: _rastG,
    globalMinimum: Point2(0, 0),
    globalMinimumValue: 0,
  ),
};

const Map<LandscapeId, double> ma5LearningRateDefaults = {
  LandscapeId.bowl: 0.08,
  LandscapeId.saddle: 0.05,
  LandscapeId.rosenbrock: 0.001,
  LandscapeId.rastrigin: 0.02,
};

double gradientNorm(Point2 g) => math.sqrt(g.x * g.x + g.y * g.y);

Point2 defaultStart(LandscapeId id) => switch (id) {
      LandscapeId.saddle => const Point2(1.5, 1.25),
      LandscapeId.rosenbrock => const Point2(-1.5, 1.5),
      LandscapeId.rastrigin => const Point2(3, 2),
      LandscapeId.bowl => const Point2(3, 2),
    };

Point2 clampStart(LandscapeId id, Point2 p) {
  final l = ma5Landscapes[id]!;
  return Point2(
    p.x.clamp(l.xMin, l.xMax),
    p.y.clamp(l.yMin, l.yMax),
  );
}

List<Point2> comparisonStarts(LandscapeId id, Point2 primary) {
  final l = ma5Landscapes[id]!;
  final dx = l.xMax - l.xMin;
  final dy = l.yMax - l.yMin;
  final candidates = [
    primary,
    Point2(l.xMin + dx * 0.2, l.yMin + dy * 0.25),
    Point2(l.xMin + dx * 0.78, l.yMin + dy * 0.72),
    Point2(l.xMin + dx * 0.25, l.yMin + dy * 0.78),
    Point2(l.xMin + dx * 0.72, l.yMin + dy * 0.22),
  ];
  return candidates
      .map(
        (p) => Point2(
          double.parse(p.x.toStringAsFixed(4)),
          double.parse(p.y.toStringAsFixed(4)),
        ),
      )
      .toList();
}

Trajectory optimise2D(
  Landscape landscape,
  Point2 start,
  OptimizerId optimizer, {
  required double learningRate,
  required int maxIterations,
  double tolerance = 1e-5,
  double beta1 = 0.9,
  double beta2 = 0.999,
  double epsilon = 1e-8,
  double momentum = 0.9,
}) {
  if (!start.x.isFinite ||
      !start.y.isFinite ||
      !learningRate.isFinite ||
      !tolerance.isFinite ||
      learningRate <= 0 ||
      tolerance <= 0) {
    return Trajectory(
      start: start,
      points: const [],
      status: OptimizerStatus.diverged,
      message: 'Invalid starting point or optimizer configuration.',
      optimizer: optimizer,
    );
  }

  final maxIt = math.max(1, maxIterations);
  var p = start;
  var velocity = const Point2(0, 0);
  var m = const Point2(0, 0);
  var v = const Point2(0, 0);

  final initLoss = landscape.f(p);
  final initGrad = gradientNorm(landscape.gradient(p));
  final points = <OptimizerPoint>[
    OptimizerPoint(
      x: p.x,
      y: p.y,
      loss: initLoss.isFinite ? initLoss : double.infinity,
      gradNorm: initGrad,
    ),
  ];
  var status = OptimizerStatus.maxIterations;
  var message =
      'Stopped after $maxIt iterations; the gradient tolerance was not reached.';

  for (var t = 1; t <= maxIt; t++) {
    final g = landscape.gradient(p);
    final gNorm = gradientNorm(g);
    final curLoss = landscape.f(p);
    if (!gNorm.isFinite || !curLoss.isFinite) {
      status = OptimizerStatus.diverged;
      message =
          'The loss or gradient became non-finite; the run stopped safely.';
      break;
    }
    if (gNorm <= tolerance) {
      status = landscape.id == LandscapeId.saddle
          ? OptimizerStatus.stationaryPoint
          : OptimizerStatus.converged;
      message = landscape.id == LandscapeId.saddle
          ? 'Gradient is small at a stationary point. This saddle function has no global minimum.'
          : 'Gradient norm is below tolerance. On a non-convex surface this need not be the global minimum.';
      break;
    }

    late Point2 next;
    if (optimizer == OptimizerId.gd) {
      next = Point2(p.x - learningRate * g.x, p.y - learningRate * g.y);
    } else if (optimizer == OptimizerId.momentum) {
      velocity = Point2(
        momentum * velocity.x + g.x,
        momentum * velocity.y + g.y,
      );
      next = Point2(
        p.x - learningRate * velocity.x,
        p.y - learningRate * velocity.y,
      );
    } else {
      m = Point2(
        beta1 * m.x + (1 - beta1) * g.x,
        beta1 * m.y + (1 - beta1) * g.y,
      );
      v = Point2(
        beta2 * v.x + (1 - beta2) * g.x * g.x,
        beta2 * v.y + (1 - beta2) * g.y * g.y,
      );
      final b1t = 1.0 - math.pow(beta1, t);
      final b2t = 1.0 - math.pow(beta2, t);
      final mHatX = m.x / b1t;
      final mHatY = m.y / b1t;
      final vHatX = v.x / b2t;
      final vHatY = v.y / b2t;
      next = Point2(
        p.x - learningRate * mHatX / (math.sqrt(vHatX) + epsilon),
        p.y - learningRate * mHatY / (math.sqrt(vHatY) + epsilon),
      );
    }

    if (!next.x.isFinite ||
        !next.y.isFinite ||
        math.max(next.x.abs(), next.y.abs()) > 1e6) {
      status = OptimizerStatus.diverged;
      message =
          'The next update became non-finite or exceeded the safety boundary. Try a smaller learning rate.';
      break;
    }

    p = Point2(next.x.clamp(-1e6, 1e6), next.y.clamp(-1e6, 1e6));
    final loss = landscape.f(p);
    final nextNorm = gradientNorm(landscape.gradient(p));
    if (!loss.isFinite || !nextNorm.isFinite) {
      status = OptimizerStatus.diverged;
      message =
          'The updated point produced a non-finite loss or gradient; the run stopped safely.';
      break;
    }
    points.add(OptimizerPoint(x: p.x, y: p.y, loss: loss, gradNorm: nextNorm));
    if (nextNorm <= tolerance) {
      status = landscape.id == LandscapeId.saddle
          ? OptimizerStatus.stationaryPoint
          : OptimizerStatus.converged;
      message = landscape.id == LandscapeId.saddle
          ? 'Gradient is small at a stationary point. A saddle is not a local minimum.'
          : 'Gradient norm is below tolerance. On a non-convex surface, the result may be a local minimum.';
      break;
    }
  }

  return Trajectory(
    start: start,
    points: points,
    status: status,
    message: message,
    optimizer: optimizer,
  );
}

String optimizerStatusLabel(OptimizerStatus status) => switch (status) {
      OptimizerStatus.converged => 'Converged to a stationary point',
      OptimizerStatus.stationaryPoint =>
        'Stationary point (not necessarily a minimum)',
      OptimizerStatus.maxIterations => 'Iteration limit reached',
      OptimizerStatus.diverged => 'Stopped: unstable or non-finite update',
    };

String ma5Fmt(double? n, [int d = 4]) {
  if (n == null || !n.isFinite) return '—';
  final clean = n.abs() < 0.5 * math.pow(10, -d) ? 0.0 : n;
  if (clean == clean.roundToDouble()) return clean.toInt().toString();
  return clean
      .toStringAsFixed(d)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}
