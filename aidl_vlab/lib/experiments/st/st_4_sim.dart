import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_4_math.dart';

const List<int> _resampleCounts = [500, 1000, 2000, 5000];
const Color _groupAColor = Color(0xFF1D4ED8);
const Color _groupBColor = Color(0xFF800000);
const Color _ciGreen = Color(0xFF16A34A);
const Color _tailRed = Color(0xFFDC2626);

/// Interactive Bootstrap & Permutation Testing simulation for ST-4.
class St4Simulation extends StatefulWidget {
  const St4Simulation({super.key});

  @override
  State<St4Simulation> createState() => _St4SimulationState();
}

class _St4SimulationState extends State<St4Simulation> {
  St4ResampleMode _mode = St4ResampleMode.bootstrap;
  int _presetIndex = 0;
  St4StatisticId _stat = St4StatisticId.diffMeans;
  int _resamples = 1000;

  late String _groupAName;
  late String _groupBName;
  late List<double> _groupA;
  late List<double> _groupB;
  String _dataError = '';

  late final TextEditingController _groupACtrl;
  late final TextEditingController _groupBCtrl;

  St4BootstrapResult? _bootResult;
  St4PermutationResult? _permResult;

  @override
  void initState() {
    super.initState();
    final p = st4Presets[0];
    _groupAName = p.groupAName;
    _groupBName = p.groupBName;
    _groupA = List<double>.of(p.groupA);
    _groupB = List<double>.of(p.groupB);
    _groupACtrl = TextEditingController(text: _formatList(_groupA));
    _groupBCtrl = TextEditingController(text: _formatList(_groupB));
    _runCurrent();
  }

  @override
  void dispose() {
    _groupACtrl.dispose();
    _groupBCtrl.dispose();
    super.dispose();
  }

  String _formatList(List<double> values) =>
      values.map((v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v').join(', ');

  List<double>? _parseNumbers(String raw) {
    final parts = raw
        .split(RegExp(r'[,\s]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length < 2) return null;
    final out = <double>[];
    for (final p in parts) {
      final v = double.tryParse(p);
      if (v == null || !v.isFinite) return null;
      out.add(v);
    }
    return out;
  }

  void _selectPreset(int index) {
    final p = st4Presets[index];
    setState(() {
      _presetIndex = index;
      _groupAName = p.groupAName;
      _groupBName = p.groupBName;
      _groupA = List<double>.of(p.groupA);
      _groupB = List<double>.of(p.groupB);
      _groupACtrl.text = _formatList(_groupA);
      _groupBCtrl.text = _formatList(_groupB);
      _dataError = '';
      _runCurrent();
    });
  }

  void _applyCustomData() {
    final a = _parseNumbers(_groupACtrl.text);
    final b = _parseNumbers(_groupBCtrl.text);
    if (a == null || b == null) {
      setState(() {
        _dataError =
            'Enter at least 2 finite comma-separated numbers for both Group A and Group B.';
      });
      return;
    }
    setState(() {
      _presetIndex = -1;
      _groupAName = 'Group A (Custom)';
      _groupBName = 'Group B (Custom)';
      _groupA = a;
      _groupB = b;
      _dataError = '';
      _runCurrent();
    });
  }

  void _runCurrent() {
    if (_mode == St4ResampleMode.bootstrap) {
      _bootResult = st4RunBootstrap(_groupA, _groupB, _stat, _resamples);
    } else {
      _permResult = st4RunPermutationTest(_groupA, _groupB, _stat, _resamples);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCombs = st4Combinations(_groupA.length + _groupB.length, _groupA.length);
    final isExact = totalCombs <= 5000;
    final presetDesc = _presetIndex >= 0
        ? st4Presets[_presetIndex].description
        : 'Custom data (n₁ = ${_groupA.length}, n₂ = ${_groupB.length}).';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSetupCard(presetDesc, isExact, totalCombs),
        const SizedBox(height: 12),
        _buildDataPlotCard(),
        const SizedBox(height: 12),
        _buildResultCard(),
      ],
    );
  }

  Widget _buildSetupCard(String presetDesc, bool isExact, int totalCombs) {
    return _SectionCard(
      title: 'Resampling setup',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Method'),
          const SizedBox(height: 6),
          SegmentPicker<St4ResampleMode>(
            value: _mode,
            items: [for (final m in St4ResampleMode.values) (m, m.label, null)],
            onChanged: (next) {
              setState(() {
                _mode = next;
                _runCurrent();
              });
            },
          ),
          const SizedBox(height: 10),
          const _FieldLabel('Dataset preset'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < st4Presets.length; i++)
                ChoiceChip(
                  selected: _presetIndex == i,
                  showCheckmark: false,
                  label: Text(st4Presets[i].shortLabel),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _presetIndex == i ? AppColors.maroon : AppColors.ink,
                  ),
                  selectedColor: AppColors.blush,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: _presetIndex == i ? AppColors.maroon : AppColors.line,
                  ),
                  onSelected: (_) => _selectPreset(i),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            presetDesc,
            style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35),
          ),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 4),
              title: const Text(
                'Edit custom data',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
              children: [
                TextField(
                  controller: _groupACtrl,
                  decoration: _inputDecoration('Group A values'),
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _groupBCtrl,
                  decoration: _inputDecoration('Group B values'),
                  style: const TextStyle(fontSize: 13),
                ),
                if (_dataError.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _dataError,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.wrong,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: _applyCustomData,
                    style: _outlineStyle(),
                    child: const Text('Apply data', style: TextStyle(fontSize: 13.5)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const _FieldLabel('Test statistic'),
          const SizedBox(height: 6),
          SegmentPicker<St4StatisticId>(
            value: _stat,
            items: [
              for (final s in St4StatisticId.values) (s, s.shortName, null),
            ],
            onChanged: (next) {
              setState(() {
                _stat = next;
                _runCurrent();
              });
            },
          ),
          const SizedBox(height: 4),
          Text(
            '${_stat.fullName} · ${_stat.formula}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          _FieldLabel(
            _mode == St4ResampleMode.bootstrap
                ? 'Bootstrap resamples (B)'
                : (isExact
                      ? 'Permutation splits (exact: $totalCombs splits)'
                      : 'Monte Carlo shuffles (M)'),
          ),
          const SizedBox(height: 6),
          if (_mode == St4ResampleMode.bootstrap || !isExact)
            SegmentPicker<int>(
              value: _resamples,
              items: [for (final n in _resampleCounts) (n, '$n', null)],
              onChanged: (n) {
                setState(() {
                  _resamples = n;
                  _runCurrent();
                });
              },
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => setState(_runCurrent),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.shuffle_rounded, size: 18),
                label: Text(
                  _mode == St4ResampleMode.bootstrap
                      ? 'Run Bootstrap'
                      : 'Run Permutation',
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _selectPreset(0),
                style: _outlineStyle(),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset', style: TextStyle(fontSize: 13.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDataPlotCard() {
    final meanA = st4Mean(_groupA);
    final meanB = st4Mean(_groupB);
    final medA = st4Median(_groupA);
    final medB = st4Median(_groupB);

    return _SectionCard(
      title: 'Observed group data',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 118,
            child: CustomPaint(
              painter: _StripPlotPainter(
                groupA: _groupA,
                groupB: _groupB,
                meanA: meanA,
                meanB: meanB,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _LegendDot(
                color: _groupAColor,
                label: '$_groupAName (n=${_groupA.length}, mean=${st4Fmt(meanA, decimals: 2)}, med=${st4Fmt(medA, decimals: 2)})',
              ),
              _LegendDot(
                color: _groupBColor,
                label: '$_groupBName (n=${_groupB.length}, mean=${st4Fmt(meanB, decimals: 2)}, med=${st4Fmt(medB, decimals: 2)})',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    if (_mode == St4ResampleMode.bootstrap) {
      final res = _bootResult;
      if (res == null) return const SizedBox.shrink();
      final hist = st4BuildHistogram(res.resampleValues);
      return _SectionCard(
        title: 'Bootstrap distribution',
        headerTrailing: const Text(
          '95% Percentile CI',
          style: TextStyle(
            fontSize: 12,
            color: _ciGreen,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _CompactMetric('Observed', st4Fmt(res.observed)),
                const SizedBox(width: 8),
                _CompactMetric('Boot SE', st4Fmt(res.bootstrapSE)),
                const SizedBox(width: 8),
                _CompactMetric(
                  'CI Width',
                  st4Fmt(res.ciUpper - res.ciLower),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.rightBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '95% CI: [${st4Fmt(res.ciLower)}, ${st4Fmt(res.ciUpper)}]',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF136C3D),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 185,
              child: CustomPaint(
                painter: _HistogramPainter(
                  bins: hist.bins,
                  maxCount: hist.maxCount,
                  observed: res.observed,
                  ciLower: res.ciLower,
                  ciUpper: res.ciUpper,
                  isPermutation: false,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _LegendDot(color: _ciGreen, label: 'Inside 95% CI'),
                _LegendDot(color: _groupBColor, label: 'Observed statistic'),
              ],
            ),
          ],
        ),
      );
    }

    final res = _permResult;
    if (res == null) return const SizedBox.shrink();
    final hist = st4BuildHistogram(res.nullValues);
    final badge = res.exactAvailable
        ? 'Exact (${res.totalShuffles} splits)'
        : 'Monte Carlo (M=${res.totalShuffles})';

    return _SectionCard(
      title: 'Permutation null distribution',
      headerTrailing: Text(
        badge,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.maroon,
          fontWeight: FontWeight.w800,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _CompactMetric('Observed', st4Fmt(res.observed)),
              const SizedBox(width: 8),
              _CompactMetric(
                'Extreme',
                '${res.extremeCount}/${res.totalShuffles}',
              ),
              const SizedBox(width: 8),
              _CompactMetric('p-value', st4Fmt(res.pValue, decimals: 4)),
            ],
          ),
          const SizedBox(height: 8),
          HintBanner(
            res.exactAvailable
                ? 'Exact two-sided p = ${res.extremeCount} / ${res.totalShuffles} = ${st4Fmt(res.pValue, decimals: 4)}.'
                : 'Phipson-Smyth two-sided p = (${res.extremeCount} + 1) / (${res.totalShuffles} + 1) = ${st4Fmt(res.pValue, decimals: 4)}.',
            icon: Icons.info_outline_rounded,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 185,
            child: CustomPaint(
              painter: _HistogramPainter(
                bins: hist.bins,
                maxCount: hist.maxCount,
                observed: res.observed,
                isPermutation: true,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _LegendDot(color: _tailRed, label: '|T| ≥ |T_obs|'),
              _LegendDot(color: Color(0xFF93C5FD), label: '|T| < |T_obs|'),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) => InputDecoration(
    labelText: label,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
  );

  ButtonStyle _outlineStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size(0, 42),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    side: const BorderSide(color: AppColors.line, width: 1.2),
    foregroundColor: AppColors.ink,
    backgroundColor: Colors.white,
  );
}

class _StripPlotPainter extends CustomPainter {
  final List<double> groupA;
  final List<double> groupB;
  final double meanA;
  final double meanB;

  const _StripPlotPainter({
    required this.groupA,
    required this.groupB,
    required this.meanA,
    required this.meanB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...groupA, ...groupB];
    if (all.isEmpty) return;
    final minVal = all.reduce(math.min);
    final maxVal = all.reduce(math.max);
    final pad = math.max(0.5, (maxVal - minVal) * 0.1);
    final lo = minVal - pad;
    final hi = maxVal + pad;
    const left = 24.0;
    const right = 14.0;
    final plotW = size.width - left - right;
    if (plotW <= 0) return;

    double px(double v) => left + ((v - lo) / (hi - lo)) * plotW;

    final axisY = size.height - 22;
    canvas.drawLine(
      Offset(left, axisY),
      Offset(size.width - right, axisY),
      Paint()..color = const Color(0xFFCBD5E1),
    );

    for (var i = 0; i <= 4; i++) {
      final tick = lo + (hi - lo) * i / 4;
      final x = px(tick);
      final tp = TextPainter(
        text: TextSpan(
          text: tick.toStringAsFixed(1),
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, axisY + 5));
    }

    const yA = 28.0;
    const yB = 64.0;

    void drawRow(List<double> values, double y, Color color, double mean, String label) {
      final lbl = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lbl.paint(canvas, Offset(4, y - lbl.height / 2));

      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        Paint()..color = AppColors.line,
      );
      for (final v in values) {
        canvas.drawCircle(
          Offset(px(v), y),
          4.8,
          Paint()..color = color.withValues(alpha: 0.72),
        );
      }
      final mx = px(mean);
      final diamond = Path()
        ..moveTo(mx, y - 8)
        ..lineTo(mx + 6, y)
        ..lineTo(mx, y + 8)
        ..lineTo(mx - 6, y)
        ..close();
      canvas.drawPath(diamond, Paint()..color = color);
      canvas.drawPath(
        diamond,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    drawRow(groupA, yA, _groupAColor, meanA, 'A');
    drawRow(groupB, yB, _groupBColor, meanB, 'B');
  }

  @override
  bool shouldRepaint(_StripPlotPainter old) =>
      old.groupA != groupA || old.groupB != groupB;
}

class _HistogramPainter extends CustomPainter {
  final List<St4HistBin> bins;
  final int maxCount;
  final double observed;
  final double? ciLower;
  final double? ciUpper;
  final bool isPermutation;

  const _HistogramPainter({
    required this.bins,
    required this.maxCount,
    required this.observed,
    this.ciLower,
    this.ciUpper,
    required this.isPermutation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bins.isEmpty || maxCount <= 0) return;
    const padLeft = 14.0;
    const padRight = 14.0;
    const padTop = 14.0;
    const padBottom = 24.0;
    final plotW = size.width - padLeft - padRight;
    final plotH = size.height - padTop - padBottom;
    if (plotW <= 0 || plotH <= 0) return;

    final minVal = math.min(bins.first.x0, isPermutation ? -observed.abs() : observed);
    final maxVal = math.max(bins.last.x1, isPermutation ? observed.abs() : observed);
    final range = math.max(1e-6, maxVal - minVal);
    double px(double v) => padLeft + ((v - minVal) / range) * plotW;

    for (final bin in bins) {
      final barH = (bin.count / maxCount) * plotH;
      final x0 = px(bin.x0);
      final x1 = px(bin.x1);
      final mid = (bin.x0 + bin.x1) / 2;

      Color color = const Color(0xFF93C5FD);
      if (isPermutation) {
        if (mid.abs() >= observed.abs() - 1e-9) {
          color = _tailRed.withValues(alpha: 0.78);
        }
      } else if (ciLower != null && ciUpper != null) {
        if (bin.x1 >= ciLower! && bin.x0 <= ciUpper!) {
          color = _ciGreen.withValues(alpha: 0.65);
        }
      }

      canvas.drawRect(
        Rect.fromLTWH(
          x0,
          size.height - padBottom - barH,
          math.max(1.0, x1 - x0 - 1.0),
          barH,
        ),
        Paint()..color = color,
      );
    }

    final baseY = size.height - padBottom;
    canvas.drawLine(
      Offset(padLeft, baseY),
      Offset(size.width - padRight, baseY),
      Paint()..color = const Color(0xFF94A3B8),
    );

    if (!isPermutation && ciLower != null && ciUpper != null) {
      final ciPaint = Paint()
        ..color = _ciGreen
        ..strokeWidth = 2;
      for (final edge in [ciLower!, ciUpper!]) {
        final ex = px(edge);
        canvas.drawLine(Offset(ex, padTop), Offset(ex, baseY), ciPaint);
      }
    }

    final obsPaint = Paint()
      ..color = isPermutation ? const Color(0xFFEA580C) : _groupBColor
      ..strokeWidth = 2.2;
    canvas.drawLine(Offset(px(observed), padTop), Offset(px(observed), baseY), obsPaint);
    if (isPermutation) {
      canvas.drawLine(
        Offset(px(-observed), padTop),
        Offset(px(-observed), baseY),
        obsPaint,
      );
    }

    for (var i = 0; i <= 4; i++) {
      final tick = minVal + (maxVal - minVal) * i / 4;
      final tx = px(tick);
      final tp = TextPainter(
        text: TextSpan(
          text: tick.toStringAsFixed(1),
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(tx - tp.width / 2, baseY + 5));
    }
  }

  @override
  bool shouldRepaint(_HistogramPainter old) => true;
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? headerTrailing;
  final Widget child;
  const _SectionCard({
    required this.title,
    this.headerTrailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 4)),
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
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  ?headerTrailing,
                ],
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

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
      ),
    );
  }
}

class _CompactMetric extends StatelessWidget {
  final String label;
  final String value;
  const _CompactMetric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7F2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.maroon,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}
