import 'dart:math' as math;

typedef Ml5Random = double Function();

class Ml5Point {
  final int id;
  final double x;
  final double y;

  const Ml5Point({required this.id, required this.x, required this.y});
}

class Ml5Vector {
  final double x;
  final double y;

  const Ml5Vector(this.x, this.y);
}

class Ml5Analysis {
  final Ml5Vector mean;
  final List<List<double>> covariance;
  final List<double> eigenvalues;
  final Ml5Vector first;
  final Ml5Vector second;
  final List<double> explained;

  const Ml5Analysis({
    required this.mean,
    required this.covariance,
    required this.eigenvalues,
    required this.first,
    required this.second,
    required this.explained,
  });
}

Ml5Random createMl5Random(int seed) {
  var state = seed & 0xffffffff;

  int imul(int first, int second) => (first * second) & 0xffffffff;

  return () {
    state = (state + 0x6d2b79f5) & 0xffffffff;
    var value = state;
    value = imul(value ^ (value >> 15), value | 1);
    value ^= (value + imul(value ^ (value >> 7), value | 61)) & 0xffffffff;
    return ((value ^ (value >> 14)) & 0xffffffff) / 4294967296.0;
  };
}

Ml5Random createMl5NormalRandom(Ml5Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml5Point> makeMl5Cloud(
  int count,
  double angleDegrees,
  double spreadRatio,
  int seed, {
  int startId = 0,
  Ml5Random? random,
}) {
  if (count < 0) {
    throw ArgumentError.value(count, 'count', 'Must not be negative.');
  }
  final normal = createMl5NormalRandom(random ?? createMl5Random(seed));
  final angle = angleDegrees * math.pi / 180;
  final cosine = math.cos(angle);
  final sine = math.sin(angle);

  return [
    for (var index = 0; index < count; index++)
      () {
        final along = normal() * 1.45;
        final across = normal() * 1.45 * spreadRatio;
        return Ml5Point(
          id: startId + index,
          x: cosine * along - sine * across,
          y: sine * along + cosine * across,
        );
      }(),
  ];
}

Ml5Analysis analyzeMl5Points(List<Ml5Point> points) {
  if (points.length < 2) {
    throw ArgumentError.value(
      points.length,
      'points.length',
      'At least two points are required to estimate covariance.',
    );
  }
  final mean = Ml5Vector(
    points.fold<double>(0, (sum, point) => sum + point.x) / points.length,
    points.fold<double>(0, (sum, point) => sum + point.y) / points.length,
  );
  final covariance = [
    [0.0, 0.0],
    [0.0, 0.0],
  ];
  for (final point in points) {
    final x = point.x - mean.x;
    final y = point.y - mean.y;
    covariance[0][0] += x * x;
    covariance[0][1] += x * y;
    covariance[1][0] += x * y;
    covariance[1][1] += y * y;
  }
  for (var row = 0; row < 2; row++) {
    for (var column = 0; column < 2; column++) {
      covariance[row][column] /= points.length - 1;
    }
  }

  final a = covariance[0][0];
  final b = covariance[0][1];
  final d = covariance[1][1];
  final root = math.sqrt((a - d) * (a - d) + 4 * b * b);
  final eigenvalues = [
    math.max(0, (a + d + root) / 2).toDouble(),
    math.max(0, (a + d - root) / 2).toDouble(),
  ];

  late Ml5Vector first;
  if (b.abs() > 1e-10) {
    final rawX = eigenvalues[0] - d;
    final rawY = b;
    final length = math.sqrt(rawX * rawX + rawY * rawY);
    first = Ml5Vector(rawX / length, rawY / length);
  } else {
    first = a >= d ? const Ml5Vector(1, 0) : const Ml5Vector(0, 1);
  }
  final second = Ml5Vector(-first.y, first.x);
  final totalVariance = eigenvalues[0] + eigenvalues[1];
  final explained = totalVariance > 0
      ? [for (final value in eigenvalues) value / totalVariance]
      : const [0.5, 0.5];

  return Ml5Analysis(
    mean: mean,
    covariance: covariance,
    eigenvalues: eigenvalues,
    first: first,
    second: second,
    explained: explained,
  );
}

double dotMl5(Ml5Vector first, Ml5Vector second) {
  return first.x * second.x + first.y * second.y;
}

List<Ml5Vector> projectMl5OntoFirstComponent(
  List<Ml5Point> points,
  Ml5Analysis analysis,
) {
  return [
    for (final point in points)
      () {
        final centered = Ml5Vector(
          point.x - analysis.mean.x,
          point.y - analysis.mean.y,
        );
        final score = dotMl5(centered, analysis.first);
        return Ml5Vector(
          analysis.mean.x + score * analysis.first.x,
          analysis.mean.y + score * analysis.first.y,
        );
      }(),
  ];
}

double calculateMl5ReconstructionError(
  List<Ml5Point> points,
  List<Ml5Vector> projections,
) {
  if (points.length != projections.length) {
    throw ArgumentError('Every point must have one projected coordinate.');
  }
  if (points.isEmpty) return 0;
  var error = 0.0;
  for (var index = 0; index < points.length; index++) {
    final dx = points[index].x - projections[index].x;
    final dy = points[index].y - projections[index].y;
    error += dx * dx + dy * dy;
  }
  return error / points.length;
}

String formatMl5Percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
