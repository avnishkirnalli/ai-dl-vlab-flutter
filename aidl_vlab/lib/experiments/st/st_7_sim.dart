import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_7_math.dart';

const Color _lowColor = Color(0xFF1C7ED6);
const Color _highColor = Color(0xFFD9480F);

/// Interactive 2^k Factorial Design of Experiments simulation for ST-7.
class St7Simulation extends StatefulWidget {
  const St7Simulation({super.key});

  @override
  State<St7Simulation> createState() => _St7SimulationState();
}

class _St7SimulationState extends State<St7Simulation> {
  int _factorCount = 2;
  int _replicates = 3;
  double _noiseSd = 1.5;
  double _intercept = 50;
  int _seed = 2026;
  late Map<String, double> _effects;
  String _pairA = 'A';
  String _pairB = 'B';
  bool _showHigherOrder = false;

  @override
  void initState() {
    super.initState();
    _effects = st7DefaultEffects(_factorNames);
  }

  List<St7FactorSpec> get _factors => st7InitialFactors.sublist(0, _factorCount);
  List<String> get _factorNames => _factors.map((f) => f.name).toList();

  void _changeFactorCount(int count) {
    setState(() {
      _factorCount = count;
      final names = _factorNames;
      _effects = st7DefaultEffects(names);
      _pairA = names[0];
      _pairB = names[1];
      _showHigherOrder = false;
    });
  }

  void _reset() {
    setState(() {
      _factorCount = 2;
      _replicates = 3;
      _noiseSd = 1.5;
      _intercept = 50;
      _seed = 2026;
      _effects = st7DefaultEffects(const ['A', 'B']);
      _pairA = 'A';
      _pairB = 'B';
      _showHigherOrder = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final names = _factorNames;
    final terms = st7FactorialTerms(names);
    final displayedTerms =
        _showHigherOrder ? terms : terms.where((t) => t.length <= 2).toList();
    final pairA = names.contains(_pairA) ? _pairA : names[0];
    final pairB =
        (names.contains(_pairB) && _pairB != pairA) ? _pairB : names[1];

    final config = St7DesignConfig(
      factors: _factors,
      replicates: _replicates,
      noiseSd: _noiseSd,
      seed: _seed,
      intercept: _intercept,
      effects: _effects,
    );

    final runs = st7GenerateFactorialDesign(config);
    final anova = st7AnalyzeFactorial(runs, names, _replicates);
    final mainEffects = st7AggregateMainEffects(runs, names);
    final interactionRows = st7AggregateInteraction(runs, pairA, pairB);
    final simpleLow = interactionRows[0].high - interactionRows[0].low;
    final simpleHigh = interactionRows[1].high - interactionRows[1].low;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSetupCard(terms, displayedTerms),
        const SizedBox(height: 12),
        _buildKpiRow(runs.length, anova),
        const SizedBox(height: 12),
        _buildMainEffectsCard(mainEffects),
        const SizedBox(height: 12),
        _buildInteractionCard(names, pairA, pairB, interactionRows),
        const SizedBox(height: 12),
        _buildAnovaCard(anova),
        const SizedBox(height: 12),
        _buildOfatCard(pairA, pairB, simpleLow, simpleHigh),
        const SizedBox(height: 12),
        _buildRunSheetCard(runs),
      ],
    );
  }

  Widget _buildSetupCard(List<String> terms, List<String> displayedTerms) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '01  DESIGN SETUP & TRUE MODEL',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in const [2, 3, 4])
                ChoiceChip(
                  label: Text('$k factors (${1 << k})'),
                  selected: _factorCount == k,
                  onSelected: (_) => _changeFactorCount(k),
                  selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _factorCount == k ? AppColors.maroon : AppColors.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SimSlider(
            label: 'Baseline response (β₀)',
            value: _intercept,
            min: 0,
            max: 100,
            divisions: 100,
            format: (v) => st7Fmt(v, 0),
            onChanged: (v) => setState(() => _intercept = v.roundToDouble()),
          ),
          for (final term in displayedTerms)
            SimSlider(
              label: term.length == 1
                  ? 'Main effect $term'
                  : term.length > 2
                      ? 'Higher-order $term'
                      : 'Interaction $term',
              value: (_effects[term] ?? 0).clamp(-20.0, 20.0),
              min: -20,
              max: 20,
              divisions: 40,
              format: (v) => st7Fmt(v, 0),
              onChanged: (v) =>
                  setState(() => _effects[term] = v.roundToDouble()),
            ),
          if (terms.length > 6)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () =>
                    setState(() => _showHigherOrder = !_showHigherOrder),
                child: Text(
                  _showHigherOrder
                      ? 'Hide higher-order interactions'
                      : 'Show higher-order interactions',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.maroon),
                ),
              ),
            ),
          const Divider(height: 18),
          const Text(
            '02  REPLICATION & NOISE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 6),
          SimSlider(
            label: 'Replicates per combination',
            value: _replicates.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            format: (v) => '${v.round()}',
            onChanged: (v) => setState(() => _replicates = v.round()),
          ),
          SimSlider(
            label: 'Noise std dev (σ)',
            value: _noiseSd,
            min: 0,
            max: 10,
            divisions: 100,
            format: (v) => st7Fmt(v, 1),
            onChanged: (v) =>
                setState(() => _noiseSd = double.parse(v.toStringAsFixed(1))),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => setState(() => _seed++),
                icon: const Icon(Icons.shuffle_rounded, size: 18),
                label: const Text('New Seed'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
              ),
              Text(
                'Seed: $_seed',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow(int totalObs, St7AnovaResult anova) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _KpiTile(label: 'Combinations', value: '${1 << _factorCount}'),
        _KpiTile(label: 'Observations', value: '$totalObs'),
        _KpiTile(label: 'Grand Mean', value: st7Fmt(anova.grandMean, 2)),
        _KpiTile(label: 'Pure-Error df', value: '${anova.errorDf}'),
      ],
    );
  }

  Widget _buildMainEffectsCard(List<St7MainEffectRow> rows) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Main-Effects Plot',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Mean response from Low (−1) to High (+1), averaged across other factors.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 195,
            child: CustomPaint(painter: _MainEffectsPainter(rows: rows)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final r in rows)
                Text(
                  '${r.factor}: ${st7Fmt(r.effect, 2)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInteractionCard(
    List<String> names,
    String pairA,
    String pairB,
    List<St7InteractionRow> rows,
  ) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Interaction Plot',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Non-parallel lines indicate one factor\'s effect depends on the other.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FactorPicker(
                label: 'X-axis',
                value: pairA,
                options: names.where((n) => n != pairB).toList(),
                onChanged: (v) => setState(() => _pairA = v),
              ),
              _FactorPicker(
                label: 'Lines by',
                value: pairB,
                options: names.where((n) => n != pairA).toList(),
                onChanged: (v) => setState(() => _pairB = v),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _LineLegend(color: _lowColor, label: '$pairB Low (−1)'),
              _LineLegend(color: _highColor, label: '$pairB High (+1)'),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 195,
            child: CustomPaint(
              painter: _InteractionPainter(
                rows: rows,
                factorA: pairA,
                factorB: pairB,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnovaCard(St7AnovaResult anova) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ANOVA Table',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 40,
              horizontalMargin: 10,
              columnSpacing: 14,
              columns: const [
                DataColumn(label: Text('Source', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('SS', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('df', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('MS', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('F', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('p-value', style: TextStyle(fontWeight: FontWeight.w700))),
              ],
              rows: [
                for (final r in anova.rows)
                  DataRow(
                    color: (r.pValue != null && r.pValue! < 0.05)
                        ? WidgetStatePropertyAll(AppColors.right.withValues(alpha: 0.08))
                        : null,
                    cells: [
                      DataCell(Text(
                        r.term.length == 1 ? 'Factor ${r.term}' : 'Int. ${r.term}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      )),
                      DataCell(Text(st7Fmt(r.sumSquares, 2), style: const TextStyle(fontSize: 12))),
                      DataCell(Text('${r.df}', style: const TextStyle(fontSize: 12))),
                      DataCell(Text(st7Fmt(r.meanSquare, 2), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(st7Fmt(r.fStatistic, 2), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(
                        r.pValue == null
                            ? '—'
                            : r.pValue! < 0.001
                                ? '< 0.001'
                                : st7Fmt(r.pValue, 4),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: (r.pValue != null && r.pValue! < 0.05)
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: (r.pValue != null && r.pValue! < 0.05)
                              ? AppColors.right
                              : AppColors.ink,
                        ),
                      )),
                    ],
                  ),
                DataRow(
                  cells: [
                    const DataCell(Text('Error', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                    DataCell(Text(st7Fmt(anova.errorSS, 2), style: const TextStyle(fontSize: 12))),
                    DataCell(Text('${anova.errorDf}', style: const TextStyle(fontSize: 12))),
                    DataCell(Text(st7Fmt(anova.errorMS, 2), style: const TextStyle(fontSize: 12))),
                    const DataCell(Text('—', style: TextStyle(fontSize: 12))),
                    const DataCell(Text('—', style: TextStyle(fontSize: 12))),
                  ],
                ),
                DataRow(
                  cells: [
                    const DataCell(Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                    DataCell(Text(st7Fmt(anova.totalSS, 2), style: const TextStyle(fontSize: 12))),
                    DataCell(Text('${anova.totalDf}', style: const TextStyle(fontSize: 12))),
                    const DataCell(Text('—', style: TextStyle(fontSize: 12))),
                    const DataCell(Text('—', style: TextStyle(fontSize: 12))),
                    const DataCell(Text('—', style: TextStyle(fontSize: 12))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: anova.canTest ? AppColors.rightBg : AppColors.wrongBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              anova.message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: anova.canTest ? AppColors.right : AppColors.wrong,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfatCard(
    String pairA,
    String pairB,
    double simpleLow,
    double simpleHigh,
  ) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Why Not One Factor at a Time (OFAT)?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _KpiTile(
                label: 'Effect of $pairA ($pairB low)',
                value: st7Fmt(simpleLow, 2),
              ),
              _KpiTile(
                label: 'Effect of $pairA ($pairB high)',
                value: st7Fmt(simpleHigh, 2),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'If these two simple effects differ, $pairA depends on $pairB — an interaction that OFAT testing at a single level of $pairB would miss.',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildRunSheetCard(List<St7DesignRun> runs) {
    final preview = runs.length > 24 ? runs.sublist(0, 24) : runs;
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Randomized Run Sheet (${runs.length} runs)',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (runs.length > 24)
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(
                'Showing first 24 randomized runs.',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 34,
              dataRowMinHeight: 30,
              dataRowMaxHeight: 36,
              horizontalMargin: 10,
              columnSpacing: 16,
              columns: const [
                DataColumn(label: Text('Run', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Combination', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Rep', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Response', style: TextStyle(fontWeight: FontWeight.w700))),
              ],
              rows: [
                for (final r in preview)
                  DataRow(
                    cells: [
                      DataCell(Text('${r.run}', style: const TextStyle(fontSize: 12))),
                      DataCell(Text(r.combination, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                      DataCell(Text('${r.replicate}', style: const TextStyle(fontSize: 12))),
                      DataCell(Text(st7Fmt(r.response, 3), style: const TextStyle(fontSize: 12))),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  final Widget child;
  const _CardBox({required this.child});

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

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  const _KpiTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 126, maxWidth: 220),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FactorPicker extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  const _FactorPicker({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            '$label: ',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        DropdownButton<String>(
          value: value,
          isDense: true,
          underline: const SizedBox.shrink(),
          items: [
            for (final o in options)
              DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}

class _LineLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _LineLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 14, height: 3, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

void _drawText(
  Canvas canvas,
  String text,
  Offset pos,
  Color color, {
  double fontSize = 9.5,
  bool alignRight = false,
  bool centerX = false,
  FontWeight weight = FontWeight.w600,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  var dx = pos.dx;
  if (alignRight) dx -= tp.width;
  if (centerX) dx -= tp.width / 2;
  tp.paint(canvas, Offset(dx, pos.dy - tp.height / 2));
}

class _MainEffectsPainter extends CustomPainter {
  final List<St7MainEffectRow> rows;
  _MainEffectsPainter({required this.rows});

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.isEmpty) return;
    const padL = 42.0;
    const padR = 14.0;
    const padT = 14.0;
    const padB = 34.0;
    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);

    final vals = rows.expand((r) => [r.low, r.high]).toList();
    final minV = vals.reduce(math.min);
    final maxV = vals.reduce(math.max);
    final span = math.max(maxV - minV, 1e-6);
    final yMin = minV - span * 0.18;
    final yMax = maxV + span * 0.18;

    double y(double v) => padT + (yMax - v) * h / (yMax - yMin);
    double center(int i) => padL + (i + 0.5) * w / rows.length;

    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final val = yMin + (yMax - yMin) * i / 3;
      final py = y(val);
      canvas.drawLine(Offset(padL, py), Offset(padL + w, py), gridPaint);
      _drawText(canvas, st7Fmt(val, 1), Offset(padL - 5, py), AppColors.muted,
          alignRight: true);
    }

    canvas.drawLine(
      Offset(padL, padT + h),
      Offset(padL + w, padT + h),
      Paint()
        ..color = AppColors.muted
        ..strokeWidth = 1,
    );

    final spanHalf = math.min(20.0, (w / rows.length) * 0.24);
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final cx = center(i);
      final pLow = Offset(cx - spanHalf, y(r.low));
      final pHigh = Offset(cx + spanHalf, y(r.high));
      canvas.drawLine(
        pLow,
        pHigh,
        Paint()
          ..color = AppColors.maroon
          ..strokeWidth = 2.4,
      );
      canvas.drawCircle(pLow, 4.5, Paint()..color = _lowColor);
      canvas.drawCircle(pHigh, 4.5, Paint()..color = _highColor);
      _drawText(canvas, r.factor, Offset(cx, padT + h + 16), AppColors.ink,
          centerX: true, weight: FontWeight.w800, fontSize: 10.5);
      _drawText(canvas, '−', Offset(pLow.dx, padT + h + 28), _lowColor,
          centerX: true, fontSize: 9);
      _drawText(canvas, '+', Offset(pHigh.dx, padT + h + 28), _highColor,
          centerX: true, fontSize: 9);
    }
  }

  @override
  bool shouldRepaint(covariant _MainEffectsPainter old) => old.rows != rows;
}

class _InteractionPainter extends CustomPainter {
  final List<St7InteractionRow> rows;
  final String factorA;
  final String factorB;
  _InteractionPainter({
    required this.rows,
    required this.factorA,
    required this.factorB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.length < 2) return;
    const padL = 42.0;
    const padR = 24.0;
    const padT = 14.0;
    const padB = 30.0;
    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);

    final vals = rows.expand((d) => [d.low, d.high]).toList();
    final minV = vals.reduce(math.min);
    final maxV = vals.reduce(math.max);
    final span = math.max(maxV - minV, 1e-6);
    final yMin = minV - span * 0.18;
    final yMax = maxV + span * 0.18;

    double y(double v) => padT + (yMax - v) * h / (yMax - yMin);
    final x0 = padL + w * 0.12;
    final x1 = padL + w * 0.88;

    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final val = yMin + (yMax - yMin) * i / 3;
      final py = y(val);
      canvas.drawLine(Offset(padL, py), Offset(padL + w, py), gridPaint);
      _drawText(canvas, st7Fmt(val, 1), Offset(padL - 5, py), AppColors.muted,
          alignRight: true);
    }

    canvas.drawLine(
      Offset(padL, padT + h),
      Offset(padL + w, padT + h),
      Paint()
        ..color = AppColors.muted
        ..strokeWidth = 1,
    );

    final colors = [_lowColor, _highColor];
    for (var i = 0; i < 2; i++) {
      final d = rows[i];
      final p0 = Offset(x0, y(d.low));
      final p1 = Offset(x1, y(d.high));
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = colors[i]
          ..strokeWidth = 2.6,
      );
      canvas.drawCircle(p0, 5, Paint()..color = colors[i]);
      canvas.drawCircle(p1, 5, Paint()..color = colors[i]);
    }

    _drawText(canvas, 'Low $factorA', Offset(x0, padT + h + 16), AppColors.ink,
        centerX: true, fontSize: 10);
    _drawText(canvas, 'High $factorA', Offset(x1, padT + h + 16), AppColors.ink,
        centerX: true, fontSize: 10);
  }

  @override
  bool shouldRepaint(covariant _InteractionPainter old) =>
      old.rows != rows || old.factorA != factorA || old.factorB != factorB;
}
