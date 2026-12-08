import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ai_3_math.dart';

const List<Color> _termColors = [
  Color(0xFF1B60A3),
  Color(0xFF9A471B),
  Color(0xFF187561),
];

class _PlotSeries {
  final Color color;
  final List<FuzzyLine> lines;
  final bool dashed;
  final bool fill;

  const _PlotSeries({
    required this.color,
    required this.lines,
    this.dashed = false,
    this.fill = false,
  });
}

class _PlotHandle {
  final String group; // 'input' or 'output'
  final FuzzyMembership term;
  final int index;
  final Color color;
  final double x;
  final double degree;

  const _PlotHandle({
    required this.group,
    required this.term,
    required this.index,
    required this.color,
    required this.x,
    required this.degree,
  });

  String get key => '$group:${term.id}:$index';
}

class _PositionedHandle {
  final _PlotHandle handle;
  final double drawX;
  final double anchorX;
  final double drawY;

  const _PositionedHandle({
    required this.handle,
    required this.drawX,
    required this.anchorX,
    required this.drawY,
  });
}

class _FuzzyObservationRow {
  final double temperature;
  final List<double> degrees;
  final double? fan;
  final String rules;
  final String terms;

  const _FuzzyObservationRow({
    required this.temperature,
    required this.degrees,
    required this.fan,
    required this.rules,
    required this.terms,
  });
}

enum _RuleOperator {
  single('Single term'),
  and('AND'),
  or('OR');

  final String label;
  const _RuleOperator(this.label);
}

/// Interactive Mamdani Fuzzy Logic Simulator for AI-3.
class Ai3Simulation extends StatefulWidget {
  const Ai3Simulation({super.key});

  @override
  State<Ai3Simulation> createState() => _Ai3SimulationState();
}

class _Ai3SimulationState extends State<Ai3Simulation> {
  double _temperature = 15.0;
  FuzzyControllerConfig _config = defaultFuzzyController();
  final List<_FuzzyObservationRow> _rows = [];
  int? _expandedObservationIndex;

  late final TextEditingController _tempCtrl;
  final Map<String, List<TextEditingController>> _pointCtrls = {};

  @override
  void initState() {
    super.initState();
    _tempCtrl = TextEditingController(text: _formatNum(_temperature));
    _syncAllPointControllers();
  }

  @override
  void dispose() {
    _tempCtrl.dispose();
    for (final list in _pointCtrls.values) {
      for (final c in list) {
        c.dispose();
      }
    }
    super.dispose();
  }

  String _formatNum(double v) {
    if (!v.isFinite) return '';
    if ((v - v.roundToDouble()).abs() < 1e-9) return '${v.round()}';
    return double.parse(v.toStringAsFixed(2)).toString();
  }

  void _syncTermControllers(String group, FuzzyMembership term) {
    final key = '$group:${term.id}';
    final existing = _pointCtrls[key];
    if (existing != null) {
      for (final c in existing) {
        c.dispose();
      }
    }
    _pointCtrls[key] = [
      for (final p in term.shape.points)
        TextEditingController(text: _formatNum(p)),
    ];
  }

  void _syncAllPointControllers() {
    for (final t in _config.input) {
      _syncTermControllers('input', t);
    }
    for (final t in _config.output) {
      _syncTermControllers('output', t);
    }
  }

  FuzzyShape _shapeWithPoints(FuzzyShapeKind kind, List<double> pts) {
    return kind == FuzzyShapeKind.triangle
        ? FuzzyShape(kind: kind, points: [pts[0], pts[1], pts[2]])
        : FuzzyShape(kind: kind, points: [pts[0], pts[1], pts[2], pts[3]]);
  }

  void _patchTerm(
    String group,
    String id,
    FuzzyShape shape, {
    bool syncControllers = false,
  }) {
    setState(() {
      if (group == 'input') {
        _config = _config.copyWith(
          input: [
            for (final term in _config.input)
              term.id == id ? term.copyWith(shape: shape) : term,
          ],
        );
      } else {
        _config = _config.copyWith(
          output: [
            for (final term in _config.output)
              term.id == id ? term.copyWith(shape: shape) : term,
          ],
        );
      }
      if (syncControllers) {
        final list = group == 'input' ? _config.input : _config.output;
        final updated = list.firstWhere((t) => t.id == id);
        _syncTermControllers(group, updated);
      }
    });
  }

  void _dragHandle(_PlotHandle handle, double value) {
    final max = handle.group == 'input' ? temperatureRange.$2 : fanRange.$2;
    final pts = handle.term.shape.points;
    final idx = handle.index;
    final low = idx > 0 ? pts[idx - 1] : 0.0;
    final high = idx + 1 < pts.length ? pts[idx + 1] : max;
    final clamped = value.clamp(low, high);
    final nextPts = [
      for (var j = 0; j < pts.length; j++) j == idx ? clamped : pts[j],
    ];
    _patchTerm(
      handle.group,
      handle.term.id,
      _shapeWithPoints(handle.term.shape.kind, nextPts),
      syncControllers: true,
    );
  }

  void _patchRule(
    int id, {
    List<FuzzyPredicate>? when,
    FuzzyJoin? join,
    String? then,
  }) {
    setState(() {
      _config = _config.copyWith(
        rules: [
          for (final rule in _config.rules)
            rule.id == id
                ? rule.copyWith(when: when, join: join, then: then)
                : rule,
        ],
      );
    });
  }

  void _resetDefaults() {
    setState(() {
      _temperature = 15.0;
      _tempCtrl.text = '15';
      _config = defaultFuzzyController();
      _rows.clear();
      _expandedObservationIndex = null;
      _syncAllPointControllers();
    });
  }

  void _recordObservation(FuzzyInferenceResult result) {
    final rules = _config.rules.isEmpty
        ? 'No rules'
        : _config.rules
              .map((rule) {
                final when = rule.when
                    .map((p) => '${p.negated ? 'NOT ' : ''}${p.term}')
                    .join(' ${rule.join.label} ');
                return '$when → ${rule.then}';
              })
              .join(' / ');
    final terms = [..._config.input, ..._config.output]
        .map(
          (term) =>
              '${term.label} (${term.shape.points.map(_formatNum).join(', ')})',
        )
        .join(' / ');
    setState(() {
      _rows.add(
        _FuzzyObservationRow(
          temperature: _temperature,
          degrees: [
            for (final term in _config.input) result.degrees[term.id]!,
          ],
          fan: result.centroid,
          rules: rules,
          terms: terms,
        ),
      );
    });
  }

  List<FuzzyMembership> _validTerms(
    List<FuzzyMembership> terms,
    FuzzyUniverse universe,
  ) {
    return [
      for (final term in terms)
        if (_isValidShape(term.shape, universe)) term,
    ];
  }

  bool _isValidShape(FuzzyShape shape, FuzzyUniverse universe) {
    try {
      validateFuzzyShape(shape, universe);
      return true;
    } on FuzzyValidationException {
      return false;
    }
  }

  List<_PlotHandle> _handlesFor(
    String group,
    List<FuzzyMembership> terms,
    FuzzyUniverse universe,
  ) {
    final handles = <_PlotHandle>[];
    for (final term in _validTerms(terms, universe)) {
      final color = _termColors[terms.indexOf(term) % _termColors.length];
      final pts = term.shape.points;
      for (var i = 0; i < pts.length; i++) {
        handles.add(
          _PlotHandle(
            group: group,
            term: term,
            index: i,
            color: color,
            x: pts[i],
            degree: (i > 0 && i < pts.length - 1) ? 1.0 : 0.0,
          ),
        );
      }
    }
    return handles;
  }

  @override
  Widget build(BuildContext context) {
    FuzzyInferenceResult? result;
    var validation = '';
    try {
      result = inferFuzzy(_temperature, _config);
    } on FuzzyValidationException catch (e) {
      validation = e.message;
    }

    final markerX =
        (_temperature.isFinite &&
            _temperature >= temperatureRange.$1 &&
            _temperature <= temperatureRange.$2)
        ? _temperature
        : null;
    final centroid = result?.centroid;

    final clippedSeries = <_PlotSeries>[
      if (result != null)
        for (final firing in result.firing)
          _PlotSeries(
            color: _termColors[
                _config.output.indexWhere((t) => t.id == firing.output) %
                    _termColors.length],
            lines: firing.clipped,
            dashed: true,
          ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildControllerCard(result, validation, markerX, centroid),
        const SizedBox(height: 12),
        _buildTemperatureCard(result, markerX),
        const SizedBox(height: 12),
        _buildOutputCard(result, centroid, clippedSeries),
        const SizedBox(height: 12),
        _buildRuleBaseCard(result),
        const SizedBox(height: 12),
        _buildObservationsCard(),
      ],
    );
  }

  Widget _buildControllerCard(
    FuzzyInferenceResult? result,
    String validation,
    double? markerX,
    double? centroid,
  ) {
    return _SectionCard(
      title: 'Controller',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Temperature',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              SizedBox(
                width: 82,
                child: TextField(
                  controller: _tempCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    suffixText: '°C',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    filled: true,
                    fillColor: AppColors.cream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  onChanged: (raw) {
                    final parsed = double.tryParse(raw.trim());
                    setState(() {
                      _temperature = parsed ?? double.nan;
                    });
                  },
                ),
              ),
            ],
          ),
          Slider(
            value: (markerX ?? 15.0).clamp(0.0, 40.0),
            min: 0,
            max: 40,
            divisions: 80,
            onChanged: (val) {
              setState(() {
                _temperature = val;
                _tempCtrl.text = _formatNum(val);
              });
            },
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0 °C', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
              Text('40 °C', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Fan speed',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                Text(
                  centroid == null
                      ? 'Undefined'
                      : '${centroid.toStringAsFixed(2)}%',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.maroon,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (validation.isNotEmpty) ...[
            const SizedBox(height: 8),
            _NoticeBox(text: validation, isError: true),
          ] else if (result != null && !result.hasOutput) ...[
            const SizedBox(height: 8),
            const _NoticeBox(
              text: 'No rule contributes output area. The centroid is undefined.',
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: result == null
                    ? null
                    : () => _recordObservation(result),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                label: const Text(
                  'Record observation',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _resetDefaults,
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text(
                  'Reset defaults',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTemperatureCard(
    FuzzyInferenceResult? result,
    double? markerX,
  ) {
    final validInput = _validTerms(_config.input, temperatureRange);
    return _SectionCard(
      title: 'Temperature membership',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FuzzyPlot(
            unit: 'Temperature (°C)',
            maxValue: temperatureRange.$2,
            series: [
              for (final term in validInput)
                _PlotSeries(
                  color: _termColors[
                      _config.input.indexOf(term) % _termColors.length],
                  lines: membershipLines(term.shape),
                ),
            ],
            marker: markerX == null
                ? null
                : (x: markerX, label: '${_formatNum(markerX)} °C'),
            handles: _handlesFor('input', _config.input, temperatureRange),
            onMoveHandle: _dragHandle,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (var i = 0; i < _config.input.length; i++)
                _DegreeLegendChip(
                  color: _termColors[i % _termColors.length],
                  label: _config.input[i].label,
                  value: result?.degrees[_config.input[i].id]?.toStringAsFixed(
                        3,
                      ) ??
                      '—',
                ),
            ],
          ),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 6),
              title: const Text(
                'Edit temperature breakpoints',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
              children: [
                _buildTermEditors('input', _config.input, temperatureRange),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutputCard(
    FuzzyInferenceResult? result,
    double? centroid,
    List<_PlotSeries> clippedSeries,
  ) {
    final validOutput = _validTerms(_config.output, fanRange);
    return _SectionCard(
      title: 'Fan-speed output',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FuzzyPlot(
            unit: 'Fan speed (%)',
            maxValue: fanRange.$2,
            series: [
              for (final term in validOutput)
                _PlotSeries(
                  color: const Color(0xFFA2AEB7),
                  lines: membershipLines(term.shape),
                ),
              if (result != null)
                _PlotSeries(
                  color: const Color(0xFF125654),
                  lines: result.aggregate,
                  fill: true,
                ),
              ...clippedSeries,
            ],
            marker: centroid == null
                ? null
                : (x: centroid, label: '${centroid.toStringAsFixed(2)}%'),
            handles: _handlesFor('output', _config.output, fanRange),
            onMoveHandle: _dragHandle,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (var i = 0; i < _config.output.length; i++)
                _LineLegendChip(
                  color: _termColors[i % _termColors.length],
                  label: 'Clipped ${_config.output[i].label}',
                  dashed: true,
                ),
              const _LineLegendChip(
                color: Color(0xFF125654),
                label: 'Aggregate',
              ),
            ],
          ),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 6),
              title: const Text(
                'Edit fan-speed breakpoints',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
              children: [
                _buildTermEditors('output', _config.output, fanRange),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermEditors(
    String group,
    List<FuzzyMembership> terms,
    FuzzyUniverse range,
  ) {
    const pointNames = ['a', 'b', 'c', 'd'];
    return Column(
      children: [
        for (var i = 0; i < terms.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _termColors[i % _termColors.length],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          terms[i].label,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    ChoiceChip(
                      selected: terms[i].shape.kind == FuzzyShapeKind.triangle,
                      showCheckmark: false,
                      label: const Text('Triangle'),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: terms[i].shape.kind == FuzzyShapeKind.triangle
                            ? AppColors.maroon
                            : AppColors.ink,
                      ),
                      selectedColor: AppColors.blush,
                      backgroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        final pts = terms[i].shape.points;
                        if (terms[i].shape.kind == FuzzyShapeKind.triangle) {
                          return;
                        }
                        _patchTerm(
                          group,
                          terms[i].id,
                          FuzzyShape(
                            kind: FuzzyShapeKind.triangle,
                            points: [pts[0], (pts[1] + pts[2]) / 2, pts[3]],
                          ),
                          syncControllers: true,
                        );
                      },
                    ),
                    ChoiceChip(
                      selected:
                          terms[i].shape.kind == FuzzyShapeKind.trapezoid,
                      showCheckmark: false,
                      label: const Text('Trapezoid'),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: terms[i].shape.kind == FuzzyShapeKind.trapezoid
                            ? AppColors.maroon
                            : AppColors.ink,
                      ),
                      selectedColor: AppColors.blush,
                      backgroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        final pts = terms[i].shape.points;
                        if (terms[i].shape.kind == FuzzyShapeKind.trapezoid) {
                          return;
                        }
                        _patchTerm(
                          group,
                          terms[i].id,
                          FuzzyShape(
                            kind: FuzzyShapeKind.trapezoid,
                            points: [pts[0], pts[1], pts[1], pts[2]],
                          ),
                          syncControllers: true,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final ctrls = _pointCtrls['$group:${terms[i].id}']!;
                    final cols = constraints.maxWidth >= 250 ? ctrls.length : 2;
                    final itemW =
                        (constraints.maxWidth - (cols - 1) * 8) / cols;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var j = 0; j < ctrls.length; j++)
                          SizedBox(
                            width: itemW,
                            child: TextField(
                              controller: ctrls[j],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              style: const TextStyle(
                                fontSize: 13,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                              decoration: InputDecoration(
                                labelText: pointNames[j],
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.line,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.line,
                                  ),
                                ),
                              ),
                              onChanged: (raw) {
                                final val = double.tryParse(raw.trim());
                                final pts = terms[i].shape.points;
                                final nextPts = [
                                  for (var k = 0; k < pts.length; k++)
                                    k == j ? (val ?? double.nan) : pts[k],
                                ];
                                _patchTerm(
                                  group,
                                  terms[i].id,
                                  _shapeWithPoints(
                                    terms[i].shape.kind,
                                    nextPts,
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRuleBaseCard(FuzzyInferenceResult? result) {
    return _SectionCard(
      title: 'Rule base',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _config.rules.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildRuleTile(_config.rules[i], i, result),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () {
                final nextId =
                    (_config.rules.isEmpty
                        ? 0
                        : _config.rules.map((r) => r.id).reduce(math.max)) +
                    1;
                setState(() {
                  _config = _config.copyWith(
                    rules: [
                      ..._config.rules,
                      FuzzyRule(
                        id: nextId,
                        when: const [FuzzyPredicate(term: 'warm')],
                        join: FuzzyJoin.and,
                        then: 'medium',
                      ),
                    ],
                  );
                });
              },
              style: _compactOutlineStyle(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add rule', style: TextStyle(fontSize: 13.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleTile(
    FuzzyRule rule,
    int index,
    FuzzyInferenceResult? result,
  ) {
    final strength = (result != null && index < result.firing.length)
        ? result.firing[index].strength.toStringAsFixed(3)
        : '—';
    final op = rule.when.length == 1
        ? _RuleOperator.single
        : (rule.join == FuzzyJoin.and ? _RuleOperator.and : _RuleOperator.or);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Rule ${index + 1}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        strength,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.maroon,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _config = _config.copyWith(
                      rules: [
                        for (final r in _config.rules)
                          if (r.id != rule.id) r,
                      ],
                    );
                  });
                },
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: AppColors.maroon,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                ),
                child: const Text(
                  'Remove',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(
                width: 42,
                child: Text(
                  'IF',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                  ),
                ),
              ),
              Expanded(
                child: _CompactDropdown<String>(
                  value: rule.when[0].term,
                  items: [
                    for (final t in _config.input) (t.id, t.label),
                  ],
                  onChanged: (term) {
                    if (term == null) return;
                    _patchRule(
                      rule.id,
                      when: [
                        rule.when[0].copyWith(term: term),
                        ...rule.when.skip(1),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 6),
              _NotChip(
                active: rule.when[0].negated,
                onChanged: (neg) {
                  _patchRule(
                    rule.id,
                    when: [
                      rule.when[0].copyWith(negated: neg),
                      ...rule.when.skip(1),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(
                width: 42,
                child: Text(
                  'Join',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                  ),
                ),
              ),
              Expanded(
                child: _CompactDropdown<_RuleOperator>(
                  value: op,
                  items: [
                    for (final o in _RuleOperator.values) (o, o.label),
                  ],
                  onChanged: (nextOp) {
                    if (nextOp == null) return;
                    if (nextOp == _RuleOperator.single) {
                      _patchRule(rule.id, when: [rule.when[0]]);
                    } else {
                      final second = rule.when.length > 1
                          ? rule.when[1]
                          : const FuzzyPredicate(term: 'warm');
                      _patchRule(
                        rule.id,
                        join: nextOp == _RuleOperator.and
                            ? FuzzyJoin.and
                            : FuzzyJoin.or,
                        when: [rule.when[0], second],
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          if (rule.when.length > 1) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const SizedBox(width: 42),
                Expanded(
                  child: _CompactDropdown<String>(
                    value: rule.when[1].term,
                    items: [
                      for (final t in _config.input) (t.id, t.label),
                    ],
                    onChanged: (term) {
                      if (term == null) return;
                      _patchRule(
                        rule.id,
                        when: [rule.when[0], rule.when[1].copyWith(term: term)],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 6),
                _NotChip(
                  active: rule.when[1].negated,
                  onChanged: (neg) {
                    _patchRule(
                      rule.id,
                      when: [rule.when[0], rule.when[1].copyWith(negated: neg)],
                    );
                  },
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(
                width: 42,
                child: Text(
                  'THEN',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                  ),
                ),
              ),
              Expanded(
                child: _CompactDropdown<String>(
                  value: rule.then,
                  items: [
                    for (final t in _config.output) (t.id, t.label),
                  ],
                  onChanged: (thenId) {
                    if (thenId == null) return;
                    _patchRule(rule.id, then: thenId);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildObservationsCard() {
    return _SectionCard(
      title: 'Observations',
      child: _rows.isEmpty
          ? const Text(
              'No observations recorded yet.',
              style: TextStyle(fontSize: 13.5, color: AppColors.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Table(
                      defaultColumnWidth: const IntrinsicColumnWidth(),
                      border: TableBorder(
                        horizontalInside: BorderSide(color: AppColors.line),
                      ),
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(
                            color: AppColors.cream,
                          ),
                          children: [
                            for (final h in [
                              'Temperature',
                              for (final term in _config.input) term.label,
                              'Fan speed',
                              'Configuration',
                            ])
                              _ObsCell(text: h, header: true),
                          ],
                        ),
                        for (var i = 0; i < _rows.length; i++)
                          TableRow(
                            children: [
                              _ObsCell(
                                text: '${_formatNum(_rows[i].temperature)} °C',
                              ),
                              for (final d in _rows[i].degrees)
                                _ObsCell(text: d.toStringAsFixed(3)),
                              _ObsCell(
                                text: _rows[i].fan == null
                                    ? 'Undefined'
                                    : '${_rows[i].fan!.toStringAsFixed(4)}%',
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                child: TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _expandedObservationIndex =
                                          _expandedObservationIndex == i
                                          ? null
                                          : i;
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    foregroundColor: AppColors.maroon,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: Text(
                                    _expandedObservationIndex == i
                                        ? 'Hide settings'
                                        : 'View settings',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                if (_expandedObservationIndex != null &&
                    _expandedObservationIndex! < _rows.length) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rules: ${_rows[_expandedObservationIndex!].rules}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Terms: ${_rows[_expandedObservationIndex!].terms}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _rows.clear();
                      _expandedObservationIndex = null;
                    });
                  },
                  style: _compactOutlineStyle(),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text(
                    'Clear observations',
                    style: TextStyle(fontSize: 13.5),
                  ),
                ),
              ],
            ),
    );
  }

  ButtonStyle _compactOutlineStyle() {
    return OutlinedButton.styleFrom(
      minimumSize: const Size(0, 42),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      side: const BorderSide(color: AppColors.line, width: 1.2),
      foregroundColor: AppColors.ink,
      backgroundColor: Colors.white,
    );
  }
}

class _FuzzyPlot extends StatefulWidget {
  final String unit;
  final double maxValue;
  final List<_PlotSeries> series;
  final ({double x, String label})? marker;
  final List<_PlotHandle> handles;
  final void Function(_PlotHandle handle, double value) onMoveHandle;

  const _FuzzyPlot({
    required this.unit,
    required this.maxValue,
    required this.series,
    required this.marker,
    required this.handles,
    required this.onMoveHandle,
  });

  @override
  State<_FuzzyPlot> createState() => _FuzzyPlotState();
}

class _FuzzyPlotState extends State<_FuzzyPlot> {
  String? _draggingKey;
  double _dragOffsetPx = 0;

  static const _padLeft = 36.0;
  static const _padRight = 14.0;
  static const _padTop = 22.0;
  static const _padBottom = 34.0;

  double _px(double v, Size size) {
    final w = size.width - _padLeft - _padRight;
    return _padLeft + (v / widget.maxValue) * w;
  }

  double _py(double degree, Size size) {
    final h = size.height - _padTop - _padBottom;
    return (size.height - _padBottom) - degree * h;
  }

  List<_PositionedHandle> _layoutHandles(Size size) {
    final groups = <String, List<_PlotHandle>>{};
    for (final h in widget.handles) {
      final k = '${h.x},${h.degree}';
      groups.putIfAbsent(k, () => []).add(h);
    }
    final result = <_PositionedHandle>[];
    for (final h in widget.handles) {
      final group = groups['${h.x},${h.degree}']!;
      final anchor = _px(h.x, size);
      final spread = (group.length - 1) * 14.0;
      final start = (anchor - spread / 2).clamp(
        14.0,
        math.max(14.0, size.width - 14.0 - spread),
      );
      final idx = group.indexOf(h);
      result.add(
        _PositionedHandle(
          handle: h,
          drawX: start + idx * 14.0,
          anchorX: anchor,
          drawY: _py(h.degree, size),
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 205,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final positioned = _layoutHandles(size);
          return SimTouch(
            onDown: (local) {
              _PositionedHandle? best;
              var bestDist = 24.0;
              for (final p in positioned) {
                final d = (Offset(p.drawX, p.drawY) - local).distance;
                if (d <= bestDist) {
                  bestDist = d;
                  best = p;
                }
              }
              if (best != null) {
                setState(() {
                  _draggingKey = best!.handle.key;
                  _dragOffsetPx = best.drawX - best.anchorX;
                });
              }
            },
            onMove: (local) {
              if (_draggingKey == null) return;
              final active = positioned.where(
                (p) => p.handle.key == _draggingKey,
              );
              if (active.isEmpty) return;
              final plotW = size.width - _padLeft - _padRight;
              if (plotW <= 0) return;
              final raw =
                  ((local.dx - _dragOffsetPx - _padLeft) / plotW) *
                  widget.maxValue;
              final rounded = (raw * 10).round() / 10.0;
              widget.onMoveHandle(active.first.handle, rounded);
            },
            onUp: () {
              if (_draggingKey != null) {
                setState(() => _draggingKey = null);
              }
            },
            child: CustomPaint(
              size: size,
              painter: _FuzzyPlotPainter(
                unit: widget.unit,
                maxValue: widget.maxValue,
                series: widget.series,
                marker: widget.marker,
                handles: positioned,
                draggingKey: _draggingKey,
                padLeft: _padLeft,
                padRight: _padRight,
                padTop: _padTop,
                padBottom: _padBottom,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FuzzyPlotPainter extends CustomPainter {
  final String unit;
  final double maxValue;
  final List<_PlotSeries> series;
  final ({double x, String label})? marker;
  final List<_PositionedHandle> handles;
  final String? draggingKey;
  final double padLeft;
  final double padRight;
  final double padTop;
  final double padBottom;

  const _FuzzyPlotPainter({
    required this.unit,
    required this.maxValue,
    required this.series,
    required this.marker,
    required this.handles,
    required this.draggingKey,
    required this.padLeft,
    required this.padRight,
    required this.padTop,
    required this.padBottom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final plotW = size.width - padLeft - padRight;
    final plotH = size.height - padTop - padBottom;
    if (plotW <= 0 || plotH <= 0) return;

    double px(double v) => padLeft + (v / maxValue) * plotW;
    double py(double deg) => (size.height - padBottom) - deg * plotH;

    final gridPaint = Paint()
      ..color = const Color(0xFFE7E5E4)
      ..strokeWidth = 1;

    // Horizontal degree gridlines
    for (final d in const [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final y = py(d);
      canvas.drawLine(Offset(padLeft, y), Offset(size.width - padRight, y), gridPaint);
      final label = d == 0 || d == 1 ? '${d.toInt()}' : d.toString();
      _drawText(
        canvas,
        label,
        Offset(padLeft - 6, y),
        alignRight: true,
        color: const Color(0xFF64748B),
        fontSize: 10,
      );
    }

    // Vertical universe ticks
    for (var i = 0; i <= 4; i++) {
      final tick = maxValue * i / 4;
      final x = px(tick);
      canvas.drawLine(Offset(x, padTop), Offset(x, size.height - padBottom), gridPaint);
      final label = (tick - tick.roundToDouble()).abs() < 1e-9
          ? '${tick.round()}'
          : tick.toStringAsFixed(1);
      _drawText(
        canvas,
        label,
        Offset(x, size.height - padBottom + 11),
        center: true,
        color: const Color(0xFF64748B),
        fontSize: 10,
      );
    }

    _drawText(
      canvas,
      unit,
      Offset(padLeft + plotW / 2, size.height - 7),
      center: true,
      color: const Color(0xFF64748B),
      fontSize: 10.5,
      weight: FontWeight.w600,
    );

    // Draw series
    for (final s in series) {
      if (s.fill) {
        final fillPaint = Paint()..color = s.color.withValues(alpha: 0.16);
        for (final seg in s.lines) {
          final poly = Path()
            ..moveTo(px(seg.x0), py(0))
            ..lineTo(px(seg.x0), py(seg.y0))
            ..lineTo(px(seg.x1), py(seg.y1))
            ..lineTo(px(seg.x1), py(0))
            ..close();
          canvas.drawPath(poly, fillPaint);
        }
      }

      final strokePaint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.fill ? 2.8 : 2.1
        ..strokeCap = StrokeCap.round;

      for (final seg in s.lines) {
        final p0 = Offset(px(seg.x0), py(seg.y0));
        final p1 = Offset(px(seg.x1), py(seg.y1));
        if (s.dashed) {
          _drawDashedLine(canvas, p0, p1, strokePaint);
        } else {
          canvas.drawLine(p0, p1, strokePaint);
        }
      }
    }

    // Draw marker (temperature or centroid)
    if (marker != null) {
      final mx = px(marker!.x);
      canvas.drawLine(
        Offset(mx, padTop),
        Offset(mx, size.height - padBottom),
        Paint()
          ..color = const Color(0xFF800000)
          ..strokeWidth = 1.8,
      );
      final labelX = mx.clamp(padLeft + 18, size.width - padRight - 18);
      _drawText(
        canvas,
        marker!.label,
        Offset(labelX, padTop - 10),
        center: true,
        color: const Color(0xFF800000),
        fontSize: 10.5,
        weight: FontWeight.w800,
      );
    }

    // Draw draggable handles
    for (final ph in handles) {
      if ((ph.drawX - ph.anchorX).abs() > 0.5) {
        canvas.drawLine(
          Offset(ph.anchorX, ph.drawY),
          Offset(ph.drawX, ph.drawY),
          Paint()
            ..color = ph.handle.color
            ..strokeWidth = 1.5,
        );
      }
      final isDragging = draggingKey == ph.handle.key;
      final center = Offset(ph.drawX, ph.drawY);
      canvas.drawCircle(
        center,
        6,
        Paint()..color = isDragging ? const Color(0xFFFEF3C7) : Colors.white,
      );
      canvas.drawCircle(
        center,
        6,
        Paint()
          ..color = ph.handle.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p0, Offset p1, Paint paint) {
    final total = (p1 - p0).distance;
    if (total < 1e-3) return;
    final dir = (p1 - p0) / total;
    const dash = 5.0;
    const gap = 4.0;
    var dist = 0.0;
    while (dist < total) {
      final end = math.min(dist + dash, total);
      canvas.drawLine(p0 + dir * dist, p0 + dir * end, paint);
      dist += dash + gap;
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool center = false,
    bool alignRight = false,
    required Color color,
    required double fontSize,
    FontWeight weight = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final offset = center
        ? anchor - Offset(tp.width / 2, tp.height / 2)
        : alignRight
        ? anchor - Offset(tp.width, tp.height / 2)
        : anchor - Offset(0, tp.height / 2);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_FuzzyPlotPainter old) => true;
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeBox extends StatelessWidget {
  final String text;
  final bool isError;

  const _NoticeBox({required this.text, this.isError = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isError ? AppColors.wrongBg : AppColors.tipBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (isError ? AppColors.wrong : AppColors.tip).withValues(
            alpha: 0.2,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
            size: 18,
            color: isError ? AppColors.wrong : AppColors.tip,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: isError ? AppColors.wrong : const Color(0xFF174EA6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DegreeLegendChip extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _DegreeLegendChip({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '$label ',
          style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _LineLegendChip extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;

  const _LineLegendChip({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          height: 4,
          child: dashed
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(width: 6, height: 2.5, color: color),
                    Container(width: 6, height: 2.5, color: color),
                  ],
                )
              : Center(child: Container(width: 16, height: 2.8, color: color)),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _CompactDropdown<T> extends StatelessWidget {
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;

  const _CompactDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
          items: [
            for (final (v, label) in items)
              DropdownMenuItem<T>(
                value: v,
                child: Text(label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _NotChip extends StatelessWidget {
  final bool active;
  final ValueChanged<bool> onChanged;

  const _NotChip({required this.active, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: active,
      showCheckmark: false,
      label: const Text('NOT'),
      labelStyle: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: active ? AppColors.maroon : AppColors.muted,
      ),
      selectedColor: AppColors.blush,
      backgroundColor: Colors.white,
      side: BorderSide(color: active ? AppColors.maroon : AppColors.line),
      visualDensity: VisualDensity.compact,
      onSelected: onChanged,
    );
  }
}

class _ObsCell extends StatelessWidget {
  final String text;
  final bool header;

  const _ObsCell({required this.text, this.header = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: header ? FontWeight.w700 : FontWeight.w500,
          color: header ? const Color(0xFF475569) : AppColors.ink,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
