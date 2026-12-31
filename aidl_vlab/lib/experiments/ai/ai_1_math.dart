import 'dart:math' as math;

enum Ai1ViewMode { tree, grid }

enum Ai1Algo {
  bfs('BFS — Breadth-First (FIFO Queue)', 'BFS'),
  dfs('DFS — Depth-First (LIFO Stack)', 'DFS'),
  astar('A* — Informed (f = g + h)', 'A*');

  const Ai1Algo(this.label, this.shortLabel);
  final String label;
  final String shortLabel;
}

enum Ai1Heuristic {
  manhattan('Manhattan (|dx| + |dy|)'),
  euclidean('Euclidean (√(dx² + dy²))');

  const Ai1Heuristic(this.label);
  final String label;
}

enum Ai1Tool { wall, start, goal }

enum Ai1GridPreset { barrier, maze, open }

/* -------------------------------------------------------------------------- */
/*                               TREE SEARCH DATA                             */
/* -------------------------------------------------------------------------- */

class TreeEdge {
  const TreeEdge(this.id, this.cost);
  final String id;
  final int cost;
}

class TreeNodeDef {
  const TreeNodeDef({
    required this.id,
    required this.x,
    required this.y,
    required this.h,
    required this.children,
  });

  final String id;
  final double x;
  final double y;
  final int h;
  final List<TreeEdge> children;
}

const Map<String, TreeNodeDef> ai1TreeNodes = {
  'S': TreeNodeDef(
    id: 'S',
    x: 260,
    y: 36,
    h: 7,
    children: [TreeEdge('A', 2), TreeEdge('B', 4), TreeEdge('C', 3)],
  ),
  'A': TreeNodeDef(
    id: 'A',
    x: 100,
    y: 118,
    h: 6,
    children: [TreeEdge('D', 3), TreeEdge('E', 5)],
  ),
  'B': TreeNodeDef(
    id: 'B',
    x: 260,
    y: 118,
    h: 4,
    children: [TreeEdge('F', 2), TreeEdge('H', 4)],
  ),
  'C': TreeNodeDef(
    id: 'C',
    x: 420,
    y: 118,
    h: 5,
    children: [TreeEdge('I', 6), TreeEdge('J', 3)],
  ),
  'D': TreeNodeDef(id: 'D', x: 52, y: 206, h: 5, children: []),
  'E': TreeNodeDef(id: 'E', x: 148, y: 206, h: 3, children: [TreeEdge('G', 4)]),
  'F': TreeNodeDef(id: 'F', x: 222, y: 206, h: 2, children: [TreeEdge('G', 2)]),
  'H': TreeNodeDef(id: 'H', x: 304, y: 206, h: 3, children: []),
  'I': TreeNodeDef(id: 'I', x: 382, y: 206, h: 4, children: []),
  'J': TreeNodeDef(id: 'J', x: 462, y: 206, h: 2, children: [TreeEdge('G', 3)]),
  'G': TreeNodeDef(id: 'G', x: 260, y: 286, h: 0, children: []),
};

class TreeFrontierItem {
  const TreeFrontierItem({
    required this.id,
    required this.g,
    required this.h,
    required this.f,
    required this.parent,
  });

  final String id;
  final int g;
  final int h;
  final int f;
  final String? parent;
}

class TreeSearchState {
  const TreeSearchState({
    required this.frontier,
    required this.explored,
    required this.parentMap,
    required this.gMap,
    required this.current,
    required this.path,
    required this.done,
    required this.found,
    required this.log,
  });

  final List<TreeFrontierItem> frontier;
  final List<String> explored;
  final Map<String, String?> parentMap;
  final Map<String, int> gMap;
  final String? current;
  final List<String> path;
  final bool done;
  final bool found;
  final String log;
}

TreeSearchState initTreeSearch() {
  final sh = ai1TreeNodes['S']!.h;
  return TreeSearchState(
    frontier: [TreeFrontierItem(id: 'S', g: 0, h: sh, f: sh, parent: null)],
    explored: const [],
    parentMap: const {'S': null},
    gMap: const {'S': 0},
    current: null,
    path: const [],
    done: false,
    found: false,
    log: 'Initialized frontier with Start node S (g=0, h=7, f=7).',
  );
}

TreeSearchState stepTreeSearch(TreeSearchState state, Ai1Algo algo) {
  if (state.done || state.frontier.isEmpty) {
    return TreeSearchState(
      frontier: state.frontier,
      explored: state.explored,
      parentMap: state.parentMap,
      gMap: state.gMap,
      current: state.current,
      path: state.path,
      done: true,
      found: state.found,
      log: state.log,
    );
  }

  final frontier = List<TreeFrontierItem>.from(state.frontier);
  TreeFrontierItem picked;

  if (algo == Ai1Algo.bfs) {
    picked = frontier.removeAt(0);
  } else if (algo == Ai1Algo.dfs) {
    picked = frontier.removeLast();
  } else {
    var bestIdx = 0;
    for (var i = 1; i < frontier.length; i++) {
      if (frontier[i].f < frontier[bestIdx].f) bestIdx = i;
    }
    picked = frontier.removeAt(bestIdx);
  }

  if (state.explored.contains(picked.id)) {
    return TreeSearchState(
      frontier: frontier,
      explored: state.explored,
      parentMap: state.parentMap,
      gMap: state.gMap,
      current: state.current,
      path: state.path,
      done: state.done,
      found: state.found,
      log: 'Skipped ${picked.id} because it is already in the explored set.',
    );
  }

  final explored = [...state.explored, picked.id];
  final parentMap = Map<String, String?>.from(state.parentMap)
    ..[picked.id] = picked.parent;
  final gMap = Map<String, int>.from(state.gMap)..[picked.id] = picked.g;

  if (picked.id == 'G') {
    final path = <String>[];
    String? cur = 'G';
    while (cur != null) {
      path.add(cur);
      cur = parentMap[cur];
    }
    final ordered = path.reversed.toList();
    return TreeSearchState(
      frontier: frontier,
      explored: explored,
      parentMap: parentMap,
      gMap: gMap,
      current: 'G',
      path: ordered,
      done: true,
      found: true,
      log:
          'Goal G reached! Path: ${ordered.join(' → ')} with total cost g = ${picked.g}.',
    );
  }

  final children = ai1TreeNodes[picked.id]!.children;
  final toPush = algo == Ai1Algo.dfs ? children.reversed.toList() : children;
  final addedLabels = <String>[];

  for (final edge in toPush) {
    if (explored.contains(edge.id)) continue;
    final ng = picked.g + edge.cost;
    final nh = ai1TreeNodes[edge.id]!.h;
    final nf = ng + nh;
    final existingIdx = frontier.indexWhere((item) => item.id == edge.id);

    if (algo == Ai1Algo.astar) {
      if (existingIdx == -1) {
        frontier.add(
          TreeFrontierItem(id: edge.id, g: ng, h: nh, f: nf, parent: picked.id),
        );
        addedLabels.add('${edge.id}(f=$nf)');
      } else if (ng < frontier[existingIdx].g) {
        frontier[existingIdx] = TreeFrontierItem(
          id: edge.id,
          g: ng,
          h: nh,
          f: nf,
          parent: picked.id,
        );
        addedLabels.add('${edge.id}*(f=$nf)');
      }
    } else if (existingIdx == -1) {
      frontier.add(
        TreeFrontierItem(id: edge.id, g: ng, h: nh, f: nf, parent: picked.id),
      );
      addedLabels.add(edge.id);
    }
  }

  final structureName = algo == Ai1Algo.bfs
      ? 'Queue'
      : algo == Ai1Algo.dfs
          ? 'Stack'
          : 'Priority Queue';
  final log = addedLabels.isNotEmpty
      ? 'Expanded ${picked.id} (g=${picked.g}). Added ${addedLabels.join(', ')} to $structureName.'
      : 'Expanded ${picked.id} (g=${picked.g}). Leaf node — no new children added.';

  return TreeSearchState(
    frontier: frontier,
    explored: explored,
    parentMap: parentMap,
    gMap: gMap,
    current: picked.id,
    path: const [],
    done: frontier.isEmpty,
    found: false,
    log: log,
  );
}

/* -------------------------------------------------------------------------- */
/*                               GRID SEARCH DATA                             */
/* -------------------------------------------------------------------------- */

class GridCoord {
  const GridCoord(this.r, this.c);
  final int r;
  final int c;

  @override
  bool operator ==(Object other) =>
      other is GridCoord && other.r == r && other.c == c;

  @override
  int get hashCode => Object.hash(r, c);
}

const int ai1GridRows = 10;
const int ai1GridCols = 16;

String gridKey(int r, int c) => '$r,$c';

const List<List<int>> _dirs = [
  [-1, 0],
  [0, 1],
  [1, 0],
  [0, -1],
];

Set<String> makeBarrierPreset() {
  final walls = <String>{};
  for (var r = 2; r <= 7; r++) {
    walls.add(gridKey(r, 8));
  }
  for (var c = 5; c <= 8; c++) {
    walls.add(gridKey(2, c));
    walls.add(gridKey(7, c));
  }
  return walls;
}

Set<String> makeMazePreset() {
  final walls = <String>{};
  for (var r = 0; r < 7; r++) {
    walls.add(gridKey(r, 4));
  }
  for (var r = 3; r < ai1GridRows; r++) {
    walls.add(gridKey(r, 7));
  }
  for (var r = 0; r < 7; r++) {
    walls.add(gridKey(r, 11));
  }
  for (var c = 12; c < 14; c++) {
    walls.add(gridKey(4, c));
  }
  return walls;
}

class GridSearchState {
  const GridSearchState({
    required this.frontier,
    required this.explored,
    required this.parent,
    required this.gScore,
    required this.path,
    required this.done,
    required this.found,
  });

  final List<String> frontier;
  final Set<String> explored;
  final Map<String, String?> parent;
  final Map<String, int> gScore;
  final List<String> path;
  final bool done;
  final bool found;
}

GridSearchState initGridSearch(GridCoord start) {
  final sk = gridKey(start.r, start.c);
  return GridSearchState(
    frontier: [sk],
    explored: const {},
    parent: {sk: null},
    gScore: {sk: 0},
    path: const [],
    done: false,
    found: false,
  );
}

double heuristicCost(GridCoord a, GridCoord b, Ai1Heuristic heuristic) {
  final dr = (a.r - b.r).abs().toDouble();
  final dc = (a.c - b.c).abs().toDouble();
  return heuristic == Ai1Heuristic.manhattan
      ? dr + dc
      : math.sqrt(dr * dr + dc * dc);
}

GridSearchState stepGridSearch(
  GridSearchState state,
  Ai1Algo algo,
  Ai1Heuristic heuristic,
  GridCoord goal,
  Set<String> walls,
) {
  if (state.done || state.frontier.isEmpty) {
    return GridSearchState(
      frontier: state.frontier,
      explored: state.explored,
      parent: state.parent,
      gScore: state.gScore,
      path: state.path,
      done: true,
      found: state.found,
    );
  }

  final frontier = List<String>.from(state.frontier);
  final explored = Set<String>.from(state.explored);
  final parent = Map<String, String?>.from(state.parent);
  final gScore = Map<String, int>.from(state.gScore);

  String currentKey;
  if (algo == Ai1Algo.bfs) {
    currentKey = frontier.removeAt(0);
  } else if (algo == Ai1Algo.dfs) {
    currentKey = frontier.removeLast();
  } else {
    var bestIdx = 0;
    var bestF = double.infinity;
    for (var i = 0; i < frontier.length; i++) {
      final parts = frontier[i].split(',');
      final r = int.parse(parts[0]);
      final c = int.parse(parts[1]);
      final g = gScore[frontier[i]]?.toDouble() ?? double.infinity;
      final f = g + heuristicCost(GridCoord(r, c), goal, heuristic);
      if (f < bestF) {
        bestF = f;
        bestIdx = i;
      }
    }
    currentKey = frontier.removeAt(bestIdx);
  }

  if (explored.contains(currentKey)) {
    return GridSearchState(
      frontier: frontier,
      explored: explored,
      parent: parent,
      gScore: gScore,
      path: const [],
      done: frontier.isEmpty,
      found: false,
    );
  }

  explored.add(currentKey);
  final goalKey = gridKey(goal.r, goal.c);
  if (currentKey == goalKey) {
    final path = <String>[];
    String? curr = goalKey;
    while (curr != null) {
      path.add(curr);
      curr = parent[curr];
    }
    return GridSearchState(
      frontier: frontier,
      explored: explored,
      parent: parent,
      gScore: gScore,
      path: path.reversed.toList(),
      done: true,
      found: true,
    );
  }

  final parts = currentKey.split(',');
  final cr = int.parse(parts[0]);
  final cc = int.parse(parts[1]);
  final currG = gScore[currentKey] ?? 0;

  for (final d in _dirs) {
    final nr = cr + d[0];
    final nc = cc + d[1];
    if (nr < 0 || nr >= ai1GridRows || nc < 0 || nc >= ai1GridCols) continue;
    final nk = gridKey(nr, nc);
    if (walls.contains(nk) || explored.contains(nk)) continue;

    final nextG = currG + 1;
    if (algo == Ai1Algo.astar) {
      final prevG = gScore[nk];
      if (prevG == null || nextG < prevG) {
        gScore[nk] = nextG;
        parent[nk] = currentKey;
        if (!frontier.contains(nk)) frontier.add(nk);
      }
    } else if (!frontier.contains(nk)) {
      gScore[nk] = nextG;
      parent[nk] = currentKey;
      frontier.add(nk);
    }
  }

  return GridSearchState(
    frontier: frontier,
    explored: explored,
    parent: parent,
    gScore: gScore,
    path: const [],
    done: frontier.isEmpty,
    found: false,
  );
}
