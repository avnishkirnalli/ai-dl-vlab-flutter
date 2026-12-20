enum Sc6NetworkType { dhn, bam }

class Sc6RecallResult {
  final List<int> recalled;
  final List<List<int>> steps;
  final int iterations;
  final List<List<int>> weightMatrix;
  final List<double> energies;
  final bool converged;

  const Sc6RecallResult({
    required this.recalled,
    required this.steps,
    required this.iterations,
    required this.weightMatrix,
    required this.energies,
    required this.converged,
  });
}

const List<int> sc6DefaultPattern1 = [1, -1, 1, -1];
const List<int> sc6DefaultPattern2 = [-1, 1, -1, 1];
const List<int> sc6DefaultTestPattern = [1, -1, 1, 1];

/// Hebbian outer-product weight matrix with zero diagonal for DHN.
List<List<int>> sc6ComputeWeightMatrix(List<int> p1, List<int> p2) {
  final n = p1.length;
  final w = List.generate(n, (_) => List<int>.filled(n, 0));
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      if (i != j) {
        w[i][j] = p1[i] * p1[j] + p2[i] * p2[j];
      }
    }
  }
  return w;
}

/// Hopfield Lyapunov energy E = -0.5 * sum_{i,j} W_ij * s_i * s_j.
double sc6HopfieldEnergy(List<List<int>> w, List<int> state) {
  var sum = 0.0;
  for (var i = 0; i < state.length; i++) {
    for (var j = 0; j < state.length; j++) {
      sum += w[i][j] * state[i] * state[j];
    }
  }
  return -0.5 * sum;
}

/// Exact DHN & BAM recall matching `sc6sim.tsx`.
Sc6RecallResult sc6TrainAndRecall({
  required Sc6NetworkType type,
  required List<int> pattern1,
  required List<int> pattern2,
  required List<int> testPattern,
  int maxIterations = 10,
}) {
  final w = sc6ComputeWeightMatrix(pattern1, pattern2);
  final steps = <List<int>>[];
  final energies = <double>[];

  if (type == Sc6NetworkType.dhn) {
    final n = pattern1.length;
    var current = List<int>.from(testPattern);
    steps.add(List<int>.from(current));
    energies.add(sc6HopfieldEnergy(w, current));
    var iter = 0;
    var converged = false;

    while (!converged && iter < maxIterations) {
      final next = List<int>.from(current);
      converged = true;
      for (var i = 0; i < n; i++) {
        var sum = 0;
        for (var j = 0; j < n; j++) {
          sum += w[i][j] * current[j];
        }
        next[i] = sum >= 0 ? 1 : -1;
        if (next[i] != current[i]) converged = false;
      }
      current = next;
      steps.add(List<int>.from(current));
      energies.add(sc6HopfieldEnergy(w, current));
      iter++;
    }

    return Sc6RecallResult(
      recalled: current,
      steps: steps,
      iterations: iter,
      weightMatrix: w,
      energies: energies,
      converged: converged,
    );
  } else {
    var score1 = 0;
    var score2 = 0;
    for (var i = 0; i < testPattern.length; i++) {
      score1 += testPattern[i] * pattern1[i];
      score2 += testPattern[i] * pattern2[i];
    }
    final result = List<int>.from(score1 >= score2 ? pattern1 : pattern2);
    steps.add(List<int>.from(testPattern));
    steps.add(result);
    energies.add(sc6HopfieldEnergy(w, testPattern));
    energies.add(sc6HopfieldEnergy(w, result));

    return Sc6RecallResult(
      recalled: result,
      steps: steps,
      iterations: 1,
      weightMatrix: w,
      energies: energies,
      converged: true,
    );
  }
}

bool sc6PatternsEqual(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
