import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ai_4_math.dart';

class _CitySet {
  final List<City> cities;
  final int seed;

  const _CitySet({required this.cities, required this.seed});
}

class _ObservationRow {
  final _CitySet citySet;
  final GaConfig config;
  final GaGeneration first;
  final GaGeneration last;

  const _ObservationRow({
    required this.citySet,
    required this.config,
    required this.first,
    required this.last,
  });
}

class _ComparisonPair {
  final int seed;
  final double baseline;
  final double contender;

  const _ComparisonPair({
    required this.seed,
    required this.baseline,
    required this.contender,
  });
}

class _ComparisonResult {
  final List<_ComparisonPair> pairs;
  final GaConfig contender;
  final _CitySet citySet;

  const _ComparisonResult({
    required this.pairs,
    required this.contender,
    required this.citySet,
  });
}

class _CompareJob {
  final GaConfig baseline;
  final GaConfig contender;
  final _CitySet citySet;
  final List<int> seeds;
  final List<_ComparisonPair> rows = [];
  bool onContender = false;
  GaEvolution? engine;
  double? baselineLength;

  _CompareJob({
    required this.baseline,
    required this.contender,
    required this.citySet,
    required this.seeds,
  });
}

String _describeConfig(GaConfig config) {
  final sel = config.selection == GaSelection.roulette
      ? 'Roulette'
      : 'Tournament (${config.tournament})';
  return '$sel · Pop. ${config.population} · ${config.generations} gen. · '
      'pC ${config.crossover} · pM ${config.mutation} · ${config.elites} elites';
}

/// Interactive Genetic Algorithm and Traveling Salesperson Problem simulation for AI-4.
class Ai4Simulation extends StatefulWidget {
  const Ai4Simulation({super.key});

  @override
  State<Ai4Simulation> createState() => _Ai4SimulationState();
}

class _Ai4SimulationState extends State<Ai4Simulation> {
  late _CitySet _citySet;
  int _cityCount = 20;
  int _citySeed = 42;
  GaConfig _config = const GaConfig();

  GaEvolution? _engine;
  List<GaGeneration> _history = [];
  bool _playing = false;
  String _error = '';
  String _cityError = '';

  final List<_ObservationRow> _rows = [];
  GaConfig? _baseline;
  String _comparisonError = '';
  String _comparisonProgress = '';
  _ComparisonResult? _comparison;
  _CompareJob? _job;

  Timer? _playTimer;
  Timer? _compareTimer;

  late final TextEditingController _cityCountCtrl;
  late final TextEditingController _citySeedCtrl;
  late final TextEditingController _popCtrl;
  late final TextEditingController _genCtrl;
  late final TextEditingController _crossCtrl;
  late final TextEditingController _mutCtrl;
  late final TextEditingController _tourCtrl;
  late final TextEditingController _eliteCtrl;
  late final TextEditingController _evoSeedCtrl;
  late final TextEditingController _seedListCtrl;

  @override
  void initState() {
    super.initState();
    _citySet = _CitySet(cities: generateCities(20, 42), seed: 42);
    final engine = GaEvolution(_citySet.cities, _config);
    _engine = engine;
    _history = [engine.initial];

    _cityCountCtrl = TextEditingController(text: '20');
    _citySeedCtrl = TextEditingController(text: '42');
    _popCtrl = TextEditingController(text: '${_config.population}');
    _genCtrl = TextEditingController(text: '${_config.generations}');
    _crossCtrl = TextEditingController(text: '${_config.crossover}');
    _mutCtrl = TextEditingController(text: '${_config.mutation}');
    _tourCtrl = TextEditingController(text: '${_config.tournament}');
    _eliteCtrl = TextEditingController(text: '${_config.elites}');
    _evoSeedCtrl = TextEditingController(text: '${_config.evolutionSeed}');
    _seedListCtrl = TextEditingController(text: '42, 43, 44');
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    _compareTimer?.cancel();
    _cityCountCtrl.dispose();
    _citySeedCtrl.dispose();
    _popCtrl.dispose();
    _genCtrl.dispose();
    _crossCtrl.dispose();
    _mutCtrl.dispose();
    _tourCtrl.dispose();
    _eliteCtrl.dispose();
    _evoSeedCtrl.dispose();
    _seedListCtrl.dispose();
    super.dispose();
  }

  void _stopPlay() {
    _playTimer?.cancel();
    _playTimer = null;
    _playing = false;
  }

  void _cancelComparison() {
    _compareTimer?.cancel();
    _compareTimer = null;
    _job = null;
    _comparisonProgress = '';
  }

  void _reset([_CitySet? nextSet, GaConfig? nextConfig]) {
    final targetSet = nextSet ?? _citySet;
    final targetConfig = nextConfig ?? _config;
    _stopPlay();
    _cancelComparison();
    try {
      final engine = GaEvolution(targetSet.cities, targetConfig);
      _engine = engine;
      _history = [engine.initial];
      _error = '';
    } on GaValidationException catch (e) {
      _engine = null;
      _history = [];
      _error = e.message;
    }
  }

  void _editConfig(GaConfig next) {
    setState(() {
      _config = next;
      _comparison = null;
      _comparisonError = '';
      _reset(_citySet, next);
    });
  }

  void _generateCities() {
    setState(() {
      try {
        final next = _CitySet(
          cities: generateCities(_cityCount, _citySeed),
          seed: _citySeed,
        );
        _citySet = next;
        _cityError = '';
        _baseline = null;
        _comparison = null;
        _comparisonError = '';
        _reset(next, _config);
      } on GaValidationException catch (e) {
        _cityError = e.message;
      }
    });
  }

  void _advance(int batch) {
    final engine = _engine;
    if (engine == null || engine.done) return;
    final sw = Stopwatch()..start();
    final nextHistory = List<GaGeneration>.of(_history);
    try {
      for (var i = 0; i < batch && !engine.done; i++) {
        nextHistory.add(engine.advance());
        if (sw.elapsedMilliseconds >= 8) break;
      }
      setState(() {
        _history = nextHistory;
        if (engine.done) _stopPlay();
      });
    } on GaValidationException catch (e) {
      setState(() {
        _stopPlay();
        _engine = null;
        _history = nextHistory;
        _error = e.message;
      });
    }
  }

  void _togglePlay() {
    if (_playing) {
      setState(_stopPlay);
      return;
    }
    if (_engine == null || _engine!.done || _job != null) return;
    setState(() => _playing = true);
    _playTimer?.cancel();
    _playTimer = Timer.periodic(const Duration(milliseconds: 38), (_) {
      if (!mounted) {
        _stopPlay();
        return;
      }
      _advance(5);
    });
  }

  void _startComparison() {
    final baseline = _baseline;
    if (baseline == null) return;
    try {
      validateGaConfig(_config);
      final parts = _seedListCtrl.text.split(',');
      final seeds = <int>[];
      for (final raw in parts) {
        final trimmed = raw.trim();
        if (!RegExp(r'^\d+$').hasMatch(trimmed)) {
          throw const GaValidationException(
            'Enter 1–12 distinct comma-separated seeds from 0 to 4294967295.',
          );
        }
        final val = int.tryParse(trimmed);
        if (val == null ||
            val < GaLimits.minSeed ||
            val > GaLimits.maxSeed) {
          throw const GaValidationException(
            'Enter 1–12 distinct comma-separated seeds from 0 to 4294967295.',
          );
        }
        seeds.add(val);
      }
      if (seeds.isEmpty ||
          seeds.length > 12 ||
          seeds.toSet().length != seeds.length) {
        throw const GaValidationException(
          'Enter 1–12 distinct comma-separated seeds from 0 to 4294967295.',
        );
      }
      setState(() {
        _stopPlay();
        _cancelComparison();
        _comparison = null;
        _comparisonError = '';
        _job = _CompareJob(
          baseline: baseline,
          contender: _config,
          citySet: _citySet,
          seeds: seeds,
        );
        _comparisonProgress = 'Seed ${seeds[0]} · baseline';
        _compareTimer = Timer.periodic(
          const Duration(milliseconds: 16),
          (_) => _stepComparison(),
        );
      });
    } on GaValidationException catch (e) {
      setState(() => _comparisonError = e.message);
    }
  }

  void _stepComparison() {
    final work = _job;
    if (!mounted || work == null) {
      setState(_cancelComparison);
      return;
    }
    final seed = work.seeds[work.rows.length];
    try {
      final cfg = (work.onContender ? work.contender : work.baseline).copyWith(
        evolutionSeed: seed,
      );
      work.engine ??= GaEvolution(work.citySet.cities, cfg);
      final sw = Stopwatch()..start();
      while (!work.engine!.done && sw.elapsedMilliseconds < 8) {
        work.engine!.advance();
      }
      if (!work.engine!.done) return;

      final length = work.engine!.current.bestSoFar.length;
      work.engine = null;
      if (!work.onContender) {
        work.baselineLength = length;
        work.onContender = true;
      } else {
        work.rows.add(
          _ComparisonPair(
            seed: seed,
            baseline: work.baselineLength!,
            contender: length,
          ),
        );
        work.onContender = false;
      }
      setState(() {
        if (work.rows.length == work.seeds.length) {
          _comparison = _ComparisonResult(
            pairs: List.of(work.rows),
            contender: work.contender,
            citySet: work.citySet,
          );
          _cancelComparison();
        } else {
          _comparisonProgress =
              'Seed ${work.seeds[work.rows.length]} · '
              '${work.onContender ? 'contender' : 'baseline'}';
        }
      });
    } on GaValidationException catch (e) {
      setState(() {
        _cancelComparison();
        _comparisonError = e.message;
      });
    }
  }

  int _parseIntOrInvalid(String raw) {
    final trimmed = raw.trim();
    if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) return -1;
    return int.tryParse(trimmed) ?? -1;
  }

  double _parseDoubleOrInvalid(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return double.nan;
    return double.tryParse(trimmed) ?? double.nan;
  }

  String get _statusText {
    if (_error.isNotEmpty) return 'Invalid';
    if (_engine == null) return 'Cancelled';
    if (_engine!.done) return 'Complete';
    if (_playing) return 'Running';
    final current = _history.isEmpty ? null : _history.last;
    if (current != null && current.index > 0) return 'Paused';
    return 'Ready';
  }

  @override
  Widget build(BuildContext context) {
    final current = _history.isEmpty ? null : _history.last;
    final first = _history.isEmpty ? null : _history.first;
    final busy = _comparisonProgress.isNotEmpty;
    final canAdvance = _engine != null && !_engine!.done && !busy;
    final improvement = (current != null && first != null)
        ? 100.0 * (1.0 - current.bestSoFar.length / first.bestSoFar.length)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCityGenerationCard(busy),
        const SizedBox(height: 12),
        _buildEvolutionSettingsCard(busy, canAdvance),
        const SizedBox(height: 12),
        _buildBestTourCard(current, first, improvement),
        const SizedBox(height: 12),
        _buildFitnessHistoryCard(),
        const SizedBox(height: 12),
        _buildCompareSettingsCard(busy),
        const SizedBox(height: 12),
        _buildObservationsCard(),
      ],
    );
  }

  Widget _buildCityGenerationCard(bool busy) {
    return _SectionCard(
      title: 'City generation',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TwoColumnFields(
            children: [
              _LabeledField(
                label: 'City count',
                controller: _cityCountCtrl,
                integerOnly: true,
                onChanged: (raw) {
                  setState(() {
                    _cityCount = _parseIntOrInvalid(raw);
                    _cityError = '';
                  });
                },
              ),
              _LabeledField(
                label: 'City seed',
                controller: _citySeedCtrl,
                integerOnly: true,
                onChanged: (raw) {
                  setState(() {
                    _citySeed = _parseIntOrInvalid(raw);
                    _cityError = '';
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: busy ? null : _generateCities,
            style: _compactOutlineStyle(),
            icon: const Icon(Icons.scatter_plot_rounded, size: 18),
            label: const Text(
              'Generate cities',
              style: TextStyle(fontSize: 13.5),
            ),
          ),
          if (_cityError.isNotEmpty) ...[
            const SizedBox(height: 8),
            _NoticeBanner(text: _cityError, isError: true),
          ],
          const SizedBox(height: 6),
          Text(
            '${_citySet.cities.length} active cities · seed ${_citySet.seed}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildEvolutionSettingsCard(bool busy, bool canAdvance) {
    return _SectionCard(
      title: 'Evolution settings',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selection',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          SegmentPicker<GaSelection>(
            value: _config.selection,
            items: [
              for (final s in GaSelection.values) (s, s.label, null),
            ],
            onChanged: (sel) => _editConfig(_config.copyWith(selection: sel)),
          ),
          const SizedBox(height: 10),
          _TwoColumnFields(
            children: [
              _LabeledField(
                label: 'Population size',
                controller: _popCtrl,
                integerOnly: true,
                onChanged: (raw) => _editConfig(
                  _config.copyWith(population: _parseIntOrInvalid(raw)),
                ),
              ),
              _LabeledField(
                label: 'Generations',
                controller: _genCtrl,
                integerOnly: true,
                onChanged: (raw) => _editConfig(
                  _config.copyWith(generations: _parseIntOrInvalid(raw)),
                ),
              ),
              _LabeledField(
                label: 'Crossover prob.',
                controller: _crossCtrl,
                onChanged: (raw) => _editConfig(
                  _config.copyWith(crossover: _parseDoubleOrInvalid(raw)),
                ),
              ),
              _LabeledField(
                label: 'Mutation prob.',
                controller: _mutCtrl,
                onChanged: (raw) => _editConfig(
                  _config.copyWith(mutation: _parseDoubleOrInvalid(raw)),
                ),
              ),
              if (_config.selection == GaSelection.tournament)
                _LabeledField(
                  label: 'Tournament size',
                  controller: _tourCtrl,
                  integerOnly: true,
                  onChanged: (raw) => _editConfig(
                    _config.copyWith(tournament: _parseIntOrInvalid(raw)),
                  ),
                ),
              _LabeledField(
                label: 'Elite count',
                controller: _eliteCtrl,
                integerOnly: true,
                onChanged: (raw) => _editConfig(
                  _config.copyWith(elites: _parseIntOrInvalid(raw)),
                ),
              ),
              _LabeledField(
                label: 'Evolution seed',
                controller: _evoSeedCtrl,
                integerOnly: true,
                onChanged: (raw) => _editConfig(
                  _config.copyWith(evolutionSeed: _parseIntOrInvalid(raw)),
                ),
              ),
            ],
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 8),
            _NoticeBanner(text: _error, isError: true),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: canAdvance ? _togglePlay : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 20,
                ),
                label: Text(
                  _playing ? 'Pause' : 'Run',
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!canAdvance || _playing)
                    ? null
                    : () => _advance(1),
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text(
                  'Next generation',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _reset()),
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset', style: TextStyle(fontSize: 13.5)),
              ),
              OutlinedButton.icon(
                onPressed: (!(_playing || canAdvance) || busy)
                    ? null
                    : () {
                        setState(() {
                          _stopPlay();
                          _engine = null;
                        });
                      },
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.stop_rounded, size: 18),
                label: const Text('Cancel', style: TextStyle(fontSize: 13.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Crossover is sampled per parent pair. Swap mutation is sampled per offspring. Reset replays generation zero.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBestTourCard(
    GaGeneration? current,
    GaGeneration? first,
    double? improvement,
  ) {
    return _SectionCard(
      title: 'Best tour',
      headerTrailing: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _StatusPill(
            text: _statusText,
            playing: _playing,
            isError: _error.isNotEmpty,
            done: _engine?.done ?? false,
          ),
          const Text(
            'Euclidean distance · closed route',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _CompactMetric(
                label: 'Generation',
                value: current == null ? '—' : '${current.index}',
              ),
              const SizedBox(width: 8),
              _CompactMetric(
                label: 'Best length',
                value: current == null
                    ? '—'
                    : current.bestSoFar.length.toStringAsFixed(3),
              ),
              const SizedBox(width: 8),
              _CompactMetric(
                label: 'Improvement',
                value: improvement == null
                    ? '—'
                    : '${improvement.toStringAsFixed(2)}%',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AspectRatio(
                aspectRatio: 1.08,
                child: CustomPaint(
                  painter: _TourPainter(
                    cities: _citySet.cities,
                    tour: current?.bestSoFar.tour,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: (current == null || first == null || _playing)
                  ? null
                  : () {
                      setState(() {
                        _rows.add(
                          _ObservationRow(
                            citySet: _citySet,
                            config: _config,
                            first: first,
                            last: current,
                          ),
                        );
                      });
                    },
              style: _compactOutlineStyle(),
              icon: const Icon(Icons.bookmark_add_outlined, size: 18),
              label: const Text(
                'Record observation',
                style: TextStyle(fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFitnessHistoryCard() {
    return _SectionCard(
      title: 'Fitness history',
      child: _history.isEmpty
          ? const Text(
              'Enter valid settings to see generation-zero fitness.',
              style: TextStyle(fontSize: 13.5, color: AppColors.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 195,
                  child: CustomPaint(
                    painter: _FitnessPainter(
                      history: _history,
                      totalGenerations: _config.generations,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _LegendLine(color: Color(0xFF800000), label: 'Best'),
                    _LegendLine(
                      color: Color(0xFFD97706),
                      label: 'Population average',
                      dashed: true,
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildCompareSettingsCard(bool busy) {
    return _SectionCard(
      title: 'Compare settings',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Save the current settings as a baseline, then change the controls above. Each setting runs on the active cities with the same listed evolution seeds.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          _LabeledField(
            label: 'Comparison seeds',
            controller: _seedListCtrl,
            onChanged: (_) {
              setState(() {
                _cancelComparison();
                _comparisonError = '';
              });
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: (_error.isNotEmpty || busy)
                    ? null
                    : () {
                        setState(() {
                          _baseline = _config;
                          _comparison = null;
                          _comparisonError = '';
                        });
                      },
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text(
                  'Save baseline',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
              FilledButton.icon(
                onPressed: (_baseline == null || busy || _error.isNotEmpty)
                    ? null
                    : _startComparison,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                label: const Text(
                  'Compare settings',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
              if (busy)
                OutlinedButton.icon(
                  onPressed: () => setState(_cancelComparison),
                  style: _compactOutlineStyle(),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text(
                    'Cancel comparison',
                    style: TextStyle(fontSize: 13.5),
                  ),
                ),
            ],
          ),
          if (_baseline != null) ...[
            const SizedBox(height: 8),
            Text(
              'Baseline · ${_describeConfig(_baseline!)}',
              style: const TextStyle(fontSize: 12, color: AppColors.ink),
            ),
          ],
          if (_comparisonProgress.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _comparisonProgress,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.tip,
              ),
            ),
          ],
          if (_comparisonError.isNotEmpty) ...[
            const SizedBox(height: 8),
            _NoticeBanner(text: _comparisonError, isError: true),
          ],
          if (_comparison != null) ...[
            const SizedBox(height: 10),
            Text(
              '${_comparison!.citySet.cities.length} cities · city seed ${_comparison!.citySet.seed}\n'
              'Contender · ${_describeConfig(_comparison!.contender)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            _buildComparisonTable(_comparison!),
          ],
        ],
      ),
    );
  }

  Widget _buildComparisonTable(_ComparisonResult cmp) {
    final meanBase =
        cmp.pairs.fold(0.0, (sum, p) => sum + p.baseline) / cmp.pairs.length;
    final meanCont =
        cmp.pairs.fold(0.0, (sum, p) => sum + p.contender) / cmp.pairs.length;

    return Container(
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
            const TableRow(
              decoration: BoxDecoration(color: AppColors.cream),
              children: [
                _TableCell(text: 'Evolution seed', header: true),
                _TableCell(text: 'Baseline best length', header: true),
                _TableCell(text: 'Contender best length', header: true),
              ],
            ),
            for (final pair in cmp.pairs)
              TableRow(
                children: [
                  _TableCell(text: '${pair.seed}'),
                  _TableCell(text: pair.baseline.toStringAsFixed(3)),
                  _TableCell(text: pair.contender.toStringAsFixed(3)),
                ],
              ),
            TableRow(
              decoration: const BoxDecoration(color: AppColors.cream),
              children: [
                const _TableCell(text: 'Mean', header: true),
                _TableCell(text: meanBase.toStringAsFixed(3), header: true),
                _TableCell(text: meanCont.toStringAsFixed(3), header: true),
              ],
            ),
          ],
        ),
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
                        const TableRow(
                          decoration: BoxDecoration(color: AppColors.cream),
                          children: [
                            _TableCell(text: 'Cities / seed', header: true),
                            _TableCell(text: 'Evolution seed', header: true),
                            _TableCell(text: 'Generation', header: true),
                            _TableCell(text: 'Best length', header: true),
                            _TableCell(text: 'Improvement', header: true),
                            _TableCell(text: 'Settings', header: true),
                          ],
                        ),
                        for (final row in _rows)
                          TableRow(
                            children: [
                              _TableCell(
                                text:
                                    '${row.citySet.cities.length} / ${row.citySet.seed}',
                              ),
                              _TableCell(text: '${row.config.evolutionSeed}'),
                              _TableCell(text: '${row.last.index}'),
                              _TableCell(
                                text: row.last.bestSoFar.length.toStringAsFixed(
                                  3,
                                ),
                              ),
                              _TableCell(
                                text:
                                    '${(100 * (1 - row.last.bestSoFar.length / row.first.bestSoFar.length)).toStringAsFixed(2)}%',
                              ),
                              _TableCell(text: _describeConfig(row.config)),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => setState(_rows.clear),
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

class _TourPainter extends CustomPainter {
  final List<City> cities;
  final List<int>? tour;

  const _TourPainter({required this.cities, required this.tour});

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 30.0;
    const padRight = 14.0;
    const padTop = 12.0;
    const padBottom = 22.0;
    final plotW = size.width - padLeft - padRight;
    final plotH = size.height - padTop - padBottom;
    if (plotW <= 0 || plotH <= 0) return;

    double px(double v) => padLeft + (v / 100.0) * plotW;
    double py(double v) => (size.height - padBottom) - (v / 100.0) * plotH;

    final grid = Paint()
      ..color = const Color(0xFFE7E5E4)
      ..strokeWidth = 1;

    for (final tick in const [0, 25, 50, 75, 100]) {
      final gx = px(tick.toDouble());
      final gy = py(tick.toDouble());
      canvas.drawLine(Offset(gx, py(100)), Offset(gx, py(0)), grid);
      canvas.drawLine(Offset(px(0), gy), Offset(px(100), gy), grid);
      _drawText(
        canvas,
        '$tick',
        Offset(gx, py(0) + 12),
        center: true,
        color: const Color(0xFF64748B),
        fontSize: 9.5,
      );
      _drawText(
        canvas,
        '$tick',
        Offset(px(0) - 6, gy),
        alignRight: true,
        color: const Color(0xFF64748B),
        fontSize: 9.5,
      );
    }

    if (tour != null && tour!.isNotEmpty) {
      final path = Path();
      for (var i = 0; i < tour!.length; i++) {
        final city = cities[tour![i]];
        final pt = Offset(px(city.x), py(city.y));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF800000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final startIdx = (tour != null && tour!.isNotEmpty) ? tour!.first : null;
    for (var i = 0; i < cities.length; i++) {
      final city = cities[i];
      final center = Offset(px(city.x), py(city.y));
      final isStart = i == startIdx;
      final r = isStart ? 6.0 : 4.4;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = isStart
              ? const Color(0xFF800000)
              : const Color(0xFF64748B),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = isStart ? 1.5 : 1.2,
      );
      if (cities.length <= 30) {
        _drawText(
          canvas,
          '${city.id}',
          center + const Offset(6, -6),
          color: const Color(0xFF334155),
          fontSize: 9,
          weight: FontWeight.w600,
        );
      }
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
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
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
  bool shouldRepaint(_TourPainter old) => old.cities != cities || old.tour != tour;
}

class _FitnessPainter extends CustomPainter {
  final List<GaGeneration> history;
  final int totalGenerations;

  const _FitnessPainter({
    required this.history,
    required this.totalGenerations,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (history.isEmpty) return;
    const padLeft = 52.0;
    const padRight = 14.0;
    const padTop = 14.0;
    const padBottom = 32.0;
    final plotW = size.width - padLeft - padRight;
    final plotH = size.height - padTop - padBottom;
    if (plotW <= 0 || plotH <= 0) return;

    final low =
        history.map((r) => r.averageFitness).reduce(math.min) * 0.9;
    final rawHigh =
        history.map((r) => r.best.fitness).reduce(math.max) * 1.05;
    final high = (rawHigh - low).abs() < 1e-12 ? low + 1e-6 : rawHigh;

    double px(int index) =>
        padLeft + index * plotW / math.max(1, totalGenerations);
    double py(double val) =>
        (size.height - padBottom) - ((val - low) / (high - low)) * plotH;

    final grid = Paint()
      ..color = const Color(0xFFE7E5E4)
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final tick = low + i * (high - low) / 3;
      final y = py(tick);
      canvas.drawLine(Offset(padLeft, y), Offset(size.width - padRight, y), grid);
      _drawText(
        canvas,
        tick.toStringAsPrecision(3),
        Offset(padLeft - 6, y),
        alignRight: true,
        color: const Color(0xFF64748B),
        fontSize: 9.5,
      );
    }

    final xTicks = {0, (totalGenerations / 2).round(), totalGenerations};
    for (final tick in xTicks) {
      final x = px(tick);
      canvas.drawLine(
        Offset(x, padTop),
        Offset(x, size.height - padBottom),
        grid,
      );
      _drawText(
        canvas,
        '$tick',
        Offset(x, size.height - padBottom + 11),
        center: true,
        color: const Color(0xFF64748B),
        fontSize: 9.5,
      );
    }

    _drawText(
      canvas,
      'Generation',
      Offset(padLeft + plotW / 2, size.height - 6),
      center: true,
      color: const Color(0xFF64748B),
      fontSize: 10,
      weight: FontWeight.w600,
    );

    final bestPts = [
      for (final g in history) Offset(px(g.index), py(g.best.fitness)),
    ];
    final avgPts = [
      for (final g in history) Offset(px(g.index), py(g.averageFitness)),
    ];

    _drawPolyline(
      canvas,
      bestPts,
      const Color(0xFF800000),
      dashed: false,
    );
    _drawPolyline(
      canvas,
      avgPts,
      const Color(0xFFD97706),
      dashed: true,
    );
  }

  void _drawPolyline(
    Canvas canvas,
    List<Offset> pts,
    Color color, {
    required bool dashed,
  }) {
    if (pts.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (pts.length >= 2) {
      if (!dashed) {
        final path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (final p in pts.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, paint);
      } else {
        for (var i = 1; i < pts.length; i++) {
          _drawDashedSegment(canvas, pts[i - 1], pts[i], paint);
        }
      }
    }
    canvas.drawCircle(pts.last, 3.2, Paint()..color = color);
  }

  void _drawDashedSegment(Canvas canvas, Offset p0, Offset p1, Paint paint) {
    final total = (p1 - p0).distance;
    if (total < 1e-3) return;
    final dir = (p1 - p0) / total;
    var d = 0.0;
    while (d < total) {
      final end = math.min(d + 5.0, total);
      canvas.drawLine(p0 + dir * d, p0 + dir * end, paint);
      d += 9.0;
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
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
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
  bool shouldRepaint(_FitnessPainter old) =>
      old.history != history || old.totalGenerations != totalGenerations;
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

class _TwoColumnFields extends StatelessWidget {
  final List<Widget> children;

  const _TwoColumnFields({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 220 ? 2 : 1;
        final itemW = (constraints.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final child in children) SizedBox(width: itemW, child: child),
          ],
        );
      },
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool integerOnly;
  final ValueChanged<String> onChanged;

  const _LabeledField({
    required this.label,
    required this.controller,
    this.integerOnly = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: integerOnly
          ? TextInputType.number
          : const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(
        fontSize: 13.5,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12.5),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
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
      onChanged: onChanged,
    );
  }
}

class _CompactMetric extends StatelessWidget {
  final String label;
  final String value;

  const _CompactMetric({required this.label, required this.value});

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
                  fontSize: 16.5,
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

class _StatusPill extends StatelessWidget {
  final String text;
  final bool playing;
  final bool isError;
  final bool done;

  const _StatusPill({
    required this.text,
    required this.playing,
    required this.isError,
    required this.done,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = isError
        ? (AppColors.wrongBg, AppColors.wrong)
        : done
        ? (AppColors.rightBg, AppColors.right)
        : playing
        ? (AppColors.tipBg, AppColors.tip)
        : (AppColors.blush, AppColors.maroon);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

class _LegendLine extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;

  const _LegendLine({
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
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final String text;
  final bool isError;

  const _NoticeBanner({required this.text, this.isError = false});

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

class _TableCell extends StatelessWidget {
  final String text;
  final bool header;

  const _TableCell({required this.text, this.header = false});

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
