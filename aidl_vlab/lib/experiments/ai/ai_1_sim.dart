import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/sim_kit.dart';
import 'ai_1_math.dart';

/// Interactive Flutter simulation for AI-1: Search Algorithms Visualizer (BFS, DFS & A*).
class Ai1Simulation extends StatefulWidget {
  const Ai1Simulation({super.key});

  @override
  State<Ai1Simulation> createState() => _Ai1SimulationState();
}

class _Ai1SimulationState extends State<Ai1Simulation> {
  Ai1ViewMode _viewMode = Ai1ViewMode.tree;
  Ai1Algo _algo = Ai1Algo.bfs;
  Ai1Heuristic _heuristic = Ai1Heuristic.manhattan;
  bool _running = false;
  int _speedMs = 450;
  Timer? _timer;

  // Tree state
  TreeSearchState _treeSearch = initTreeSearch();

  // Grid state
  Ai1Tool _tool = Ai1Tool.wall;
  GridCoord _start = const GridCoord(4, 2);
  GridCoord _goal = const GridCoord(4, 13);
  Set<String> _walls = makeBarrierPreset();
  GridSearchState _gridSearch = initGridSearch(const GridCoord(4, 2));

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    if (_running) {
      setState(() => _running = false);
    }
  }

  void _resetCurrent([GridCoord? nextStart]) {
    _timer?.cancel();
    _timer = null;
    final s = nextStart ?? _start;
    setState(() {
      _running = false;
      _treeSearch = initTreeSearch();
      _gridSearch = initGridSearch(s);
    });
  }

  void _stepOnce() {
    setState(() {
      if (_viewMode == Ai1ViewMode.tree) {
        _treeSearch = stepTreeSearch(_treeSearch, _algo);
      } else {
        _gridSearch =
            stepGridSearch(_gridSearch, _algo, _heuristic, _goal, _walls);
      }
    });
  }

  void _toggleRun() {
    if (_running) {
      _stopTimer();
      return;
    }
    final isDone =
        _viewMode == Ai1ViewMode.tree ? _treeSearch.done : _gridSearch.done;
    if (isDone) {
      _resetCurrent();
    }
    setState(() => _running = true);
    final delay = _viewMode == Ai1ViewMode.tree
        ? math.max(250, _speedMs)
        : math.min(140, (_speedMs / 6).round());
    _timer = Timer.periodic(Duration(milliseconds: delay), (_) {
      if (!mounted) return;
      if (_viewMode == Ai1ViewMode.tree) {
        if (_treeSearch.done) {
          _stopTimer();
          return;
        }
        final next = stepTreeSearch(_treeSearch, _algo);
        setState(() => _treeSearch = next);
        if (next.done) _stopTimer();
      } else {
        if (_gridSearch.done) {
          _stopTimer();
          return;
        }
        final next =
            stepGridSearch(_gridSearch, _algo, _heuristic, _goal, _walls);
        setState(() => _gridSearch = next);
        if (next.done) _stopTimer();
      }
    });
  }

  void _handleCellTap(int r, int c) {
    final k = gridKey(r, c);
    final isStart = r == _start.r && c == _start.c;
    final isGoal = r == _goal.r && c == _goal.c;
    if (_tool == Ai1Tool.start) {
      if (isGoal || _walls.contains(k)) return;
      final next = GridCoord(r, c);
      _start = next;
      _resetCurrent(next);
      return;
    }
    if (_tool == Ai1Tool.goal) {
      if (isStart || _walls.contains(k)) return;
      setState(() => _goal = GridCoord(r, c));
      _resetCurrent();
      return;
    }
    if (isStart || isGoal) return;
    final nextWalls = Set<String>.from(_walls);
    if (nextWalls.contains(k)) {
      nextWalls.remove(k);
    } else {
      nextWalls.add(k);
    }
    _walls = nextWalls;
    _resetCurrent();
  }

  void _loadGridPreset(Ai1GridPreset preset) {
    const nextStart = GridCoord(4, 2);
    const nextGoal = GridCoord(4, 13);
    _timer?.cancel();
    _timer = null;
    setState(() {
      _running = false;
      _start = nextStart;
      _goal = nextGoal;
      if (preset == Ai1GridPreset.barrier) {
        _walls = makeBarrierPreset();
      } else if (preset == Ai1GridPreset.maze) {
        _walls = makeMazePreset();
      } else {
        _walls = <String>{};
      }
      _gridSearch = initGridSearch(nextStart);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDone =
        _viewMode == Ai1ViewMode.tree ? _treeSearch.done : _gridSearch.done;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI-1 · Interactive Search Visualizer',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Use Tree Mode to see how Queue (BFS), Stack (DFS), and Priority Queue (A*) expand nodes, or Grid Mode to test walls and heuristics.',
                style: TextStyle(
                    fontSize: 12.5, height: 1.4, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ChipBtn(
                    label: 'Tree Mode',
                    selected: _viewMode == Ai1ViewMode.tree,
                    onTap: () {
                      _stopTimer();
                      setState(() => _viewMode = Ai1ViewMode.tree);
                    },
                  ),
                  _ChipBtn(
                    label: 'Grid Mode (Maze)',
                    selected: _viewMode == Ai1ViewMode.grid,
                    onTap: () {
                      _stopTimer();
                      setState(() => _viewMode = Ai1ViewMode.grid);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ALGORITHM',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<Ai1Algo>(
                initialValue: _algo,
                isExpanded: true,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
                items: [
                  for (final a in Ai1Algo.values)
                    DropdownMenuItem(
                      value: a,
                      child: Text(a.label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13)),
                    ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  _algo = v;
                  _resetCurrent();
                },
              ),
              const SizedBox(height: 10),
              if (_viewMode == Ai1ViewMode.grid) ...[
                const Text(
                  'HEURISTIC (A* ONLY)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<Ai1Heuristic>(
                  initialValue: _heuristic,
                  isExpanded: true,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  items: [
                    for (final h in Ai1Heuristic.values)
                      DropdownMenuItem(
                        value: h,
                        child: Text(h.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13)),
                      ),
                  ],
                  onChanged: _algo == Ai1Algo.astar
                      ? (v) {
                          if (v == null) return;
                          _heuristic = v;
                          _resetCurrent();
                        }
                      : null,
                ),
                const SizedBox(height: 10),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Text(
                    _algo == Ai1Algo.bfs
                        ? 'BFS pops the oldest node in the Queue (level by level).'
                        : _algo == Ai1Algo.dfs
                            ? 'DFS pops the newest node on the Stack (deepest branch first).'
                            : 'A* pops the node with smallest f(n) = g(n) + h(n).',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SimSlider(
                label: 'Animation Speed',
                value: _speedMs.toDouble(),
                min: 150,
                max: 900,
                divisions: 15,
                format: (v) => '${v.round()} ms',
                onChanged: (v) => setState(() => _speedMs = v.round()),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _toggleRun,
                    icon: Icon(
                      _running
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    label: Text(_running
                        ? 'Pause'
                        : isDone
                            ? 'Run Again'
                            : 'Auto Run'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.maroon,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _running ? null : _stepOnce,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.maroon,
                      side: const BorderSide(color: AppColors.maroon),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Step 1 Node'),
                  ),
                  OutlinedButton(
                    onPressed: () => _resetCurrent(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.line),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_viewMode == Ai1ViewMode.tree)
          ..._buildTreeView()
        else
          ..._buildGridView(),
      ],
    );
  }

  List<Widget> _buildTreeView() {
    final sortedFrontier = _algo == Ai1Algo.astar
        ? (List<TreeFrontierItem>.from(_treeSearch.frontier)
          ..sort((a, b) => a.f.compareTo(b.f)))
        : _treeSearch.frontier;
    final treePathCost =
        _treeSearch.found ? (_treeSearch.gMap['G'] ?? 0) : null;

    return [
      _CardBox(
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 520 / 320,
              child: CustomPaint(
                painter: _TreeSearchPainter(state: _treeSearch),
              ),
            ),
            const SizedBox(height: 8),
            const Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                _LegendDot(
                    color: Color(0xFFBAE6FD),
                    border: Color(0xFF0284C7),
                    label: 'Frontier'),
                _LegendDot(
                    color: Color(0xFFF59E0B),
                    border: Color(0xFFB45309),
                    label: 'Current'),
                _LegendDot(
                    color: Color(0xFFFECDD3),
                    border: Color(0xFFBE123C),
                    label: 'Explored'),
                _LegendDot(
                    color: AppColors.maroon,
                    border: AppColors.maroonDark,
                    label: 'Final Path'),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEADBD4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'STEP EXPLANATION',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.maroon,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _treeSearch.log,
              style: const TextStyle(
                  fontSize: 13, height: 1.4, color: AppColors.ink),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _algo == Ai1Algo.bfs
                  ? 'FRONTIER (FIFO QUEUE)'
                  : _algo == Ai1Algo.dfs
                      ? 'FRONTIER (LIFO STACK)'
                      : 'FRONTIER (PRIORITY QUEUE)',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            if (sortedFrontier.isEmpty)
              const Text('Empty',
                  style: TextStyle(fontSize: 12, color: AppColors.muted))
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final item in sortedFrontier)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF7DD3FC)),
                      ),
                      child: Text(
                        _algo == Ai1Algo.astar
                            ? '${item.id} (f=${item.f})'
                            : '${item.id} (g=${item.g})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                          color: Color(0xFF0C4A6E),
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            const Text(
              'EXPLORED ORDER',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _treeSearch.explored.isNotEmpty
                  ? _treeSearch.explored.join(' → ')
                  : 'None yet',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _MetricGrid(
        items: [
          _MetricItem(
            label: 'Nodes Expanded',
            value: '${_treeSearch.explored.length}',
            color: AppColors.maroon,
          ),
          _MetricItem(
            label: 'Path Cost',
            value: treePathCost != null ? '$treePathCost' : '—',
            color: AppColors.ink,
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildGridView() {
    final pathSet = _gridSearch.path.toSet();
    final frontierSet = _gridSearch.frontier.toSet();
    final pathLength =
        _gridSearch.found ? math.max(0, _gridSearch.path.length - 1) : 0;

    return [
      _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChipBtn(
                  label: 'Draw Walls',
                  selected: _tool == Ai1Tool.wall,
                  onTap: () => setState(() => _tool = Ai1Tool.wall),
                ),
                _ChipBtn(
                  label: 'Move Start',
                  selected: _tool == Ai1Tool.start,
                  onTap: () => setState(() => _tool = Ai1Tool.start),
                ),
                _ChipBtn(
                  label: 'Move Goal',
                  selected: _tool == Ai1Tool.goal,
                  onTap: () => setState(() => _tool = Ai1Tool.goal),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => _loadGridPreset(Ai1GridPreset.barrier),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: AppColors.line),
                    foregroundColor: AppColors.ink,
                  ),
                  child: const Text('U-Barrier'),
                ),
                OutlinedButton(
                  onPressed: () => _loadGridPreset(Ai1GridPreset.maze),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: AppColors.line),
                    foregroundColor: AppColors.ink,
                  ),
                  child: const Text('Maze'),
                ),
                OutlinedButton(
                  onPressed: () => _loadGridPreset(Ai1GridPreset.open),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: AppColors.line),
                    foregroundColor: AppColors.ink,
                  ),
                  child: const Text('Clear Walls'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7E5E4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD6D3D1)),
                ),
                child: Column(
                  children: [
                    for (var r = 0; r < ai1GridRows; r++)
                      Row(
                        children: [
                          for (var c = 0; c < ai1GridCols; c++)
                            _buildGridCell(r, c, pathSet, frontierSet),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _MetricGrid(
        items: [
          _MetricItem(
            label: 'Nodes Explored',
            value: '${_gridSearch.explored.length}',
            color: AppColors.maroon,
          ),
          _MetricItem(
            label: 'Frontier Size',
            value: '${_gridSearch.frontier.length}',
            color: AppColors.ink,
          ),
          _MetricItem(
            label: 'Path Length',
            value: _gridSearch.done
                ? (_gridSearch.found ? '$pathLength steps' : 'No path')
                : '—',
            color: AppColors.ink,
          ),
          _MetricItem(
            label: 'Path Cost',
            value: _gridSearch.done
                ? (_gridSearch.found ? '$pathLength' : '∞')
                : '—',
            color: AppColors.ink,
          ),
        ],
      ),
    ];
  }

  Widget _buildGridCell(
    int r,
    int c,
    Set<String> pathSet,
    Set<String> frontierSet,
  ) {
    final k = gridKey(r, c);
    final isStart = r == _start.r && c == _start.c;
    final isGoal = r == _goal.r && c == _goal.c;
    final isWall = _walls.contains(k);
    final isPath = pathSet.contains(k);
    final isExplored = _gridSearch.explored.contains(k);
    final isFrontier = frontierSet.contains(k);

    var bg = Colors.white;
    var label = '';
    var textColor = Colors.white;
    if (isStart) {
      bg = const Color(0xFF059669);
      label = 'S';
    } else if (isGoal) {
      bg = const Color(0xFFF59E0B);
      label = 'G';
    } else if (isWall) {
      bg = const Color(0xFF1E293B);
    } else if (isPath) {
      bg = AppColors.maroon;
    } else if (isExplored) {
      bg = const Color(0xFFFECDD3);
      textColor = AppColors.ink;
    } else if (isFrontier) {
      bg = const Color(0xFFBAE6FD);
      textColor = AppColors.ink;
    }

    return GestureDetector(
      onTap: () => _handleCellTap(r, c),
      child: Container(
        width: 24,
        height: 24,
        margin: const EdgeInsets.all(1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(3),
        ),
        child: label.isEmpty
            ? null
            : Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
      ),
    );
  }
}

class _TreeSearchPainter extends CustomPainter {
  const _TreeSearchPainter({required this.state});
  final TreeSearchState state;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 520.0;
    final sy = size.height / 320.0;
    final scale = math.min(sx, sy);

    Offset pt(double x, double y) => Offset(x * sx, y * sy);

    final frontierIds = state.frontier.map((f) => f.id).toSet();
    final exploredIds = state.explored.toSet();
    final pathIds = state.path.toSet();

    // Edges + cost labels
    for (final node in ai1TreeNodes.values) {
      for (final edge in node.children) {
        final child = ai1TreeNodes[edge.id]!;
        final inPath = pathIds.contains(node.id) &&
            pathIds.contains(child.id) &&
            state.parentMap[child.id] == node.id;

        final p1 = pt(node.x, node.y);
        final p2 = pt(child.x, child.y);
        final edgePaint = Paint()
          ..color = inPath ? AppColors.maroon : const Color(0xFFCBD5E1)
          ..strokeWidth = inPath ? 3.2 : 1.6;
        canvas.drawLine(p1, p2, edgePaint);

        final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
        canvas.drawCircle(mid, 8.5 * scale, Paint()..color = AppColors.cream);
        _drawText(
          canvas,
          '${edge.cost}',
          mid,
          color: const Color(0xFF475569),
          fontSize: math.max(8, 10 * scale),
          center: true,
        );
      }
    }

    // Nodes
    for (final node in ai1TreeNodes.values) {
      final isPath = pathIds.contains(node.id);
      final isCurrent = state.current == node.id;
      final isExplored = exploredIds.contains(node.id);
      final isFrontier = frontierIds.contains(node.id);

      var fill = Colors.white;
      var stroke = const Color(0xFF64748B);
      var textColor = const Color(0xFF1E293B);

      if (isPath) {
        fill = AppColors.maroon;
        stroke = AppColors.maroonDark;
        textColor = Colors.white;
      } else if (isCurrent) {
        fill = const Color(0xFFF59E0B);
        stroke = const Color(0xFFB45309);
        textColor = Colors.white;
      } else if (isExplored) {
        fill = const Color(0xFFFECDD3);
        stroke = const Color(0xFFBE123C);
      } else if (isFrontier) {
        fill = const Color(0xFFBAE6FD);
        stroke = const Color(0xFF0284C7);
      }

      final center = pt(node.x, node.y);
      final r = math.max(10.0, 19.0 * scale);
      canvas.drawCircle(center, r, Paint()..color = fill);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      _drawText(
        canvas,
        node.id,
        center,
        color: textColor,
        fontSize: math.max(9, 12.5 * scale),
        bold: true,
        center: true,
      );
      _drawText(
        canvas,
        'h=${node.h}',
        Offset(center.dx + r + 3, center.dy - 5),
        color: const Color(0xFF64748B),
        fontSize: math.max(7.5, 9.5 * scale),
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset pos, {
    required Color color,
    required double fontSize,
    bool bold = false,
    bool center = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final offset = center
        ? Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2)
        : pos;
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _TreeSearchPainter oldDelegate) =>
      oldDelegate.state != state;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.border,
    required this.label,
  });

  final Color color;
  final Color border;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: border),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      ],
    );
  }
}

class _ChipBtn extends StatelessWidget {
  const _ChipBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.maroon,
      backgroundColor: AppColors.cream,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.ink,
      ),
      side: BorderSide(color: selected ? AppColors.maroon : AppColors.line),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _MetricItem {
  const _MetricItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});
  final List<_MetricItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colCount =
            items.length <= 2 ? 2 : (constraints.maxWidth >= 500 ? 4 : 2);
        const gap = 8.0;
        final itemWidth =
            (constraints.maxWidth - gap * (colCount - 1)) / colCount;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: itemWidth,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          item.value,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: item.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}
