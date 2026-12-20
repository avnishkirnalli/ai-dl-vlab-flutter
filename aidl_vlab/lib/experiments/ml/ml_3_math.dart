import 'dart:math' as math;

enum Ml3DatasetKind { blobs, unequal, moons }

enum Ml3Initialization { random, kMeansPlusPlus }

typedef Ml3Random = double Function();

class Ml3Point {
  final int id;
  final double x;
  final double y;

  const Ml3Point({required this.id, required this.x, required this.y});
}

class Ml3Centroid {
  final double x;
  final double y;

  const Ml3Centroid({required this.x, required this.y});
}

class Ml3Snapshot {
  final List<Ml3Centroid> centroids;
  final List<int> assignments;
  final double inertia;

  const Ml3Snapshot({
    required this.centroids,
    required this.assignments,
    required this.inertia,
  });
}

Ml3Random createMl3Random(int seed) {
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

Ml3Random createMl3NormalRandom(Ml3Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml3Point> makeMl3Points({
  Ml3DatasetKind kind = Ml3DatasetKind.blobs,
  int seed = 806,
  Ml3Random? random,
}) {
  final normal = createMl3NormalRandom(random ?? createMl3Random(seed));
  final points = <Ml3Point>[];

  if (kind == Ml3DatasetKind.moons) {
    const count = 70;
    for (var index = 0; index < count; index++) {
      final angle = math.pi * index / (count - 1);
      points.add(
        Ml3Point(
          id: points.length,
          x: math.cos(angle) + normal() * 0.08,
          y: math.sin(angle) + normal() * 0.08,
        ),
      );
    }
    for (var index = 0; index < count; index++) {
      final angle = math.pi * index / (count - 1);
      points.add(
        Ml3Point(
          id: points.length,
          x: 1 - math.cos(angle) + normal() * 0.08,
          y: 0.5 - math.sin(angle) + normal() * 0.08,
        ),
      );
    }
    return points;
  }

  final groups = kind == Ml3DatasetKind.unequal
      ? const [
          (centerX: -1.1, centerY: -0.5, count: 72, spread: 0.28),
          (centerX: 1.1, centerY: 0.7, count: 40, spread: 0.38),
          (centerX: 0.2, centerY: -1.1, count: 20, spread: 0.22),
        ]
      : const [
          (centerX: -1.1, centerY: -0.5, count: 44, spread: 0.34),
          (centerX: 1.1, centerY: 0.8, count: 44, spread: 0.34),
          (centerX: 0.1, centerY: -1.2, count: 44, spread: 0.34),
        ];

  for (final group in groups) {
    for (var index = 0; index < group.count; index++) {
      points.add(
        Ml3Point(
          id: points.length,
          x: group.centerX + normal() * group.spread,
          y: group.centerY + normal() * group.spread,
        ),
      );
    }
  }
  return points;
}

double ml3SquaredDistance(
  double firstX,
  double firstY,
  double secondX,
  double secondY,
) {
  final dx = firstX - secondX;
  final dy = firstY - secondY;
  return dx * dx + dy * dy;
}

List<Ml3Centroid> initializeMl3Centroids(
  List<Ml3Point> points,
  int k,
  Ml3Initialization initialization, {
  Ml3Random? random,
}) {
  if (points.isEmpty) {
    throw ArgumentError.value(points, 'points', 'Must not be empty.');
  }
  if (k < 1 || k > points.length) {
    throw ArgumentError.value(k, 'k', 'Must be between 1 and point count.');
  }
  final nextRandom = random ?? createMl3Random(1400 + k * 31);

  if (initialization == Ml3Initialization.random) {
    final shuffled = List<Ml3Point>.of(points);
    for (var index = shuffled.length - 1; index > 0; index--) {
      final swapIndex = (nextRandom() * (index + 1)).floor();
      final current = shuffled[index];
      shuffled[index] = shuffled[swapIndex];
      shuffled[swapIndex] = current;
    }
    return [
      for (final point in shuffled.take(k)) Ml3Centroid(x: point.x, y: point.y),
    ];
  }

  final selected = <Ml3Point>[points[(nextRandom() * points.length).floor()]];
  while (selected.length < k) {
    final distances = [
      for (final point in points)
        selected
            .map(
              (centroid) =>
                  ml3SquaredDistance(point.x, point.y, centroid.x, centroid.y),
            )
            .reduce((first, second) => first < second ? first : second),
    ];
    final total = distances.fold<double>(0, (sum, distance) => sum + distance);
    if (total == 0) {
      Ml3Point? remaining;
      for (final point in points) {
        final alreadySelected = selected.any(
          (centroid) => centroid.x == point.x && centroid.y == point.y,
        );
        if (!alreadySelected) {
          remaining = point;
          break;
        }
      }
      if (remaining == null) break;
      selected.add(remaining);
      continue;
    }

    var target = nextRandom() * total;
    var chosen = points.last;
    for (var index = 0; index < points.length; index++) {
      target -= distances[index];
      if (target <= 0) {
        chosen = points[index];
        break;
      }
    }
    selected.add(chosen);
  }

  return [for (final point in selected) Ml3Centroid(x: point.x, y: point.y)];
}

List<int> assignMl3Points(List<Ml3Point> points, List<Ml3Centroid> centroids) {
  if (centroids.isEmpty) {
    throw ArgumentError.value(centroids, 'centroids', 'Must not be empty.');
  }

  return [
    for (final point in points)
      () {
        var closest = 0;
        var bestDistance = double.infinity;
        for (var index = 0; index < centroids.length; index++) {
          final centroid = centroids[index];
          final distance = ml3SquaredDistance(
            point.x,
            point.y,
            centroid.x,
            centroid.y,
          );
          if (distance < bestDistance) {
            closest = index;
            bestDistance = distance;
          }
        }
        return closest;
      }(),
  ];
}

double calculateMl3Inertia(
  List<Ml3Point> points,
  List<Ml3Centroid> centroids,
  List<int> assignments,
) {
  if (points.length != assignments.length) {
    throw ArgumentError('Every point must have one cluster assignment.');
  }
  var total = 0.0;
  for (var index = 0; index < points.length; index++) {
    final point = points[index];
    final centroid = centroids[assignments[index]];
    total += ml3SquaredDistance(point.x, point.y, centroid.x, centroid.y);
  }
  return total;
}

List<Ml3Centroid> updateMl3Centroids(
  List<Ml3Point> points,
  List<Ml3Centroid> centroids,
  List<int> assignments,
) {
  if (points.length != assignments.length) {
    throw ArgumentError('Every point must have one cluster assignment.');
  }

  return [
    for (var cluster = 0; cluster < centroids.length; cluster++)
      () {
        var count = 0;
        var sumX = 0.0;
        var sumY = 0.0;
        for (var index = 0; index < points.length; index++) {
          if (assignments[index] != cluster) continue;
          count++;
          sumX += points[index].x;
          sumY += points[index].y;
        }
        return count == 0
            ? centroids[cluster]
            : Ml3Centroid(x: sumX / count, y: sumY / count);
      }(),
  ];
}

List<Ml3Snapshot> runMl3KMeans(
  List<Ml3Point> points,
  int k,
  Ml3Initialization initialization, {
  int maximumIterations = 25,
  Ml3Random? random,
}) {
  if (maximumIterations < 0) {
    throw ArgumentError.value(
      maximumIterations,
      'maximumIterations',
      'Must not be negative.',
    );
  }
  var centroids = initializeMl3Centroids(
    points,
    k,
    initialization,
    random: random,
  );
  var assignments = assignMl3Points(points, centroids);
  final history = <Ml3Snapshot>[
    Ml3Snapshot(
      centroids: centroids,
      assignments: assignments,
      inertia: calculateMl3Inertia(points, centroids, assignments),
    ),
  ];

  for (var iteration = 0; iteration < maximumIterations; iteration++) {
    final nextCentroids = updateMl3Centroids(points, centroids, assignments);
    final nextAssignments = assignMl3Points(points, nextCentroids);
    final nextInertia = calculateMl3Inertia(
      points,
      nextCentroids,
      nextAssignments,
    );
    history.add(
      Ml3Snapshot(
        centroids: nextCentroids,
        assignments: nextAssignments,
        inertia: nextInertia,
      ),
    );

    var movement = 0.0;
    for (var index = 0; index < centroids.length; index++) {
      final centroidMovement = math.sqrt(
        ml3SquaredDistance(
          centroids[index].x,
          centroids[index].y,
          nextCentroids[index].x,
          nextCentroids[index].y,
        ),
      );
      if (centroidMovement > movement) movement = centroidMovement;
    }
    centroids = nextCentroids;
    assignments = nextAssignments;
    if (movement < 1e-4) break;
  }
  return history;
}

double calculateMl3Silhouette(List<Ml3Point> points, Ml3Snapshot snapshot) {
  if (points.length != snapshot.assignments.length) {
    throw ArgumentError('Every point must have one cluster assignment.');
  }
  final usedClusters = snapshot.assignments.toSet().toList();
  if (usedClusters.length < 2) return 0;

  var totalScore = 0.0;
  for (var index = 0; index < points.length; index++) {
    final point = points[index];
    final ownCluster = snapshot.assignments[index];
    final ownMembers = <Ml3Point>[];
    for (var memberIndex = 0; memberIndex < points.length; memberIndex++) {
      if (memberIndex != index &&
          snapshot.assignments[memberIndex] == ownCluster) {
        ownMembers.add(points[memberIndex]);
      }
    }
    if (ownMembers.isEmpty) continue;

    final within =
        ownMembers.fold<double>(
          0,
          (sum, member) =>
              sum +
              math.sqrt(
                ml3SquaredDistance(point.x, point.y, member.x, member.y),
              ),
        ) /
        ownMembers.length;
    var nearestOther = double.infinity;
    for (final cluster in usedClusters) {
      if (cluster == ownCluster) continue;
      var distanceSum = 0.0;
      var memberCount = 0;
      for (var memberIndex = 0; memberIndex < points.length; memberIndex++) {
        if (snapshot.assignments[memberIndex] != cluster) continue;
        final member = points[memberIndex];
        distanceSum += math.sqrt(
          ml3SquaredDistance(point.x, point.y, member.x, member.y),
        );
        memberCount++;
      }
      if (memberCount == 0) continue;
      final between = distanceSum / memberCount;
      if (between < nearestOther) nearestOther = between;
    }
    final denominator = math.max(nearestOther, within).toDouble();
    if (denominator > 0 && nearestOther.isFinite) {
      totalScore += (nearestOther - within) / denominator;
    }
  }
  return totalScore / points.length;
}

List<double> calculateMl3ElbowInertias(
  List<Ml3Point> points,
  Ml3Initialization initialization, {
  int maximumClusters = 8,
}) {
  return [
    for (var k = 1; k <= maximumClusters; k++)
      runMl3KMeans(
        points,
        k,
        initialization,
        maximumIterations: 20,
      ).last.inertia,
  ];
}
