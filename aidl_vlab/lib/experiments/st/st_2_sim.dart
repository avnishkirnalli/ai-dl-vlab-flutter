import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_2_math.dart';

const EdgeInsets _st2PopulationPadding = EdgeInsets.fromLTRB(44, 20, 16, 30);
const EdgeInsets _st2SamplingPadding = EdgeInsets.fromLTRB(44, 24, 16, 30);

/// Interactive Sampling Distribution & Central Limit Theorem simulation for ST-2.
class St2Simulation extends StatefulWidget {
  const St2Simulation({super.key});

  @override
  State<St2Simulation> createState() => _St2SimulationState();
}

class _St2SimulationState extends State<St2Simulation> {
  static const int _maxStreamSamples = 2500;
  static const int _initialSeedCount = 500;

  PopulationId _popId = PopulationId.skewed;
  int _sampleSize = 30;
  List<double> _sampleMeans = [];
  SampleRun? _lastSample;
  bool _showNormalOverlay = true;
  bool _isAnimating = false;
  String? _selectedPresetId;
  int? _selectedBinIndex;
  Timer? _streamTimer;

  @override
  void initState() {
    super.initState();
    final pop = st2Populations[_popId]!;
    _sampleMeans = drawMultipleSampleMeans(pop, _sampleSize, _initialSeedCount);
    _lastSample = drawSample(pop, _sampleSize);
  }

  @override
  void dispose() {
    _streamTimer?.cancel();
    _streamTimer = null;
    super.dispose();
  }

  void _stopStream() {
    _streamTimer?.cancel();
    _streamTimer = null;
    _isAnimating = false;
  }

  void _selectPopulation(PopulationId nextPopId) {
    if (_popId == nextPopId) return;
    final targetPop = st2Populations[nextPopId]!;
    setState(() {
      _stopStream();
      _popId = nextPopId;
      _selectedPresetId = null;
      _selectedBinIndex = null;
      _sampleMeans = drawMultipleSampleMeans(
        targetPop,
        _sampleSize,
        _initialSeedCount,
      );
      _lastSample = drawSample(targetPop, _sampleSize);
    });
  }

  void _selectSampleSize(int nextSize) {
    if (_sampleSize == nextSize) return;
    final pop = st2Populations[_popId]!;
    setState(() {
      _stopStream();
      _sampleSize = nextSize;
      _selectedPresetId = null;
      _selectedBinIndex = null;
      _sampleMeans = drawMultipleSampleMeans(
        pop,
        nextSize,
        _initialSeedCount,
      );
      _lastSample = drawSample(pop, nextSize);
    });
  }

  void applyPreset(PresetScenario preset) {
    final targetPop = st2Populations[preset.populationId]!;
    setState(() {
      _stopStream();
      _popId = preset.populationId;
      _sampleSize = preset.sampleSize;
      _selectedPresetId = preset.id;
      _selectedBinIndex = null;
      _sampleMeans = drawMultipleSampleMeans(
        targetPop,
        preset.sampleSize,
        preset.samplesToAdd,
      );
      _lastSample = drawSample(targetPop, preset.sampleSize);
    });
  }

  void _drawOne() {
    final pop = st2Populations[_popId]!;
    final s = drawSample(pop, _sampleSize);
    setState(() {
      _selectedBinIndex = null;
      _lastSample = s;
      _sampleMeans = [..._sampleMeans, s.mean];
    });
  }

  void _addBatch(int count) {
    final pop = st2Populations[_popId]!;
    final batch = drawMultipleSampleMeans(pop, _sampleSize, count);
    final last = drawSample(pop, _sampleSize);
    setState(() {
      _selectedBinIndex = null;
      _lastSample = last;
      _sampleMeans = [..._sampleMeans, ...batch];
    });
  }

  void reset() {
    setState(() {
      _stopStream();
      _selectedPresetId = null;
      _selectedBinIndex = null;
      _sampleMeans = [];
      _lastSample = null;
    });
  }

  void _toggleStream() {
    if (_isAnimating) {
      setState(_stopStream);
      return;
    }
    if (_sampleMeans.length >= _maxStreamSamples) {
      setState(_stopStream);
      return;
    }
    setState(() => _isAnimating = true);
    _streamTimer?.cancel();
    _streamTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!mounted) {
        _streamTimer?.cancel();
        _streamTimer = null;
        return;
      }
      if (_sampleMeans.length >= _maxStreamSamples) {
        setState(_stopStream);
        return;
      }
      final pop = st2Populations[_popId]!;
      final s = drawSample(pop, _sampleSize);
      setState(() {
        _selectedBinIndex = null;
        _lastSample = s;
        _sampleMeans = [..._sampleMeans, s.mean];
        if (_sampleMeans.length >= _maxStreamSamples) {
          _stopStream();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final pop = st2Populations[_popId]!;
    final stats = computeSummaryStats(_sampleMeans);
    final win = samplingWindow(pop, _sampleSize, _sampleMeans.length);
    final hist = computeHistogram(
      _sampleMeans,
      numBins: win.numBins,
      xMin: win.xMin,
      xMax: win.xMax,
    );
    final activePreset = _selectedPresetId == null
        ? null
        : st2PresetScenarios.where((p) => p.id == _selectedPresetId).firstOrNull;
    final selectedBin =
        (_selectedBinIndex != null &&
            _selectedBinIndex! >= 0 &&
            _selectedBinIndex! < hist.bins.length)
        ? hist.bins[_selectedBinIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Guided Scenarios & Setup Card
        _SectionCard(
          title: 'Guided Scenarios & Setup',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 10),
                  title: const Text(
                    'How to use this virtual laboratory',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.maroon,
                    ),
                  ),
                  children: const [
                    _GuideStep(
                      number: 1,
                      text:
                          'Select a Population: pick skewed exponential, uniform, bimodal, or normal.',
                    ),
                    SizedBox(height: 6),
                    _GuideStep(
                      number: 2,
                      text:
                          'Adjust Sample Size (n): compare small samples (n = 2 or 5) with large samples (n = 30 or 120).',
                    ),
                    SizedBox(height: 6),
                    _GuideStep(
                      number: 3,
                      text:
                          'Draw Samples: tap Draw 1 Sample to watch individual points land and form x̄, or add +1,000 samples.',
                    ),
                    SizedBox(height: 6),
                    _GuideStep(
                      number: 4,
                      text:
                          'Inspect Standard Error: compare empirical SD of means against theoretical σ / √n.',
                    ),
                  ],
                ),
              ),
              const Text(
                'Guided Scenarios',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in st2PresetScenarios)
                    ChoiceChip(
                      selected: _selectedPresetId == preset.id,
                      onSelected: (_) => applyPreset(preset),
                      showCheckmark: false,
                      label: Text(preset.title),
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _selectedPresetId == preset.id
                            ? AppColors.maroon
                            : AppColors.ink,
                      ),
                      selectedColor: AppColors.blush,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: _selectedPresetId == preset.id
                            ? AppColors.maroon
                            : AppColors.line,
                      ),
                    ),
                ],
              ),
              if (activePreset != null) ...[
                const SizedBox(height: 10),
                HintBanner(
                  activePreset.description,
                  icon: Icons.lightbulb_outline_rounded,
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                '1. Underlying Population Distribution',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              SegmentPicker<PopulationId>(
                value: _popId,
                onChanged: _selectPopulation,
                items: [
                  for (final id in PopulationId.values)
                    (id, st2Populations[id]!.shortName, null),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                pop.description,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '2. Sample Size (n = $_sampleSize)',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sz in st2SampleSizes)
                    ChoiceChip(
                      selected: _sampleSize == sz,
                      onSelected: (_) => _selectSampleSize(sz),
                      showCheckmark: false,
                      label: Text('n = $sz'),
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _sampleSize == sz
                            ? AppColors.maroon
                            : AppColors.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      selectedColor: AppColors.blush,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: _sampleSize == sz
                            ? AppColors.maroon
                            : AppColors.line,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Theoretical SE = σ / √n = ${st2Fmt(pop.sd, 3)} / √$_sampleSize = ${st2Fmt(win.theoreticalSE, 4)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Sampling Actions Card
        _SectionCard(
          title: 'Sampling Actions',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _drawOne,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: const Text('Draw 1 Sample'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _addBatch(100),
                    style: _actionOutlineStyle(),
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: const Text('+100 Samples'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _addBatch(1000),
                    style: _actionOutlineStyle(),
                    icon: const Icon(Icons.auto_graph_rounded, size: 18),
                    label: const Text('+1,000 Samples'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _toggleStream,
                    style: _actionOutlineStyle(),
                    icon: Icon(
                      _isAnimating
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _isAnimating ? 'Pause Stream' : 'Stream Samples',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: reset,
                    style: _actionOutlineStyle(),
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Reset Data'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                value: _showNormalOverlay,
                onChanged: (v) => setState(() => _showNormalOverlay = v),
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.maroon,
                title: const Text(
                  'Show Theoretical N(μ, σ/√n) Curve',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3. KPI Readouts
        SimMetricWrap(
          maxColumns: 3,
          metrics: [
            SimMetricWrapItem(
              'Pop. Mean (μ)',
              st2Fmt(pop.mean, 3),
              color: AppColors.maroon,
            ),
            SimMetricWrapItem(
              'Empirical Mean',
              stats.count > 0 ? st2Fmt(stats.mean, 3) : '—',
              color: const Color(0xFF2B8A3E),
            ),
            SimMetricWrapItem(
              'Theoretical SE',
              st2Fmt(win.theoreticalSE, 4),
              color: const Color(0xFF1C7ED6),
            ),
            SimMetricWrapItem(
              'Empirical SE',
              stats.count > 1 ? st2Fmt(stats.sd, 4) : '—',
              color: AppColors.ink,
            ),
            SimMetricWrapItem(
              'Sample Skewness',
              st2Fmt(stats.skewness, 2),
              color: AppColors.maroon,
            ),
            SimMetricWrapItem(
              'Predicted Skew',
              st2Fmt(win.theoreticalSkew, 2),
              color: AppColors.muted,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 4. Plot 1: Underlying Population Distribution
        SimPlotCard(
          title: '1. Underlying Population Distribution',
          subtitle:
              'μ = ${st2Fmt(pop.mean, 2)}, σ = ${st2Fmt(pop.sd, 3)}, Skew = ${st2Fmt(pop.skewness, 2)}',
          badge: _CompactBadge(text: 'Shape: ${pop.shortName}'),
          legend: const SimLegend(
            items: [
              SimLegendItem('Population PDF f(x)', AppColors.maroon),
              SimLegendItem('Latest sample dots', AppColors.maroonLight),
              SimLegendItem('Sample mean x̄', Color(0xFFE03131)),
              SimLegendItem('Pop. mean μ', AppColors.maroon, dashed: true),
            ],
          ),
          child: AspectRatio(
            aspectRatio: 1.7,
            child: CustomPaint(
              painter: _PopulationPlotPainter(
                pop: pop,
                lastSample: _lastSample,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 5. Plot 2: Sampling Distribution of the Mean (X̄)
        SimPlotCard(
          title: '2. Sampling Distribution of the Mean (X̄)',
          subtitle: '${_sampleMeans.length} samples (n = $_sampleSize)',
          badge: _CompactBadge(
            text: 'n = $_sampleSize',
            bg: AppColors.rightBg,
            fg: AppColors.right,
          ),
          legend: SimLegend(
            items: [
              const SimLegendItem('Simulated X̄ Histogram', AppColors.maroon),
              if (_showNormalOverlay)
                const SimLegendItem(
                  'Theoretical N(μ, σ/√n)',
                  Color(0xFF1C7ED6),
                ),
              const SimLegendItem('Empirical Mean', Color(0xFF2B8A3E)),
            ],
          ),
          footer: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: selectedBin != null ? AppColors.blush : AppColors.cream,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selectedBin != null ? AppColors.maroon : AppColors.line,
              ),
            ),
            child: Text(
              selectedBin != null
                  ? 'Bin [${st2Fmt(selectedBin.x0, 2)}, ${st2Fmt(selectedBin.x1, 2)}]: count ${selectedBin.count}, density = ${st2Fmt(selectedBin.density, 3)}'
                  : 'Tap any histogram bar to inspect bin count and density.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selectedBin != null
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: selectedBin != null
                    ? AppColors.maroon
                    : AppColors.muted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          child: AspectRatio(
            aspectRatio: 1.5,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final plotSize = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                final normalPeak = win.theoreticalSE > 1e-9
                    ? 1.0 / (win.theoreticalSE * math.sqrt(2.0 * math.pi))
                    : 1.0;
                final yMax = math.max(hist.maxDensity, normalPeak) * 1.15;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    if (hist.bins.isEmpty) return;
                    final vp = PlotViewport(
                      plotSize,
                      xMin: win.xMin,
                      xMax: win.xMax,
                      yMin: 0.0,
                      yMax: yMax,
                      padding: _st2SamplingPadding,
                    );
                    final dataX = vp.toData(details.localPosition).dx;
                    var matched = hist.bins.length - 1;
                    for (var i = 0; i < hist.bins.length; i++) {
                      final bin = hist.bins[i];
                      if (dataX <= bin.x1 || i == hist.bins.length - 1) {
                        matched = i;
                        break;
                      }
                    }
                    setState(() => _selectedBinIndex = matched);
                  },
                  child: CustomPaint(
                    size: plotSize,
                    painter: _SamplingPlotPainter(
                      pop: pop,
                      sampleMeans: _sampleMeans,
                      stats: stats,
                      bins: hist.bins,
                      xMin: win.xMin,
                      xMax: win.xMax,
                      yMax: yMax,
                      theoreticalSE: win.theoreticalSE,
                      showNormalOverlay: _showNormalOverlay,
                      selectedBinIndex: _selectedBinIndex,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  ButtonStyle _actionOutlineStyle() {
    return OutlinedButton.styleFrom(
      minimumSize: const Size(0, 42),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      side: const BorderSide(color: AppColors.line, width: 1.2),
      foregroundColor: AppColors.ink,
      backgroundColor: Colors.white,
      textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
    );
  }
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

class _CompactBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _CompactBadge({
    required this.text,
    this.bg = AppColors.blush,
    this.fg = AppColors.maroon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: fg,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final int number;
  final String text;

  const _GuideStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.blush,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.maroon,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.muted,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _PopulationPlotPainter extends CustomPainter {
  final PopulationConfig pop;
  final SampleRun? lastSample;

  const _PopulationPlotPainter({required this.pop, required this.lastSample});

  @override
  void paint(Canvas canvas, Size size) {
    const steps = 120;
    final xMin = pop.domainMin;
    final xMax = pop.domainMax;
    final xSpan = math.max(1e-6, xMax - xMin);

    var maxPdf = 0.01;
    final pts = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final x = xMin + (i / steps) * xSpan;
      final y = pop.pdf(x);
      pts.add(Offset(x, y));
      if (y > maxPdf) maxPdf = y;
    }
    maxPdf *= 1.15;

    final vp = PlotViewport(
      size,
      xMin: xMin,
      xMax: xMax,
      yMin: 0.0,
      yMax: maxPdf,
      padding: _st2PopulationPadding,
    );
    final style = const SimPlotStyle.light();

    paintAxesAndGrid(
      canvas,
      vp,
      style,
      yLabel: 'f(x)',
      drawZeroAxes: false,
      xTickFormat: (v) => v.toStringAsFixed(1),
    );

    final rect = vp.plotRect;
    const stripHeight = 22.0;
    final pdfBottom = math.max(rect.top + 12.0, rect.bottom - stripHeight);
    final pdfHeight = math.max(10.0, pdfBottom - rect.top);
    double pdfSy(double y) =>
        pdfBottom - (y / maxPdf).clamp(0.0, 1.2) * pdfHeight;

    canvas.save();
    canvas.clipRect(rect);

    if (pts.isNotEmpty) {
      final fillPath = Path()..moveTo(vp.sx(pts.first.dx), pdfBottom);
      final linePath = Path()..moveTo(vp.sx(pts.first.dx), pdfSy(pts.first.dy));
      for (var i = 0; i < pts.length; i++) {
        final px = vp.sx(pts[i].dx);
        final py = pdfSy(pts[i].dy);
        fillPath.lineTo(px, py);
        if (i > 0) linePath.lineTo(px, py);
      }
      fillPath
        ..lineTo(vp.sx(pts.last.dx), pdfBottom)
        ..close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.maroon.withValues(alpha: 0.35),
              AppColors.maroon.withValues(alpha: 0.04),
            ],
          ).createShader(Rect.fromLTRB(rect.left, rect.top, rect.right, pdfBottom)),
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = AppColors.maroon
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // PDF baseline above strip
    canvas.drawLine(
      Offset(rect.left, pdfBottom),
      Offset(rect.right, pdfBottom),
      Paint()
        ..color = AppColors.maroonDark.withValues(alpha: 0.45)
        ..strokeWidth = 1.2,
    );

    // Population mean dashed vertical line
    final meanX = vp.sx(pop.mean).clamp(rect.left, rect.right).toDouble();
    paintDashedLine(
      canvas,
      Offset(meanX, rect.top),
      Offset(meanX, pdfBottom),
      Paint()
        ..color = AppColors.maroon
        ..strokeWidth = 1.8,
    );
    final meanLabel = 'μ = ${st2Fmt(pop.mean, 2)}';
    final meanTp = TextPainter(
      text: TextSpan(
        text: meanLabel,
        style: const TextStyle(
          color: AppColors.maroon,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelX = (meanX + 4 + meanTp.width <= rect.right)
        ? meanX + 4
        : math.max(rect.left + 2, meanX - meanTp.width - 4);
    meanTp.paint(canvas, Offset(labelX, rect.top + 4));

    // Observation strip track
    final stripTop = pdfBottom + 3.0;
    final stripRect = Rect.fromLTRB(
      rect.left + 2,
      stripTop,
      rect.right - 2,
      rect.bottom - 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stripRect, const Radius.circular(4)),
      Paint()..color = AppColors.cream,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stripRect, const Radius.circular(4)),
      Paint()
        ..color = AppColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final sample = lastSample;
    if (sample != null) {
      final cy = stripRect.center.dy;
      final dotFill = Paint()..color = AppColors.maroon.withValues(alpha: 0.55);
      final dotStroke = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;

      for (final pt in sample.points) {
        final cx = vp.sx(pt.clamp(xMin, xMax));
        canvas.drawCircle(Offset(cx, cy), 3.2, dotFill);
        canvas.drawCircle(Offset(cx, cy), 3.2, dotStroke);
      }

      final smX = vp.sx(sample.mean.clamp(xMin, xMax));
      const r = 5.5;
      final diamond = Path()
        ..moveTo(smX, cy - r)
        ..lineTo(smX + r, cy)
        ..lineTo(smX, cy + r)
        ..lineTo(smX - r, cy)
        ..close();
      canvas.drawPath(diamond, Paint()..color = const Color(0xFFE03131));
      canvas.drawPath(
        diamond,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      final smTp = TextPainter(
        text: TextSpan(
          text: 'x̄ = ${st2Fmt(sample.mean, 2)}',
          style: const TextStyle(
            color: Color(0xFFE03131),
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final smLabelX = (smX - smTp.width / 2)
          .clamp(rect.left + 2, math.max(rect.left + 2, rect.right - smTp.width - 2))
          .toDouble();
      final smLabelY = math.max(rect.top + 2, stripTop - smTp.height - 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(smLabelX - 3, smLabelY - 1, smTp.width + 6, smTp.height + 2),
          const Radius.circular(4),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      smTp.paint(canvas, Offset(smLabelX, smLabelY));
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_PopulationPlotPainter oldDelegate) =>
      oldDelegate.pop.id != pop.id || oldDelegate.lastSample != lastSample;
}

class _SamplingPlotPainter extends CustomPainter {
  final PopulationConfig pop;
  final List<double> sampleMeans;
  final SummaryStats stats;
  final List<HistogramBin> bins;
  final double xMin;
  final double xMax;
  final double yMax;
  final double theoreticalSE;
  final bool showNormalOverlay;
  final int? selectedBinIndex;

  const _SamplingPlotPainter({
    required this.pop,
    required this.sampleMeans,
    required this.stats,
    required this.bins,
    required this.xMin,
    required this.xMax,
    required this.yMax,
    required this.theoreticalSE,
    required this.showNormalOverlay,
    required this.selectedBinIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final vp = PlotViewport(
      size,
      xMin: xMin,
      xMax: xMax,
      yMin: 0.0,
      yMax: yMax,
      padding: _st2SamplingPadding,
    );
    final style = const SimPlotStyle.light();

    paintAxesAndGrid(
      canvas,
      vp,
      style,
      yLabel: 'Density',
      drawZeroAxes: false,
      xTickFormat: (v) => v.toStringAsFixed(2),
    );

    final rect = vp.plotRect;
    canvas.save();
    canvas.clipRect(rect);

    // ±1 SE shaded band
    if (showNormalOverlay) {
      final bandLeft = vp.sx(pop.mean - theoreticalSE);
      final bandRight = vp.sx(pop.mean + theoreticalSE);
      if (bandRight > bandLeft) {
        canvas.drawRect(
          Rect.fromLTRB(bandLeft, rect.top, bandRight, rect.bottom),
          Paint()..color = AppColors.maroon.withValues(alpha: 0.07),
        );
      }
    }

    // Histogram bars
    for (var i = 0; i < bins.length; i++) {
      final bin = bins[i];
      final bx0 = vp.sx(bin.x0);
      final bx1 = vp.sx(bin.x1);
      final bw = math.max(1.0, bx1 - bx0 - 1.0);
      final topY = vp.sy(bin.density);
      final bottomY = vp.sy(0.0);
      final bh = math.max(0.0, bottomY - topY);
      if (bh <= 0.0) continue;

      final barRect = Rect.fromLTWH(bx0, topY, bw, bh);
      final isSelected = selectedBinIndex == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(barRect, const Radius.circular(1.5)),
        Paint()
          ..color = isSelected
              ? AppColors.gold.withValues(alpha: 0.85)
              : AppColors.maroon.withValues(alpha: 0.68),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(barRect, const Radius.circular(1.5)),
        Paint()
          ..color = isSelected ? AppColors.maroonDark : AppColors.maroonDark.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 1.8 : 0.75,
      );
    }

    // Theoretical Normal overlay N(μ, σ/√n)
    if (showNormalOverlay) {
      const steps = 100;
      final xSpan = math.max(1e-6, xMax - xMin);
      final path = Path();
      for (var i = 0; i <= steps; i++) {
        final x = xMin + (i / steps) * xSpan;
        final y = cltNormalPdf(x, pop.mean, theoreticalSE);
        final px = vp.sx(x);
        final py = vp.sy(y);
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF1C7ED6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Theoretical mean line (μ)
    final meanX = vp.sx(pop.mean).clamp(rect.left, rect.right).toDouble();
    paintDashedLine(
      canvas,
      Offset(meanX, rect.top),
      Offset(meanX, rect.bottom),
      Paint()
        ..color = AppColors.maroon
        ..strokeWidth = 1.9,
    );
    final meanTp = TextPainter(
      text: TextSpan(
        text: 'μ = ${st2Fmt(pop.mean, 2)}',
        style: const TextStyle(
          color: AppColors.maroon,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelX = (meanX + 4 + meanTp.width <= rect.right)
        ? meanX + 4
        : math.max(rect.left + 2, meanX - meanTp.width - 4);
    meanTp.paint(canvas, Offset(labelX, rect.top + 4));

    // Empirical mean line
    if (sampleMeans.isNotEmpty) {
      final empX = vp.sx(stats.mean).clamp(rect.left, rect.right).toDouble();
      canvas.drawLine(
        Offset(empX, rect.top + 18),
        Offset(empX, rect.bottom),
        Paint()
          ..color = const Color(0xFF2B8A3E)
          ..strokeWidth = 2.2,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_SamplingPlotPainter oldDelegate) =>
      oldDelegate.pop.id != pop.id ||
      oldDelegate.sampleMeans != sampleMeans ||
      oldDelegate.showNormalOverlay != showNormalOverlay ||
      oldDelegate.selectedBinIndex != selectedBinIndex ||
      oldDelegate.theoreticalSE != theoreticalSE;
}
