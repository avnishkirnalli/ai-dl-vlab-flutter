import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_6_math.dart';

const Color _limitColor = Color(0xFFE03131);
const Color _centerColor = Color(0xFF1C7ED6);
const Color _seriesColor = Color(0xFF334155);
const Color _inControlColor = Color(0xFF2B8A3E);
const Color _shiftColor = Color(0xFFD9480F);

/// Interactive Shewhart X-bar and R Control Chart simulation for ST-6.
class St6Simulation extends StatefulWidget {
  const St6Simulation({super.key});

  @override
  State<St6Simulation> createState() => _St6SimulationState();
}

class _St6SimulationState extends State<St6Simulation> {
  String _presetId = 'worked_example';
  double _mu0 = 50;
  double _sigma0 = 2;
  int _n = 5;
  int _k = 28;
  double _delta = 1.0;
  int _shiftStart = 12;
  int? _selectedSubgroupId;
  late List<St6SubgroupData> _subgroups;

  St6ControlLimits get _xbarLimits => st6ComputeXbarLimits(_mu0, _sigma0, _n);
  double get _expectedRbar => st6FactorsFor(_n).d2 * _sigma0;
  St6RLimits get _rLimits => st6ComputeRLimits(_expectedRbar, _n);
  St6ArlResult get _arl => st6CalculateTheoreticalArl(_delta, _n);

  @override
  void initState() {
    super.initState();
    _subgroups = _generateCurrent(seed: 42);
  }

  List<St6SubgroupData> _generateCurrent({int? seed}) {
    return st6GenerateSubgroups(
      k: _k,
      n: _n,
      mu0: _mu0,
      sigma0: _sigma0,
      delta: _delta,
      shiftStart: _shiftStart,
      xbarLimits: _xbarLimits,
      rLimits: _rLimits,
      rng: seed != null ? math.Random(seed) : null,
    );
  }

  void _applyPreset(St6Preset p) {
    setState(() {
      _presetId = p.id;
      _mu0 = p.mu0;
      _sigma0 = p.sigma0;
      _n = p.subgroupSize;
      _k = p.totalSubgroups;
      _delta = p.shiftDelta;
      _shiftStart = p.shiftStart;
      _selectedSubgroupId = null;
      _subgroups = _generateCurrent();
    });
  }

  void _regenerate() {
    setState(() {
      _selectedSubgroupId = null;
      _subgroups = _generateCurrent();
    });
  }

  @override
  Widget build(BuildContext context) {
    final xbarLimits = _xbarLimits;
    final rLimits = _rLimits;
    final arl = _arl;
    final factors = st6FactorsFor(_n);

    final firstSignalIndex =
        _subgroups.indexWhere((s) => s.outOfControlXbar || s.outOfControlR);
    final signalSubgroupId =
        firstSignalIndex >= 0 ? _subgroups[firstSignalIndex].subgroupId : null;
    final empiricalDelay =
        signalSubgroupId != null && _delta != 0 && signalSubgroupId >= _shiftStart
            ? signalSubgroupId - _shiftStart + 1
            : null;
    final totalViolations =
        _subgroups.where((s) => s.outOfControlXbar || s.outOfControlR).length;

    final activePreset = st6Presets.firstWhere(
      (p) => p.id == _presetId,
      orElse: () => st6Presets.first,
    );

    St6SubgroupData? selected;
    if (_selectedSubgroupId != null) {
      for (final s in _subgroups) {
        if (s.subgroupId == _selectedSubgroupId) {
          selected = s;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPresetCard(activePreset),
        const SizedBox(height: 12),
        _buildControlsCard(xbarLimits),
        const SizedBox(height: 12),
        _buildMetricsGrid(
          totalViolations: totalViolations,
          signalSubgroupId: signalSubgroupId,
          empiricalDelay: empiricalDelay,
          arl: arl,
          xbarLimits: xbarLimits,
          rLimits: rLimits,
          factors: factors,
        ),
        const SizedBox(height: 12),
        _buildXbarChartCard(xbarLimits, selected),
        const SizedBox(height: 12),
        _buildRChartCard(rLimits),
        const SizedBox(height: 12),
        _buildSubgroupTableCard(),
      ],
    );
  }

  Widget _buildPresetCard(St6Preset activePreset) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'GUIDED SCENARIOS',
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
              for (final p in st6Presets)
                ChoiceChip(
                  label: Text(p.shortLabel),
                  selected: _presetId == p.id,
                  onSelected: (_) => _applyPreset(p),
                  selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _presetId == p.id ? AppColors.maroon : AppColors.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            activePreset.description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsCard(St6ControlLimits xbarLimits) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'PROCESS PARAMETERS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 10),
          SimSlider(
            label: 'Target Mean (μ₀)',
            value: _mu0,
            min: 20,
            max: 100,
            divisions: 80,
            format: (v) => st6Fmt(v, 0),
            onChanged: (v) {
              setState(() {
                _mu0 = v.roundToDouble();
                _presetId = '';
                _subgroups = _generateCurrent();
              });
            },
          ),
          SimSlider(
            label: 'Process Std Dev (σ₀)',
            value: _sigma0,
            min: 0.5,
            max: 5.0,
            divisions: 45,
            format: (v) => st6Fmt(v, 1),
            onChanged: (v) {
              setState(() {
                _sigma0 = double.parse(v.toStringAsFixed(1));
                _presetId = '';
                _subgroups = _generateCurrent();
              });
            },
          ),
          const SizedBox(height: 6),
          const Text(
            'Subgroup Size (n)',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final sz in const [2, 3, 4, 5, 6, 7, 8, 9, 10])
                _CompactPill(
                  label: 'n=$sz',
                  selected: _n == sz,
                  onTap: () {
                    setState(() {
                      _n = sz;
                      _presetId = '';
                      _subgroups = _generateCurrent();
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Standard error = σ₀ / √n = ${st6Fmt(xbarLimits.se, 4)}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Text(
            'Process Shift (δ): ${_delta == 0 ? "None (In Control)" : "+${st6Fmt(_delta, 1)}σ"}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in const [0.0, 0.5, 1.0, 1.5, 2.0, 2.5])
                _CompactPill(
                  label: d == 0 ? '0' : '+${st6Fmt(d, 1)}σ',
                  selected: (_delta - d).abs() < 1e-6,
                  onTap: () {
                    setState(() {
                      _delta = d;
                      _presetId = '';
                      _subgroups = _generateCurrent();
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          SimSlider(
            label: 'Shift Start Subgroup',
            value: _shiftStart.toDouble().clamp(2, math.max(2, _k).toDouble()),
            min: 2,
            max: math.max(2, _k).toDouble(),
            divisions: math.max(1, _k - 2),
            format: (v) => '#${v.round()}',
            onChanged: (v) {
              setState(() {
                _shiftStart = v.round();
                _presetId = '';
                _subgroups = _generateCurrent();
              });
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _regenerate,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Generate New Run'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                ),
              ),
              Text(
                'Subgroups: ${_subgroups.length}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid({
    required int totalViolations,
    required int? signalSubgroupId,
    required int? empiricalDelay,
    required St6ArlResult arl,
    required St6ControlLimits xbarLimits,
    required St6RLimits rLimits,
    required St6Factors factors,
  }) {
    final isOut = totalViolations > 0;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _MetricCard(
          title: 'Process Status',
          value: isOut ? 'OUT OF CTRL' : 'IN CONTROL',
          valueColor: isOut ? _limitColor : _inControlColor,
          subtitle: isOut
              ? '$totalViolations beyond 3σ'
              : 'All inside 3σ limits',
        ),
        _MetricCard(
          title: 'First Signal',
          value: signalSubgroupId != null ? '#$signalSubgroupId' : 'None',
          subtitle: empiricalDelay != null
              ? 'Delay: $empiricalDelay subgroup(s)'
              : _delta == 0
                  ? 'No false alarm'
                  : 'Not detected yet',
        ),
        _MetricCard(
          title: 'Theoretical ARL₁',
          value: _delta == 0 ? '370.4' : st6Fmt(arl.arl1, 1),
          subtitle: _delta == 0
              ? 'ARL₀ false-alarm avg'
              : 'p = ${st6Fmt(arl.detectionProb * 100, 1)}% / sample',
        ),
        _MetricCard(
          title: 'X̄ Control Band',
          value: '[${st6Fmt(xbarLimits.lcl, 1)}, ${st6Fmt(xbarLimits.ucl, 1)}]',
          subtitle: 'CL = ${st6Fmt(xbarLimits.center, 1)}',
        ),
        _MetricCard(
          title: 'R Target (D₄=${factors.d4})',
          value: st6Fmt(rLimits.center, 2),
          subtitle: 'UCL = ${st6Fmt(rLimits.ucl, 2)}',
        ),
      ],
    );
  }

  Widget _buildXbarChartCard(
    St6ControlLimits limits,
    St6SubgroupData? selected,
  ) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                '1. X̄ (Subgroup Mean) Chart',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                '3σ Limits',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _LegendChip(color: _limitColor, label: 'UCL/LCL (3σ)'),
              _LegendChip(color: _centerColor, label: 'CL (μ₀)', dashed: true),
              if (_delta != 0)
                _LegendChip(color: _shiftColor, label: 'Shift onset', dashed: true),
              _LegendChip(color: _limitColor, label: 'Out of control', isDot: true),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              const height = 220.0;
              return GestureDetector(
                onTapDown: (details) {
                  if (_subgroups.isEmpty) return;
                  const padLeft = 48.0;
                  const padRight = 14.0;
                  final plotW = math.max(10.0, width - padLeft - padRight);
                  final rel = (details.localPosition.dx - padLeft) / plotW;
                  final idx =
                      (rel * _subgroups.length).floor().clamp(0, _subgroups.length - 1);
                  setState(() {
                    _selectedSubgroupId = _subgroups[idx].subgroupId;
                  });
                },
                child: SizedBox(
                  height: height,
                  width: width,
                  child: CustomPaint(
                    painter: _XbarChartPainter(
                      subgroups: _subgroups,
                      limits: limits,
                      shiftStart: _shiftStart,
                      delta: _delta,
                      selectedSubgroupId: _selectedSubgroupId,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          if (selected != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.blush,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.maroon.withValues(alpha: 0.25)),
              ),
              child: Text(
                'Subgroup #${selected.subgroupId}: X̄ = ${st6Fmt(selected.mean, 2)}, R = ${st6Fmt(selected.range, 2)}'
                '${selected.outOfControlXbar ? " • X̄ OUT OF LIMITS" : ""}'
                '${selected.isShifted ? " (shifted)" : ""}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.maroonDark,
                ),
              ),
            )
          else
            const Text(
              'Tap any subgroup on the chart to inspect its mean and range.',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
        ],
      ),
    );
  }

  Widget _buildRChartCard(St6RLimits rLimits) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                '2. R (Subgroup Range) Chart',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                'UCL ${st6Fmt(rLimits.ucl, 2)} • R̄ ${st6Fmt(rLimits.center, 2)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 175,
            child: CustomPaint(
              painter: _RChartPainter(
                subgroups: _subgroups,
                rLimits: rLimits,
                selectedSubgroupId: _selectedSubgroupId,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubgroupTableCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Subgroup Inspection Table',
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
              columnSpacing: 16,
              columns: const [
                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Values', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('X̄', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('R', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w700))),
              ],
              rows: [
                for (final s in _subgroups)
                  DataRow(
                    color: (s.outOfControlXbar || s.outOfControlR)
                        ? WidgetStatePropertyAll(_limitColor.withValues(alpha: 0.08))
                        : null,
                    cells: [
                      DataCell(
                        Text(
                          '#${s.subgroupId}${s.isShifted ? '*' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(
                          s.values.map((v) => st6Fmt(v, 1)).join(', '),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                      DataCell(
                        Text(
                          st6Fmt(s.mean, 2),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(st6Fmt(s.range, 2), style: const TextStyle(fontSize: 12)),
                      ),
                      DataCell(
                        Text(
                          s.outOfControlXbar
                              ? 'X̄ Out'
                              : s.outOfControlR
                                  ? 'R Out'
                                  : 'In Control',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: (s.outOfControlXbar || s.outOfControlR)
                                ? _limitColor
                                : _inControlColor,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '* indicates a subgroup generated after the process shift started.',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _CardBox({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _CompactPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CompactPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.maroon : const Color(0xFFF3ECEE),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color? valueColor;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 132, maxWidth: 220),
      child: _CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: valueColor ?? AppColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;
  final bool isDot;

  const _LegendChip({
    required this.color,
    required this.label,
    this.dashed = false,
    this.isDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 14,
          height: 10,
          child: isDot
              ? Center(
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                )
              : dashed
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(width: 5, height: 2.5, color: color),
                        Container(width: 5, height: 2.5, color: color),
                      ],
                    )
                  : Center(child: Container(width: 14, height: 2.5, color: color)),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

void _drawDashedLine(
  Canvas canvas,
  Offset p1,
  Offset p2,
  Paint paint, {
  double dash = 5,
  double gap = 4,
}) {
  final dx = p2.dx - p1.dx;
  final dy = p2.dy - p1.dy;
  final dist = math.sqrt(dx * dx + dy * dy);
  if (dist <= 0) return;
  final ux = dx / dist;
  final uy = dy / dist;
  var travelled = 0.0;
  while (travelled < dist) {
    final end = math.min(travelled + dash, dist);
    canvas.drawLine(
      Offset(p1.dx + ux * travelled, p1.dy + uy * travelled),
      Offset(p1.dx + ux * end, p1.dy + uy * end),
      paint,
    );
    travelled += dash + gap;
  }
}

void _drawLabel(
  Canvas canvas,
  String text,
  Offset position,
  Color color, {
  double fontSize = 9.5,
  bool alignRight = false,
  FontWeight weight = FontWeight.w600,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final dx = alignRight ? position.dx - tp.width : position.dx;
  tp.paint(canvas, Offset(dx, position.dy - tp.height / 2));
}

class _XbarChartPainter extends CustomPainter {
  final List<St6SubgroupData> subgroups;
  final St6ControlLimits limits;
  final int shiftStart;
  final double delta;
  final int? selectedSubgroupId;

  _XbarChartPainter({
    required this.subgroups,
    required this.limits,
    required this.shiftStart,
    required this.delta,
    required this.selectedSubgroupId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 48.0;
    const padRight = 14.0;
    const padTop = 18.0;
    const padBottom = 26.0;
    final plotW = math.max(10.0, size.width - padLeft - padRight);
    final plotH = math.max(10.0, size.height - padTop - padBottom);
    final k = subgroups.isEmpty ? 1 : subgroups.length;

    double dataMin = limits.lcl;
    double dataMax = limits.ucl;
    if (subgroups.isNotEmpty) {
      dataMin = subgroups.map((s) => s.mean).reduce(math.min);
      dataMax = subgroups.map((s) => s.mean).reduce(math.max);
    }
    final yMin = math.min(limits.lcl - limits.se * 0.8, dataMin - limits.se * 0.5);
    final yMax = math.max(limits.ucl + limits.se * 0.8, dataMax + limits.se * 0.5);
    final ySpan = math.max(1e-6, yMax - yMin);

    double scaleX(int idx) => padLeft + ((idx - 0.5) / k) * plotW;
    double scaleY(double y) => padTop + plotH - ((y - yMin) / ySpan) * plotH;

    final uclY = scaleY(limits.ucl);
    final clY = scaleY(limits.center);
    final lclY = scaleY(limits.lcl);

    // Shaded in-control band
    canvas.drawRect(
      Rect.fromLTRB(padLeft, uclY, padLeft + plotW, lclY),
      Paint()..color = _inControlColor.withValues(alpha: 0.06),
    );

    // 1-sigma and 2-sigma zone guides
    final guidePaint = Paint()
      ..color = const Color(0xFFD6C7CC)
      ..strokeWidth = 1;
    for (final y in [
      limits.sigma1Upper,
      limits.sigma1Lower,
      limits.sigma2Upper,
      limits.sigma2Lower,
    ]) {
      final py = scaleY(y);
      _drawDashedLine(
        canvas,
        Offset(padLeft, py),
        Offset(padLeft + plotW, py),
        guidePaint,
        dash: 2,
        gap: 4,
      );
    }

    // Shift onset vertical dashed line
    if (delta != 0 && shiftStart <= k) {
      final shiftX = scaleX(shiftStart);
      _drawDashedLine(
        canvas,
        Offset(shiftX, padTop),
        Offset(shiftX, padTop + plotH),
        Paint()
          ..color = _shiftColor
          ..strokeWidth = 1.4,
        dash: 4,
        gap: 3,
      );
      _drawLabel(
        canvas,
        'Shift',
        Offset(shiftX + 3, padTop + 8),
        _shiftColor,
        fontSize: 9,
        weight: FontWeight.w700,
      );
    }

    // UCL, CL, LCL lines
    final limitPaint = Paint()
      ..color = _limitColor
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(padLeft, uclY), Offset(padLeft + plotW, uclY), limitPaint);
    canvas.drawLine(Offset(padLeft, lclY), Offset(padLeft + plotW, lclY), limitPaint);
    _drawDashedLine(
      canvas,
      Offset(padLeft, clY),
      Offset(padLeft + plotW, clY),
      Paint()
        ..color = _centerColor
        ..strokeWidth = 1.4,
      dash: 5,
      gap: 3,
    );

    _drawLabel(canvas, st6Fmt(limits.ucl, 1), Offset(padLeft - 5, uclY), _limitColor,
        alignRight: true, weight: FontWeight.w700);
    _drawLabel(canvas, st6Fmt(limits.center, 1), Offset(padLeft - 5, clY), _centerColor,
        alignRight: true, weight: FontWeight.w700);
    _drawLabel(canvas, st6Fmt(limits.lcl, 1), Offset(padLeft - 5, lclY), _limitColor,
        alignRight: true, weight: FontWeight.w700);

    // Axes frame
    final axisPaint = Paint()
      ..color = const Color(0xFFD1C4C8)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(padLeft, padTop),
      Offset(padLeft, padTop + plotH),
      axisPaint,
    );
    canvas.drawLine(
      Offset(padLeft, padTop + plotH),
      Offset(padLeft + plotW, padTop + plotH),
      axisPaint,
    );

    // X-axis tick labels
    final step = math.max(1, (k / 6).ceil());
    for (var i = 1; i <= k; i += step) {
      _drawLabel(
        canvas,
        '$i',
        Offset(scaleX(i) - 3, padTop + plotH + 12),
        AppColors.muted,
        fontSize: 9,
      );
    }

    // Series polyline
    if (subgroups.isNotEmpty) {
      final path = Path();
      for (var i = 0; i < subgroups.length; i++) {
        final s = subgroups[i];
        final pt = Offset(scaleX(s.subgroupId), scaleY(s.mean));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = _seriesColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );

      for (final s in subgroups) {
        final pt = Offset(scaleX(s.subgroupId), scaleY(s.mean));
        final isSelected = s.subgroupId == selectedSubgroupId;
        if (s.outOfControlXbar) {
          canvas.drawCircle(
            pt,
            isSelected ? 7.5 : 6,
            Paint()..color = _limitColor.withValues(alpha: 0.22),
          );
          canvas.drawCircle(pt, 3.8, Paint()..color = _limitColor);
        } else {
          canvas.drawCircle(
            pt,
            isSelected ? 5.2 : 3.2,
            Paint()..color = s.isShifted ? _shiftColor : _seriesColor,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _XbarChartPainter old) =>
      old.subgroups != subgroups ||
      old.limits != limits ||
      old.shiftStart != shiftStart ||
      old.delta != delta ||
      old.selectedSubgroupId != selectedSubgroupId;
}

class _RChartPainter extends CustomPainter {
  final List<St6SubgroupData> subgroups;
  final St6RLimits rLimits;
  final int? selectedSubgroupId;

  _RChartPainter({
    required this.subgroups,
    required this.rLimits,
    required this.selectedSubgroupId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 48.0;
    const padRight = 14.0;
    const padTop = 14.0;
    const padBottom = 26.0;
    final plotW = math.max(10.0, size.width - padLeft - padRight);
    final plotH = math.max(10.0, size.height - padTop - padBottom);
    final k = subgroups.isEmpty ? 1 : subgroups.length;

    final dataMax = subgroups.isEmpty
        ? rLimits.ucl
        : subgroups.map((s) => s.range).reduce(math.max);
    final yMax = math.max(math.max(rLimits.ucl * 1.15, dataMax * 1.15), 1.0);
    double scaleX(int idx) => padLeft + ((idx - 0.5) / k) * plotW;
    double scaleY(double y) => padTop + plotH - (y / yMax) * plotH;

    final uclY = scaleY(rLimits.ucl);
    final clY = scaleY(rLimits.center);
    final lclY = scaleY(rLimits.lcl);

    final limitPaint = Paint()
      ..color = _limitColor
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(padLeft, uclY), Offset(padLeft + plotW, uclY), limitPaint);
    if (rLimits.lcl > 0) {
      canvas.drawLine(Offset(padLeft, lclY), Offset(padLeft + plotW, lclY), limitPaint);
      _drawLabel(canvas, st6Fmt(rLimits.lcl, 1), Offset(padLeft - 5, lclY), _limitColor,
          alignRight: true, weight: FontWeight.w700);
    }
    _drawDashedLine(
      canvas,
      Offset(padLeft, clY),
      Offset(padLeft + plotW, clY),
      Paint()
        ..color = _centerColor
        ..strokeWidth = 1.4,
      dash: 5,
      gap: 3,
    );

    _drawLabel(canvas, st6Fmt(rLimits.ucl, 1), Offset(padLeft - 5, uclY), _limitColor,
        alignRight: true, weight: FontWeight.w700);
    _drawLabel(canvas, st6Fmt(rLimits.center, 1), Offset(padLeft - 5, clY), _centerColor,
        alignRight: true, weight: FontWeight.w700);

    final axisPaint = Paint()
      ..color = const Color(0xFFD1C4C8)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(padLeft, padTop), Offset(padLeft, padTop + plotH), axisPaint);
    canvas.drawLine(
      Offset(padLeft, padTop + plotH),
      Offset(padLeft + plotW, padTop + plotH),
      axisPaint,
    );

    final step = math.max(1, (k / 6).ceil());
    for (var i = 1; i <= k; i += step) {
      _drawLabel(
        canvas,
        '$i',
        Offset(scaleX(i) - 3, padTop + plotH + 12),
        AppColors.muted,
        fontSize: 9,
      );
    }

    if (subgroups.isNotEmpty) {
      final path = Path();
      for (var i = 0; i < subgroups.length; i++) {
        final s = subgroups[i];
        final pt = Offset(scaleX(s.subgroupId), scaleY(s.range));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF0F766E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      for (final s in subgroups) {
        final pt = Offset(scaleX(s.subgroupId), scaleY(s.range));
        final isSelected = s.subgroupId == selectedSubgroupId;
        if (s.outOfControlR) {
          canvas.drawCircle(
            pt,
            isSelected ? 7.0 : 5.5,
            Paint()..color = _limitColor.withValues(alpha: 0.22),
          );
          canvas.drawCircle(pt, 3.6, Paint()..color = _limitColor);
        } else {
          canvas.drawCircle(
            pt,
            isSelected ? 5.0 : 3.0,
            Paint()..color = const Color(0xFF0F766E),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RChartPainter old) =>
      old.subgroups != subgroups ||
      old.rLimits != rLimits ||
      old.selectedSubgroupId != selectedSubgroupId;
}
