import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_8_math.dart';

const Color _seriesColor = Color(0xFF1E293B);
const Color _forecastColor = Color(0xFF990000);
const Color _trendColor = Color(0xFF0F766E);
const Color _seasonalColor = Color(0xFF1C7ED6);
const Color _remColor = Color(0xFFD9480F);

/// Interactive Time Series Decomposition, ADF, ACF/PACF, and ARIMA simulation for ST-8.
class St8Simulation extends StatefulWidget {
  const St8Simulation({super.key});

  @override
  State<St8Simulation> createState() => _St8SimulationState();
}

class _St8SimulationState extends State<St8Simulation> {
  St8SeriesPreset _preset = St8SeriesPreset.combined;
  int _length = 96;
  int _seed = 2026;
  double _noiseSd = 2.0;
  int _period = 12;
  double _phi = 0.7;
  St8DecompMode _decompMode = St8DecompMode.additive;
  bool _useSeasonallyAdjusted = false;
  St8AdfDeterministic _adfDet = St8AdfDeterministic.constant;
  final int _adfLags = 1;
  int _p = 1;
  int _d = 1;
  int _q = 0;
  int _horizon = 12;
  int _interval = 95;
  bool _includeConstant = true;

  @override
  Widget build(BuildContext context) {
    final series = st8GenerateSeries(
      St8SeriesConfig(
        preset: _preset,
        length: _length,
        seed: _seed,
        noiseSd: _noiseSd,
        period: _period,
        phi: _phi,
      ),
    );

    St8Decomposition? decomp;
    String? decompError;
    try {
      decomp = st8DecomposeSeries(series.values, _period, mode: _decompMode);
    } catch (e) {
      decompError = e.toString().replaceFirst('Invalid argument(s): ', '');
    }

    final workingValues = (_useSeasonallyAdjusted && decomp != null)
        ? st8SeasonallyAdjust(series.values, decomp)
        : series.values;

    final acfPacf = st8CalculateAcfPacf(
      st8FirstDifference(workingValues, _d),
      maxLag: math.min(18, (workingValues.length - _d) ~/ 3),
    );
    final adf = st8AugmentedDickeyFuller(
      st8FirstDifference(workingValues, _d),
      lags: _adfLags,
      deterministic: _adfDet,
    );

    St8ArimaFit? arima;
    String? arimaError;
    try {
      arima = st8FitArima(
        workingValues,
        St8ArimaConfig(
          p: _p,
          d: _d,
          q: _q,
          horizon: _horizon,
          interval: _interval,
          includeConstant: _includeConstant,
        ),
      );
    } catch (e) {
      arimaError = e.toString().replaceFirst('Invalid argument(s): ', '');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSeriesCard(),
        const SizedBox(height: 12),
        _buildForecastChartCard(workingValues, arima),
        const SizedBox(height: 12),
        _buildArimaControlsCard(arima, arimaError),
        const SizedBox(height: 12),
        _buildStationarityCard(adf, acfPacf),
        const SizedBox(height: 12),
        _buildDecompCard(decomp, decompError),
        if (arima != null) ...[
          const SizedBox(height: 12),
          _buildForecastTableCard(arima),
        ],
      ],
    );
  }

  Widget _buildSeriesCard() {
    const presetLabels = {
      St8SeriesPreset.combined: 'Combined',
      St8SeriesPreset.ar1: 'AR(1)',
      St8SeriesPreset.randomWalk: 'Random Walk',
      St8SeriesPreset.trend: 'Trend',
      St8SeriesPreset.seasonal: 'Seasonal',
    };
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '01  TIME SERIES DATA',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in presetLabels.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _preset == entry.key,
                  onSelected: (_) => setState(() => _preset = entry.key),
                  selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _preset == entry.key ? AppColors.maroon : AppColors.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SimSlider(
            label: 'Series Length (n)',
            value: _length.toDouble(),
            min: 48,
            max: 160,
            divisions: 14,
            format: (v) => '${v.round()}',
            onChanged: (v) => setState(() {
              _length = v.round();
              _period = _period.clamp(2, _length ~/ 2);
            }),
          ),
          SimSlider(
            label: 'Noise Std Dev (σ)',
            value: _noiseSd,
            min: 0.5,
            max: 6.0,
            divisions: 55,
            format: (v) => st8Fmt(v, 1),
            onChanged: (v) =>
                setState(() => _noiseSd = double.parse(v.toStringAsFixed(1))),
          ),
          if (_preset == St8SeriesPreset.ar1)
            SimSlider(
              label: 'AR(1) Coefficient (φ)',
              value: _phi,
              min: -0.9,
              max: 0.9,
              divisions: 18,
              format: (v) => st8Fmt(v, 2),
              onChanged: (v) =>
                  setState(() => _phi = double.parse(v.toStringAsFixed(2))),
            ),
          if (_preset == St8SeriesPreset.seasonal ||
              _preset == St8SeriesPreset.combined)
            SimSlider(
              label: 'Seasonal Period (m)',
              value: _period.toDouble().clamp(4, 24),
              min: 4,
              max: 24,
              divisions: 20,
              format: (v) => '${v.round()}',
              onChanged: (v) => setState(() => _period = v.round()),
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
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
                  minimumSize: const Size(0, 42),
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

  Widget _buildForecastChartCard(
    List<double> values,
    St8ArimaFit? arima,
  ) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                'Series & ARIMA Forecast',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                'ARIMA($_p,$_d,$_q) • $_interval% PI',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: const [
              _LegendDot(color: _seriesColor, label: 'Observed'),
              _LegendDot(color: _forecastColor, label: 'Forecast'),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 210,
            child: CustomPaint(
              painter: _ForecastChartPainter(
                values: values,
                forecasts: arima?.forecasts ?? const [],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArimaControlsCard(St8ArimaFit? arima, String? error) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '02  ARIMA(p, d, q) MODEL',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 8),
          _OrderRow(
            label: 'p (AR)',
            values: const [0, 1, 2, 3],
            selected: _p,
            onSelect: (v) => setState(() => _p = v),
          ),
          const SizedBox(height: 6),
          _OrderRow(
            label: 'd (Diff)',
            values: const [0, 1, 2],
            selected: _d,
            onSelect: (v) => setState(() => _d = v),
          ),
          const SizedBox(height: 6),
          _OrderRow(
            label: 'q (MA)',
            values: const [0, 1, 2, 3],
            selected: _q,
            onSelect: (v) => setState(() => _q = v),
          ),
          const SizedBox(height: 8),
          SimSlider(
            label: 'Forecast Horizon (h)',
            value: _horizon.toDouble(),
            min: 4,
            max: 24,
            divisions: 20,
            format: (v) => '${v.round()}',
            onChanged: (v) => setState(() => _horizon = v.round()),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _PillBtn(
                label: '80% PI',
                selected: _interval == 80,
                onTap: () => setState(() => _interval = 80),
              ),
              _PillBtn(
                label: '95% PI',
                selected: _interval == 95,
                onTap: () => setState(() => _interval = 95),
              ),
              _PillBtn(
                label: _includeConstant ? 'Constant: On' : 'Constant: Off',
                selected: _includeConstant,
                onTap: () =>
                    setState(() => _includeConstant = !_includeConstant),
              ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(fontSize: 12, color: AppColors.wrong),
            ),
          ] else if (arima != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniKpi(label: 'AIC', value: st8Fmt(arima.aic, 1)),
                _MiniKpi(label: 'σ² (Res)', value: st8Fmt(arima.sigma2, 2)),
                _MiniKpi(label: 'Used n', value: '${arima.observationsUsed}'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'AR: ${arima.ar.isEmpty ? "none" : arima.ar.map((v) => st8Fmt(v, 3)).join(", ")}'
              '  •  MA: ${arima.ma.isEmpty ? "none" : arima.ma.map((v) => st8Fmt(v, 3)).join(", ")}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStationarityCard(St8AdfResult adf, St8AcfPacfResult corr) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '03  STATIONARITY (ADF) & ACF / PACF',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final det in St8AdfDeterministic.values)
                _PillBtn(
                  label: det == St8AdfDeterministic.none
                      ? 'No Const'
                      : det == St8AdfDeterministic.constant
                          ? 'Constant'
                          : 'Trend',
                  selected: _adfDet == det,
                  onTap: () => setState(() => _adfDet = det),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MiniKpi(label: 'ADF Stat', value: st8Fmt(adf.statistic, 2)),
              _MiniKpi(label: 'p-value band', value: adf.pValueBand),
              _MiniKpi(
                label: '5% Critical',
                value: st8Fmt(adf.criticalValues.five, 2),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: adf.rejected ? AppColors.rightBg : AppColors.wrongBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              adf.decision,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: adf.rejected ? AppColors.right : AppColors.wrong,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'ACF (d = $_d, ±${st8Fmt(corr.confidence, 2)} band)',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 105,
            child: CustomPaint(
              painter: _CorrelogramPainter(
                points: corr.acf,
                confidence: corr.confidence,
                color: _seasonalColor,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'PACF (d = $_d)',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 105,
            child: CustomPaint(
              painter: _CorrelogramPainter(
                points: corr.pacf,
                confidence: corr.confidence,
                color: _trendColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDecompCard(St8Decomposition? decomp, String? error) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Text(
                '04  DECOMPOSITION',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  _PillBtn(
                    label: 'Additive',
                    selected: _decompMode == St8DecompMode.additive,
                    onTap: () =>
                        setState(() => _decompMode = St8DecompMode.additive),
                  ),
                  _PillBtn(
                    label: 'Mult.',
                    selected: _decompMode == St8DecompMode.multiplicative,
                    onTap: () => setState(
                      () => _decompMode = St8DecompMode.multiplicative,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (error != null)
            Text(
              error,
              style: const TextStyle(fontSize: 12, color: AppColors.wrong),
            )
          else if (decomp != null) ...[
            const Text('Trend',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            SizedBox(
              height: 70,
              child: CustomPaint(
                painter: _MiniSeriesPainter(
                  values: decomp.trend,
                  color: _trendColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text('Seasonal',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            SizedBox(
              height: 70,
              child: CustomPaint(
                painter: _MiniSeriesPainter(
                  values: [
                    for (var i = 0; i < decomp.trend.length; i++)
                      decomp.seasonal[i % decomp.period],
                  ],
                  color: _seasonalColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text('Remainder',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            SizedBox(
              height: 70,
              child: CustomPaint(
                painter: _MiniSeriesPainter(
                  values: decomp.remainder,
                  color: _remColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  value: _useSeasonallyAdjusted,
                  activeColor: AppColors.maroon,
                  onChanged: (v) =>
                      setState(() => _useSeasonallyAdjusted = v ?? false),
                ),
                const Flexible(
                  child: Text(
                    'Fit ARIMA on seasonally adjusted series',
                    style: TextStyle(fontSize: 12, color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildForecastTableCard(St8ArimaFit arima) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Forecast Table',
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
              headingRowHeight: 34,
              dataRowMinHeight: 30,
              dataRowMaxHeight: 36,
              horizontalMargin: 10,
              columnSpacing: 16,
              columns: [
                const DataColumn(label: Text('Step', style: TextStyle(fontWeight: FontWeight.w700))),
                const DataColumn(label: Text('Forecast', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Lower $_interval%', style: const TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Upper $_interval%', style: const TextStyle(fontWeight: FontWeight.w700))),
              ],
              rows: [
                for (final f in arima.forecasts)
                  DataRow(
                    cells: [
                      DataCell(Text('h+${f.step}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                      DataCell(Text(st8Fmt(f.value, 2), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(st8Fmt(f.lower, 2), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(st8Fmt(f.upper, 2), style: const TextStyle(fontSize: 12))),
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

class _OrderRow extends StatelessWidget {
  final String label;
  final List<int> values;
  final int selected;
  final ValueChanged<int> onSelect;

  const _OrderRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        for (final v in values)
          _PillBtn(
            label: '$v',
            selected: selected == v,
            onTap: () => onSelect(v),
          ),
      ],
    );
  }
}

class _PillBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PillBtn({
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
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniKpi extends StatelessWidget {
  final String label;
  final String value;
  const _MiniKpi({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 84, maxWidth: 160),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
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

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 3, color: color),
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

class _ForecastChartPainter extends CustomPainter {
  final List<double> values;
  final List<St8ForecastPoint> forecasts;

  _ForecastChartPainter({required this.values, required this.forecasts});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const padL = 40.0;
    const padR = 10.0;
    const padT = 12.0;
    const padB = 22.0;
    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);
    final total = values.length + forecasts.length;

    var minY = values.reduce(math.min);
    var maxY = values.reduce(math.max);
    for (final f in forecasts) {
      if (f.lower.isFinite && f.lower < minY) minY = f.lower;
      if (f.upper.isFinite && f.upper > maxY) maxY = f.upper;
    }
    final span = math.max(maxY - minY, 1e-6);
    minY -= span * 0.08;
    maxY += span * 0.08;

    double sx(int i) => padL + (i / math.max(1, total - 1)) * w;
    double sy(double y) => padT + (maxY - y) * h / (maxY - minY);

    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final val = minY + (maxY - minY) * i / 3;
      final py = sy(val);
      canvas.drawLine(Offset(padL, py), Offset(padL + w, py), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: st8Fmt(val, 0),
          style: const TextStyle(fontSize: 9, color: AppColors.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padL - tp.width - 4, py - tp.height / 2));
    }

    // Forecast interval ribbon
    if (forecasts.isNotEmpty) {
      final band = Path();
      final lastIdx = values.length - 1;
      band.moveTo(sx(lastIdx), sy(values.last));
      for (var i = 0; i < forecasts.length; i++) {
        band.lineTo(sx(values.length + i), sy(forecasts[i].upper));
      }
      for (var i = forecasts.length - 1; i >= 0; i--) {
        band.lineTo(sx(values.length + i), sy(forecasts[i].lower));
      }
      band.close();
      canvas.drawPath(
        band,
        Paint()..color = _forecastColor.withValues(alpha: 0.14),
      );
    }

    // Historical series
    final obsPath = Path();
    for (var i = 0; i < values.length; i++) {
      final pt = Offset(sx(i), sy(values[i]));
      if (i == 0) {
        obsPath.moveTo(pt.dx, pt.dy);
      } else {
        obsPath.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      obsPath,
      Paint()
        ..color = _seriesColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Forecast line
    if (forecasts.isNotEmpty) {
      final fcPath = Path()..moveTo(sx(values.length - 1), sy(values.last));
      for (var i = 0; i < forecasts.length; i++) {
        fcPath.lineTo(sx(values.length + i), sy(forecasts[i].value));
      }
      canvas.drawPath(
        fcPath,
        Paint()
          ..color = _forecastColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ForecastChartPainter old) =>
      old.values != values || old.forecasts != forecasts;
}

class _CorrelogramPainter extends CustomPainter {
  final List<St8CorrelogramPoint> points;
  final double confidence;
  final Color color;

  _CorrelogramPainter({
    required this.points,
    required this.confidence,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padL = 28.0;
    const padR = 8.0;
    const padT = 8.0;
    const padB = 14.0;
    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);
    double sy(double v) => padT + (1 - v) * h / 2.0;

    final zeroY = sy(0);
    canvas.drawLine(
      Offset(padL, zeroY),
      Offset(padL + w, zeroY),
      Paint()
        ..color = AppColors.muted
        ..strokeWidth = 1,
    );

    // Confidence bounds
    final confPaint = Paint()
      ..color = AppColors.wrong.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (final c in [confidence, -confidence]) {
      final cy = sy(c.clamp(-1.0, 1.0));
      canvas.drawLine(Offset(padL, cy), Offset(padL + w, cy), confPaint);
    }

    final slot = w / points.length;
    final barW = math.max(2.0, slot * 0.55);
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = padL + (i + 0.5) * slot;
      final py = sy(p.value.clamp(-1.0, 1.0));
      canvas.drawLine(
        Offset(cx, zeroY),
        Offset(cx, py),
        Paint()
          ..color = p.significant ? AppColors.maroon : color
          ..strokeWidth = barW,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CorrelogramPainter old) =>
      old.points != points || old.confidence != confidence;
}

class _MiniSeriesPainter extends CustomPainter {
  final List<double?> values;
  final Color color;

  _MiniSeriesPainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final finite = values.whereType<double>().toList();
    if (finite.isEmpty) return;
    final minY = finite.reduce(math.min);
    final maxY = finite.reduce(math.max);
    final span = math.max(maxY - minY, 1e-6);

    double sx(int i) => (i / math.max(1, values.length - 1)) * size.width;
    double sy(double y) =>
        4 + (maxY - y) * math.max(1, size.height - 8) / span;

    final path = Path();
    var started = false;
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) {
        started = false;
        continue;
      }
      if (!started) {
        path.moveTo(sx(i), sy(v));
        started = true;
      } else {
        path.lineTo(sx(i), sy(v));
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniSeriesPainter old) =>
      old.values != values || old.color != color;
}
