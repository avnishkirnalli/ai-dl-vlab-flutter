import 'dart:math' as math;

enum Ml2DistanceMetric { euclidean, manhattan }

enum Ml2VotingMethod { equal, distance }

typedef Ml2Random = double Function();

class Ml2Point {
  final int id;
  final double x;
  final double y;
  final int label;

  const Ml2Point({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
  });
}

class Ml2Query {
  final double x;
  final double y;

  const Ml2Query({required this.x, required this.y});
}

class Ml2Split {
  final List<Ml2Point> train;
  final List<Ml2Point> test;

  const Ml2Split({required this.train, required this.test});
}

class Ml2StandardizedData {
  final List<List<double>> values;
  final List<double> mean;
  final List<double> deviation;

  const Ml2StandardizedData({
    required this.values,
    required this.mean,
    required this.deviation,
  });
}

class Ml2Neighbor {
  final Ml2Point point;
  final double distance;

  const Ml2Neighbor({required this.point, required this.distance});
}

class Ml2Prediction {
  final int label;
  final List<Ml2Point> neighbors;

  const Ml2Prediction({required this.label, required this.neighbors});
}

class Ml2KAccuracy {
  final int k;
  final double train;
  final double test;

  const Ml2KAccuracy({
    required this.k,
    required this.train,
    required this.test,
  });
}

Ml2Random createMl2Random(int seed) {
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

Ml2Random createMl2NormalRandom(Ml2Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml2Point> makeMl2Dataset({
  int samplesPerClass = 45,
  double noise = 0.22,
  int seed = 321,
  Ml2Random? random,
}) {
  final normal = createMl2NormalRandom(random ?? createMl2Random(seed));
  final samples = <Ml2Point>[];

  for (var index = 0; index < samplesPerClass; index++) {
    for (final label in [0, 1]) {
      final theta = math.pi * index / (samplesPerClass - 1);
      final x = label == 0 ? math.cos(theta) : 1 - math.cos(theta);
      final y = label == 0 ? math.sin(theta) : 0.5 - math.sin(theta);
      samples.add(
        Ml2Point(
          id: label * samplesPerClass + index,
          x: x + normal() * noise,
          y: y + normal() * noise,
          label: label,
        ),
      );
    }
  }

  return samples;
}

Ml2Split splitMl2Data(
  List<Ml2Point> points, {
  double testFraction = 0.25,
  int seed = 551,
  Ml2Random? random,
}) {
  final nextRandom = random ?? createMl2Random(seed);
  final train = <Ml2Point>[];
  final test = <Ml2Point>[];

  for (final label in [0, 1]) {
    final classPoints = points.where((point) => point.label == label).toList();
    for (var index = classPoints.length - 1; index > 0; index--) {
      final swapIndex = (nextRandom() * (index + 1)).floor();
      final current = classPoints[index];
      classPoints[index] = classPoints[swapIndex];
      classPoints[swapIndex] = current;
    }
    final testCount = math
        .max(1, (classPoints.length * testFraction).floor())
        .toInt();
    test.addAll(classPoints.take(testCount));
    train.addAll(classPoints.skip(testCount));
  }

  return Ml2Split(train: train, test: test);
}

Ml2StandardizedData standardizeMl2Points(
  List<Ml2Point> points, {
  bool enabled = true,
}) {
  if (!enabled || points.isEmpty) {
    return Ml2StandardizedData(
      values: [
        for (final point in points) [point.x, point.y],
      ],
      mean: const [0, 0],
      deviation: const [1, 1],
    );
  }

  final mean = [
    points.fold<double>(0, (sum, point) => sum + point.x) / points.length,
    points.fold<double>(0, (sum, point) => sum + point.y) / points.length,
  ];
  final deviation = [
    math.sqrt(
      points.fold<double>(0, (sum, point) {
            final difference = point.x - mean[0];
            return sum + difference * difference;
          }) /
          points.length,
    ),
    math.sqrt(
      points.fold<double>(0, (sum, point) {
            final difference = point.y - mean[1];
            return sum + difference * difference;
          }) /
          points.length,
    ),
  ];
  if (deviation[0] == 0) deviation[0] = 1;
  if (deviation[1] == 0) deviation[1] = 1;

  return Ml2StandardizedData(
    values: [
      for (final point in points)
        [
          (point.x - mean[0]) / deviation[0],
          (point.y - mean[1]) / deviation[1],
        ],
    ],
    mean: mean,
    deviation: deviation,
  );
}

Ml2Prediction classifyMl2({
  required List<Ml2Point> training,
  required Ml2Query query,
  required int k,
  required Ml2DistanceMetric metric,
  required Ml2VotingMethod voting,
  required bool scaling,
}) {
  if (training.isEmpty) {
    return const Ml2Prediction(label: 0, neighbors: []);
  }

  final standardized = standardizeMl2Points(training, enabled: scaling);
  final queryValues = scaling
      ? [
          (query.x - standardized.mean[0]) / standardized.deviation[0],
          (query.y - standardized.mean[1]) / standardized.deviation[1],
        ]
      : [query.x, query.y];
  final distances = <(Ml2Point, double, int)>[];

  for (var index = 0; index < training.length; index++) {
    final differenceX = (standardized.values[index][0] - queryValues[0]).abs();
    final differenceY = (standardized.values[index][1] - queryValues[1]).abs();
    final distance = metric == Ml2DistanceMetric.euclidean
        ? math.sqrt(differenceX * differenceX + differenceY * differenceY)
        : differenceX + differenceY;
    distances.add((training[index], distance, index));
  }
  distances.sort((first, second) {
    final byDistance = first.$2.compareTo(second.$2);
    return byDistance != 0 ? byDistance : first.$3.compareTo(second.$3);
  });

  final neighborCount = k <= 0 ? 0 : math.min(k, distances.length).toInt();
  final neighbors = [
    for (final item in distances.take(neighborCount))
      Ml2Neighbor(point: item.$1, distance: item.$2),
  ];
  final exact = neighbors.where((neighbor) => neighbor.distance < 1e-10);
  final voters = voting == Ml2VotingMethod.distance && exact.isNotEmpty
      ? exact
      : neighbors;
  final votes = [0.0, 0.0];
  for (final neighbor in voters) {
    final weight = voting == Ml2VotingMethod.distance && exact.isEmpty
        ? 1 / (neighbor.distance < 1e-10 ? 1e-10 : neighbor.distance)
        : 1.0;
    votes[neighbor.point.label] += weight;
  }

  return Ml2Prediction(
    label: votes[1] > votes[0] ? 1 : 0,
    neighbors: [for (final neighbor in neighbors) neighbor.point],
  );
}

double ml2Accuracy({
  required List<Ml2Point> training,
  required List<Ml2Point> testing,
  required int k,
  required Ml2DistanceMetric metric,
  required Ml2VotingMethod voting,
  required bool scaling,
}) {
  if (testing.isEmpty) return 0;
  var correct = 0;
  for (final point in testing) {
    final prediction = classifyMl2(
      training: training,
      query: Ml2Query(x: point.x, y: point.y),
      k: k,
      metric: metric,
      voting: voting,
      scaling: scaling,
    );
    if (prediction.label == point.label) correct++;
  }
  return correct / testing.length;
}

List<Ml2KAccuracy> ml2AccuracyByK({
  required List<Ml2Point> training,
  required List<Ml2Point> testing,
  required Ml2DistanceMetric metric,
  required Ml2VotingMethod voting,
  required bool scaling,
  int maximumK = 15,
}) {
  return [
    for (var k = 1; k <= maximumK; k++)
      Ml2KAccuracy(
        k: k,
        train: ml2Accuracy(
          training: training,
          testing: training,
          k: k,
          metric: metric,
          voting: voting,
          scaling: scaling,
        ),
        test: ml2Accuracy(
          training: training,
          testing: testing,
          k: k,
          metric: metric,
          voting: voting,
          scaling: scaling,
        ),
      ),
  ];
}

String formatMl2Percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
