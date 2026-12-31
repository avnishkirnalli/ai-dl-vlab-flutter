import 'dart:math' as math;

const int ai5GridSize = 5;
const List<String> ai5Actions = ['Up', 'Right', 'Down', 'Left'];
const List<String> ai5Arrows = ['↑', '→', '↓', '←'];
const List<List<int>> ai5Deltas = [
  [-1, 0],
  [0, 1],
  [1, 0],
  [0, -1],
];

const (int, int) ai5Start = (0, 0);
const (int, int) ai5Goal = (4, 4);
const Set<String> ai5Hazards = {'1,3', '3,1'};
const Set<String> ai5Walls = {'1,1', '2,3'};
const double ai5StepReward = -0.1;
const double ai5GoalReward = 10.0;
const double ai5HazardReward = -10.0;

String ai5Key(int r, int c) => '$r,$c';

List<List<List<double>>> createEmptyQTable() {
  return List.generate(
    ai5GridSize,
    (_) => List.generate(ai5GridSize, (_) => List<double>.filled(4, 0.0)),
  );
}

List<List<List<double>>> cloneQTable(List<List<List<double>>> q) {
  return [
    for (final row in q) [for (final cell in row) List<double>.from(cell)],
  ];
}

int bestQAction(List<double> qValues) {
  var best = 0;
  for (var i = 1; i < qValues.length; i++) {
    if (qValues[i] > qValues[best]) best = i;
  }
  return best;
}

double maxQValue(List<double> qValues) {
  var m = qValues[0];
  for (var i = 1; i < qValues.length; i++) {
    if (qValues[i] > m) m = qValues[i];
  }
  return m;
}

double minQValue(List<double> qValues) {
  var m = qValues[0];
  for (var i = 1; i < qValues.length; i++) {
    if (qValues[i] < m) m = qValues[i];
  }
  return m;
}

class Ai5StepResult {
  const Ai5StepResult({
    required this.nr,
    required this.nc,
    required this.reward,
    required this.terminal,
    required this.slipped,
  });

  final int nr;
  final int nc;
  final double reward;
  final bool terminal;
  final bool slipped;
}

Ai5StepResult stepAi5Env(
  int r,
  int c,
  int action,
  double slipProb,
  math.Random rng,
) {
  var actualAction = action;
  var slipped = false;
  if (rng.nextDouble() < slipProb) {
    slipped = true;
    final perp = action % 2 == 0 ? [1, 3] : [0, 2];
    actualAction = perp[rng.nextDouble() < 0.5 ? 0 : 1];
  }

  final dr = ai5Deltas[actualAction][0];
  final dc = ai5Deltas[actualAction][1];
  var nr = r + dr;
  var nc = c + dc;
  if (nr < 0 ||
      nr >= ai5GridSize ||
      nc < 0 ||
      nc >= ai5GridSize ||
      ai5Walls.contains(ai5Key(nr, nc))) {
    nr = r;
    nc = c;
  }

  final nk = ai5Key(nr, nc);
  if (nr == ai5Goal.$1 && nc == ai5Goal.$2) {
    return Ai5StepResult(
      nr: nr,
      nc: nc,
      reward: ai5GoalReward,
      terminal: true,
      slipped: slipped,
    );
  }
  if (ai5Hazards.contains(nk)) {
    return Ai5StepResult(
      nr: nr,
      nc: nc,
      reward: ai5HazardReward,
      terminal: true,
      slipped: slipped,
    );
  }
  return Ai5StepResult(
    nr: nr,
    nc: nc,
    reward: ai5StepReward,
    terminal: false,
    slipped: slipped,
  );
}

class Ai5LastUpdate {
  const Ai5LastUpdate({
    required this.s,
    required this.a,
    required this.mode,
    required this.slipped,
    required this.r,
    required this.sNext,
    required this.oldQ,
    required this.maxNextQ,
    required this.newQ,
  });

  final String s;
  final String a;
  final String mode;
  final bool slipped;
  final double r;
  final String sNext;
  final double oldQ;
  final double maxNextQ;
  final double newQ;
}

double computeQUpdate({
  required double oldQ,
  required double reward,
  required double maxNextQ,
  required double alpha,
  required double gamma,
  required bool terminal,
}) {
  final target = terminal ? reward : reward + gamma * maxNextQ;
  return oldQ + alpha * (target - oldQ);
}

Set<String> computeGreedyPath(List<List<List<double>>> qTable) {
  final path = <String>{};
  var r = ai5Start.$1;
  var c = ai5Start.$2;
  for (var i = 0; i < 20; i++) {
    final k = ai5Key(r, c);
    if (path.contains(k)) break;
    path.add(k);
    if (r == ai5Goal.$1 && c == ai5Goal.$2) break;
    if (ai5Hazards.contains(k)) break;
    final qs = qTable[r][c];
    if (maxQValue(qs) == 0 && minQValue(qs) == 0) break;
    final act = bestQAction(qs);
    final nr = r + ai5Deltas[act][0];
    final nc = c + ai5Deltas[act][1];
    if (nr < 0 ||
        nr >= ai5GridSize ||
        nc < 0 ||
        nc >= ai5GridSize ||
        ai5Walls.contains(ai5Key(nr, nc))) {
      break;
    }
    r = nr;
    c = nc;
  }
  return path;
}

class Ai5TrainResult {
  const Ai5TrainResult({
    required this.qTable,
    required this.newReturns,
    required this.lastUpdate,
  });

  final List<List<List<double>>> qTable;
  final List<double> newReturns;
  final Ai5LastUpdate? lastUpdate;
}

Ai5TrainResult trainQlearningEpisodes({
  required List<List<List<double>>> currentQ,
  required int count,
  required double alpha,
  required double gamma,
  required double epsilon,
  required double slip,
  math.Random? rng,
  Ai5LastUpdate? fallbackLastUpdate,
}) {
  final random = rng ?? math.Random();
  final q = cloneQTable(currentQ);
  final newReturns = <double>[];
  Ai5LastUpdate? latestUpdate = fallbackLastUpdate;

  for (var ep = 0; ep < count; ep++) {
    var r = ai5Start.$1;
    var c = ai5Start.$2;
    var totalReturn = 0.0;

    for (var step = 0; step < 60; step++) {
      final exploring = random.nextDouble() < epsilon;
      final action = exploring ? random.nextInt(4) : bestQAction(q[r][c]);
      final stepRes = stepAi5Env(r, c, action, slip, random);
      totalReturn += stepRes.reward;

      final oldQ = q[r][c][action];
      final maxNextQ = stepRes.terminal ? 0.0 : maxQValue(q[stepRes.nr][stepRes.nc]);
      final newQ = computeQUpdate(
        oldQ: oldQ,
        reward: stepRes.reward,
        maxNextQ: maxNextQ,
        alpha: alpha,
        gamma: gamma,
        terminal: stepRes.terminal,
      );
      q[r][c][action] = newQ;

      if (ep == count - 1) {
        latestUpdate = Ai5LastUpdate(
          s: '($r,$c)',
          a: ai5Actions[action],
          mode: exploring ? 'Explore' : 'Exploit',
          slipped: stepRes.slipped,
          r: stepRes.reward,
          sNext: '(${stepRes.nr},${stepRes.nc})',
          oldQ: oldQ,
          maxNextQ: maxNextQ,
          newQ: newQ,
        );
      }

      r = stepRes.nr;
      c = stepRes.nc;
      if (stepRes.terminal) break;
    }

    newReturns.add(double.parse(totalReturn.toStringAsFixed(2)));
  }

  return Ai5TrainResult(
    qTable: q,
    newReturns: newReturns,
    lastUpdate: latestUpdate,
  );
}
