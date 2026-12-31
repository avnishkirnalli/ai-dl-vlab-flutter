import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/sim_kit.dart';
import 'ai_5_math.dart';

/// Interactive Flutter simulation for AI-5: Q-learning Gridworld.
class Ai5Simulation extends StatefulWidget {
  const Ai5Simulation({super.key});

  @override
  State<Ai5Simulation> createState() => _Ai5SimulationState();
}

class _Ai5SimulationState extends State<Ai5Simulation> {
  final math.Random _rng = math.Random();

  List<List<List<double>>> _qTable = createEmptyQTable();
  double _alpha = 0.5;
  double _gamma = 0.9;
  double _epsilon = 0.2;
  double _slip = 0.1;
  List<double> _returns = [];
  (int, int) _selectedCell = (0, 0);
  Ai5LastUpdate? _lastUpdate;

  // Live single-step agent state
  (int, int) _agentPos = ai5Start;
  double _liveReturn = 0.0;

  void _stepOneMove() {
    final (r, c) = _agentPos;
    final q = cloneQTable(_qTable);
    final exploring = _rng.nextDouble() < _epsilon;
    final action = exploring ? _rng.nextInt(4) : bestQAction(q[r][c]);
    final stepRes = stepAi5Env(r, c, action, _slip, _rng);

    final oldQ = q[r][c][action];
    final maxNextQ = stepRes.terminal ? 0.0 : maxQValue(q[stepRes.nr][stepRes.nc]);
    final newQ = computeQUpdate(
      oldQ: oldQ,
      reward: stepRes.reward,
      maxNextQ: maxNextQ,
      alpha: _alpha,
      gamma: _gamma,
      terminal: stepRes.terminal,
    );
    q[r][c][action] = newQ;

    final nextReturn = _liveReturn + stepRes.reward;
    setState(() {
      _qTable = q;
      _selectedCell = (r, c);
      _lastUpdate = Ai5LastUpdate(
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
      if (stepRes.terminal) {
        _returns = [..._returns, double.parse(nextReturn.toStringAsFixed(2))];
        _agentPos = ai5Start;
        _liveReturn = 0.0;
      } else {
        _agentPos = (stepRes.nr, stepRes.nc);
        _liveReturn = nextReturn;
      }
    });
  }

  void _trainEpisodes(int count) {
    final res = trainQlearningEpisodes(
      currentQ: _qTable,
      count: count,
      alpha: _alpha,
      gamma: _gamma,
      epsilon: _epsilon,
      slip: _slip,
      rng: _rng,
      fallbackLastUpdate: _lastUpdate,
    );
    setState(() {
      _qTable = res.qTable;
      _returns = [..._returns, ...res.newReturns];
      _lastUpdate = res.lastUpdate;
      _agentPos = ai5Start;
      _liveReturn = 0.0;
    });
  }

  void _resetAll() {
    setState(() {
      _qTable = createEmptyQTable();
      _returns = [];
      _lastUpdate = null;
      _agentPos = ai5Start;
      _liveReturn = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final greedyPath = computeGreedyPath(_qTable);
    final selectedQs = _qTable[_selectedCell.$1][_selectedCell.$2];
    final avgRecent = _returns.isEmpty
        ? null
        : _returns
                .sublist(math.max(0, _returns.length - 20))
                .reduce((a, b) => a + b) /
            math.min(20, _returns.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardBox(
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI-5 · Interactive Q-learning Simulation',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Step 1 move to watch individual Q-updates, or train 100/500 episodes to see the greedy policy converge to Goal (+10) while avoiding Pits (−10).',
                style: TextStyle(
                    fontSize: 12.5, height: 1.4, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SimSlider(
                label: 'Learning rate (α)',
                value: _alpha,
                min: 0.05,
                max: 1.0,
                divisions: 19,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _alpha = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Discount (γ)',
                value: _gamma,
                min: 0.1,
                max: 0.99,
                divisions: 89,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _gamma = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Exploration (ε)',
                value: _epsilon,
                min: 0.0,
                max: 1.0,
                divisions: 20,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _epsilon = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Slip probability',
                value: _slip,
                min: 0.0,
                max: 0.4,
                divisions: 8,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _slip = v),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _stepOneMove,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.maroon,
                      side: const BorderSide(color: AppColors.maroon, width: 1.5),
                      backgroundColor: const Color(0xFFFFF7F2),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Step 1 Move'),
                  ),
                  FilledButton(
                    onPressed: () => _trainEpisodes(100),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.maroon,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Train 100 Episodes'),
                  ),
                  FilledButton(
                    onPressed: () => _trainEpisodes(500),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.maroonDark,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Train 500 Episodes'),
                  ),
                  OutlinedButton(
                    onPressed: _resetAll,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.line),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Reset Q-Table'),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      '5×5 GRIDWORLD (VALUE & POLICY)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.maroon,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Agent (${_agentPos.$1},${_agentPos.$2})',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF075985),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: ai5GridSize * ai5GridSize,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: ai5GridSize,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (context, idx) {
                  final r = idx ~/ ai5GridSize;
                  final c = idx % ai5GridSize;
                  final k = ai5Key(r, c);
                  final isStart = r == ai5Start.$1 && c == ai5Start.$2;
                  final isGoal = r == ai5Goal.$1 && c == ai5Goal.$2;
                  final isHazard = ai5Hazards.contains(k);
                  final isWall = ai5Walls.contains(k);
                  final isAgent = r == _agentPos.$1 && c == _agentPos.$2;
                  final isSelected =
                      r == _selectedCell.$1 && c == _selectedCell.$2;
                  final onPath = greedyPath.contains(k);
                  final qs = _qTable[r][c];
                  final maxQ = maxQValue(qs);
                  final minQ = minQValue(qs);
                  final bestAct = bestQAction(qs);

                  Color bg = Colors.white;
                  if (isWall) {
                    bg = const Color(0xFF1E293B);
                  } else if (isGoal) {
                    bg = const Color(0xFF059669);
                  } else if (isHazard) {
                    bg = const Color(0xFFBE123C);
                  } else if (maxQ > 0) {
                    bg = const Color(0xFFECFDF5);
                  } else if (maxQ < 0) {
                    bg = const Color(0xFFFFF1F2);
                  }

                  final borderColor = isAgent
                      ? const Color(0xFF0284C7)
                      : isSelected
                          ? AppColors.maroon
                          : (onPath && !isGoal && !isHazard)
                              ? AppColors.maroon
                              : const Color(0xFFD6D3D1);
                  final borderWidth =
                      (isAgent || isSelected || (onPath && !isGoal && !isHazard))
                          ? 2.0
                          : 1.0;

                  return GestureDetector(
                    onTap: isWall
                        ? null
                        : () => setState(() => _selectedCell = (r, c)),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: borderColor, width: borderWidth),
                      ),
                      child: Stack(
                        children: [
                          if (isAgent)
                            const Positioned(
                              right: 4,
                              top: 4,
                              child: CircleAvatar(
                                radius: 4,
                                backgroundColor: Color(0xFF0284C7),
                              ),
                            ),
                          Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: isWall
                                    ? const Text(
                                        'WALL',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      )
                                    : isGoal
                                        ? const Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'GOAL',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              Text(
                                                '+10',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          )
                                        : isHazard
                                            ? const Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'PIT',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                  Text(
                                                    '-10',
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ],
                                              )
                                            : Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    (maxQ == 0 && minQ == 0)
                                                        ? '·'
                                                        : ai5Arrows[bestAct],
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: AppColors.maroon,
                                                    ),
                                                  ),
                                                  Text(
                                                    maxQ.toStringAsFixed(1),
                                                    style: const TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFF334155),
                                                    ),
                                                  ),
                                                  if (isStart)
                                                    const Text(
                                                      'START',
                                                      style: TextStyle(
                                                        fontSize: 7.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            Color(0xFF047857),
                                                      ),
                                                    ),
                                                ],
                                              ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Blue dot = live agent · Arrows = best learned move · Maroon border = greedy path.',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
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
                'AVERAGE RETURN PER EPISODE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              AspectRatio(
                aspectRatio: 320 / 140,
                child: CustomPaint(
                  painter: _ReturnsChartPainter(returns: _returns),
                ),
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
                'CELL (${_selectedCell.$1}, ${_selectedCell.$2}) ACTION Q-VALUES',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 6.0;
                  final w = (constraints.maxWidth - gap * 3) / 4;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (var i = 0; i < 4; i++)
                        SizedBox(
                          width: w,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8, horizontal: 4),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Column(
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${ai5Arrows[i]} ${ai5Actions[i]}',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    selectedQs[i].toStringAsFixed(2),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'monospace',
                                      color: AppColors.ink,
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
              ),
            ],
          ),
        ),
        if (_lastUpdate != null) ...[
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
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.maroon,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        _lastUpdate!.mode,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (_lastUpdate!.slipped)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'Slipped!',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    Text(
                      '${_lastUpdate!.s} → ${_lastUpdate!.sNext} (${_lastUpdate!.a}, r=${_lastUpdate!.r})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Q(${_lastUpdate!.s}, ${_lastUpdate!.a}) ← ${_lastUpdate!.oldQ.toStringAsFixed(2)} + ${_alpha.toStringAsFixed(2)} × [${_lastUpdate!.r} + ${_gamma.toStringAsFixed(2)} × ${_lastUpdate!.maxNextQ.toStringAsFixed(2)} − ${_lastUpdate!.oldQ.toStringAsFixed(2)}] = ${_lastUpdate!.newQ.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final colCount = constraints.maxWidth >= 460 ? 3 : 2;
            const gap = 8.0;
            final w = (constraints.maxWidth - gap * (colCount - 1)) / colCount;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                _StatTile(
                    width: w,
                    label: 'Episodes Trained',
                    value: '${_returns.length}',
                    color: AppColors.maroon),
                _StatTile(
                    width: w,
                    label: 'Latest Return',
                    value: _returns.isNotEmpty
                        ? _returns.last.toStringAsFixed(2)
                        : '—',
                    color: AppColors.ink),
                _StatTile(
                    width: w,
                    label: 'Avg (Last 20)',
                    value: avgRecent != null
                        ? avgRecent.toStringAsFixed(2)
                        : '—',
                    color: AppColors.ink),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ReturnsChartPainter extends CustomPainter {
  const _ReturnsChartPainter({required this.returns});
  final List<double> returns;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 32.0;
    const rightPad = 14.0;
    const topPad = 14.0;
    const bottomPad = 22.0;
    final plotW = size.width - leftPad - rightPad;
    final plotH = size.height - topPad - bottomPad;

    final axisPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.2;
    canvas.drawLine(
        Offset(leftPad, topPad), Offset(leftPad, topPad + plotH), axisPaint);
    canvas.drawLine(Offset(leftPad, topPad + plotH),
        Offset(leftPad + plotW, topPad + plotH), axisPaint);

    if (returns.isEmpty) {
      final tp = TextPainter(
        text: const TextSpan(
          text: 'Step or train episodes to plot returns',
          style: TextStyle(fontSize: 11, color: AppColors.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(leftPad + (plotW - tp.width) / 2, topPad + (plotH - tp.height) / 2),
      );
      return;
    }

    final windowSize = math.max(1, returns.length ~/ 40);
    final sampled = <double>[];
    for (var i = 0; i < returns.length; i += windowSize) {
      final end = math.min(i + windowSize, returns.length);
      var sum = 0.0;
      for (var j = i; j < end; j++) {
        sum += returns[j];
      }
      sampled.add(sum / (end - i));
    }

    if (sampled.length == 1) {
      canvas.drawLine(
        Offset(leftPad, topPad + plotH / 2),
        Offset(leftPad + plotW, topPad + plotH / 2),
        Paint()
          ..color = AppColors.maroon
          ..strokeWidth = 2.2,
      );
    } else {
      final minVal = math.min(-12.0, sampled.reduce(math.min));
      final maxVal = math.max(10.0, sampled.reduce(math.max));
      final span = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);
      final path = Path();
      for (var i = 0; i < sampled.length; i++) {
        final x = leftPad + (i / (sampled.length - 1)) * plotW;
        final y = topPad + plotH - ((sampled[i] - minVal) / span) * plotH;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.maroon
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    final epLabel = TextPainter(
      text: TextSpan(
        text: 'Episodes (${returns.length})',
        style: const TextStyle(fontSize: 9.5, color: AppColors.muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    epLabel.paint(
      canvas,
      Offset(leftPad + (plotW - epLabel.width) / 2, topPad + plotH + 5),
    );
  }

  @override
  bool shouldRepaint(covariant _ReturnsChartPainter oldDelegate) =>
      oldDelegate.returns.length != returns.length;
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.width,
    required this.label,
    required this.value,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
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
              label.toUpperCase(),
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
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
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
