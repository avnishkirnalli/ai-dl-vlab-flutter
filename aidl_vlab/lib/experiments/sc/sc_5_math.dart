import 'dart:math' as math;

class Sc5SomNode {
  final int i; // row
  final int j; // col
  final double w0;
  final double w1;

  const Sc5SomNode({
    required this.i,
    required this.j,
    required this.w0,
    required this.w1,
  });
}

class Sc5StepResult {
  final List<List<Sc5SomNode>> grid;
  final int iteration;
  final List<double> input;
  final int bmuI;
  final int bmuJ;
  final double bmuDistance;
  final double currentLr;
  final double currentRadius;

  const Sc5StepResult({
    required this.grid,
    required this.iteration,
    required this.input,
    required this.bmuI,
    required this.bmuJ,
    required this.bmuDistance,
    required this.currentLr,
    required this.currentRadius,
  });
}

/// Exact 9-point 3-cluster dataset from `sc5sim.tsx`.
const List<List<double>> sc5DataPoints = [
  [0.2, 0.8],
  [0.3, 0.7],
  [0.25, 0.75],
  [0.7, 0.2],
  [0.8, 0.3],
  [0.75, 0.25],
  [0.5, 0.5],
  [0.45, 0.55],
  [0.55, 0.45],
];

List<List<Sc5SomNode>> sc5InitGrid(int gridSize, {int seed = 42}) {
  final rng = math.Random(seed);
  return [
    for (var i = 0; i < gridSize; i++)
      [
        for (var j = 0; j < gridSize; j++)
          Sc5SomNode(
            i: i,
            j: j,
            w0: rng.nextDouble(),
            w1: rng.nextDouble(),
          ),
      ],
  ];
}

({int i, int j, double distance}) sc5FindBmu(
  List<List<Sc5SomNode>> grid,
  List<double> input,
) {
  var minDist = double.infinity;
  var bestI = 0;
  var bestJ = 0;
  for (var i = 0; i < grid.length; i++) {
    for (var j = 0; j < grid[i].length; j++) {
      final n = grid[i][j];
      final dx = n.w0 - input[0];
      final dy = n.w1 - input[1];
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < minDist) {
        minDist = d;
        bestI = i;
        bestJ = j;
      }
    }
  }
  return (i: bestI, j: bestJ, distance: minDist);
}

Sc5StepResult sc5TrainStep({
  required List<List<Sc5SomNode>> grid,
  required int iteration,
  required int maxIterations,
  required double initialLr,
  required double initialRadius,
}) {
  final input = sc5DataPoints[iteration % sc5DataPoints.length];
  final bmu = sc5FindBmu(grid, input);
  final decay = (1.0 - iteration / maxIterations).clamp(0.0, 1.0);
  final currentLr = initialLr * decay;
  final currentRadius = initialRadius * decay;

  final nextGrid = <List<Sc5SomNode>>[];
  for (var i = 0; i < grid.length; i++) {
    final row = <Sc5SomNode>[];
    for (var j = 0; j < grid[i].length; j++) {
      final node = grid[i][j];
      final di = (bmu.i - i).toDouble();
      final dj = (bmu.j - j).toDouble();
      final gridDist = math.sqrt(di * di + dj * dj);

      if (currentRadius > 1e-6 && gridDist <= currentRadius) {
        final influence = math.exp(
          -(gridDist * gridDist) / (2 * currentRadius * currentRadius),
        );
        row.add(
          Sc5SomNode(
            i: i,
            j: j,
            w0: node.w0 + currentLr * influence * (input[0] - node.w0),
            w1: node.w1 + currentLr * influence * (input[1] - node.w1),
          ),
        );
      } else if (i == bmu.i && j == bmu.j) {
        row.add(
          Sc5SomNode(
            i: i,
            j: j,
            w0: node.w0 + currentLr * (input[0] - node.w0),
            w1: node.w1 + currentLr * (input[1] - node.w1),
          ),
        );
      } else {
        row.add(node);
      }
    }
    nextGrid.add(row);
  }

  return Sc5StepResult(
    grid: nextGrid,
    iteration: iteration + 1,
    input: input,
    bmuI: bmu.i,
    bmuJ: bmu.j,
    bmuDistance: bmu.distance,
    currentLr: currentLr,
    currentRadius: currentRadius,
  );
}

/// Average quantization error (mean Euclidean distance from data point to its BMU).
double sc5QuantizationError(List<List<Sc5SomNode>> grid) {
  var total = 0.0;
  for (final pt in sc5DataPoints) {
    total += sc5FindBmu(grid, pt).distance;
  }
  return total / sc5DataPoints.length;
}
