import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_3_math.dart';

const Color _teaColor = Color(0xFF0F766E);
const Color _coffeeColor = Color(0xFFB45309);
const Color _unknownColor = Color(0xFFCBD5E1);
const Color _ringColor = Color(0xFF800000);

const List<(int, String)> _stepTabs = [
  (1, '1. Claim'),
  (2, '2. Sample'),
  (3, '3. Call'),
  (4, '4. Reveal'),
  (5, '5. Studies'),
];

/// Interactive 5-step Hypothesis Testing & Statistical Power simulation for ST-3.
class St3Simulation extends StatefulWidget {
  const St3Simulation({super.key});

  @override
  State<St3Simulation> createState() => _St3SimulationState();
}

class _St3SimulationState extends State<St3Simulation> {
  final math.Random _random = math.Random();

  int _step = 1;
  St3TownKind _townKind = St3TownKind.wrong;
  late List<St3Preference> _town;
  int _sampleSize = st3DefaultSampleSize;
  St3Strictness _strictness = St3Strictness.normal;

  List<int>? _sample;
  Set<int> _sampleSet = {};
  int _revealed = 0;
  bool _asking = false;

  St3Call? _call;
  bool _checked = false;
  bool _truthShown = false;
  int? _inspectedPerson;
  final List<St3HistoryEntry> _history = [];
  int _historyId = 0;
  String _note = 'Nothing has been asked yet. Every dot is one person in town.';

  // Step 5 independent 100-study settings
  St3TownKind _studyTown = St3TownKind.wrong;
  int _studySize = st3DefaultSampleSize;
  St3Strictness _studyStrictness = St3Strictness.normal;
  List<bool>? _studies;
  int _studiesFilled = 0;
  bool _runningStudies = false;

  Timer? _askTimer;
  Timer? _studyTimer;

  double _rng() => _random.nextDouble();

  @override
  void initState() {
    super.initState();
    _town = st3MakeTown(_townKind, _rng);
  }

  @override
  void dispose() {
    _askTimer?.cancel();
    _studyTimer?.cancel();
    super.dispose();
  }

  void _stopAsk() {
    _askTimer?.cancel();
    _askTimer = null;
    _asking = false;
  }

  void _stopStudies() {
    _studyTimer?.cancel();
    _studyTimer = null;
    _runningStudies = false;
  }

  void _startOver() {
    setState(() {
      _stopAsk();
      _stopStudies();
      _step = 1;
      _town = st3MakeTown(_townKind, _rng);
      _sample = null;
      _sampleSet = {};
      _revealed = 0;
      _call = null;
      _checked = false;
      _truthShown = false;
      _inspectedPerson = null;
      _history.clear();
      _studies = null;
      _studiesFilled = 0;
      _note = 'Fresh start: a new town has been shuffled.';
    });
  }

  void _changeTown(St3TownKind kind) {
    setState(() {
      _stopAsk();
      _townKind = kind;
      _town = st3MakeTown(kind, _rng);
      _sample = null;
      _sampleSet = {};
      _revealed = 0;
      _call = null;
      _checked = false;
      _truthShown = false;
      _inspectedPerson = null;
      _history.clear();
      _note = kind == St3TownKind.wrong
          ? 'This town is set so the café is wrong: 260 of 400 secretly prefer tea.'
          : 'This town is set so the café is right: 200 of 400 secretly prefer tea.';
    });
  }

  void _changeSampleSize(int n) {
    setState(() {
      _stopAsk();
      _sampleSize = n;
      _sample = null;
      _sampleSet = {};
      _revealed = 0;
      _call = null;
      _checked = false;
      _truthShown = false;
      _note = _step >= 2
          ? 'New sample size, so we start fresh. Ask $n people again.'
          : 'We\'ll ask $n random people. Bigger samples give steadier answers.';
    });
  }

  void _changeStrictness(St3Strictness next) {
    setState(() {
      _strictness = next;
      final pct = (next.alpha * 100).round();
      _note =
          '${next.label}: we doubt the claim only if a sample like ours would turn up less than $pct% of the time.';
    });
  }

  void _askSample() {
    _stopAsk();
    final picked = st3SampleIndices(st3PopulationSize, _sampleSize, _rng);
    final batch = math.max(1, (_sampleSize / 12).ceil());
    setState(() {
      _sample = picked;
      _sampleSet = picked.toSet();
      _revealed = 0;
      _asking = true;
      _call = null;
      _checked = false;
      _truthShown = false;
      _note = 'Asking ${picked.length} people picked at random…';
    });
    _askTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted) {
        _stopAsk();
        return;
      }
      setState(() {
        _revealed = math.min(picked.length, _revealed + batch);
        if (_revealed >= picked.length) {
          _stopAsk();
          final tea = st3CountTea(_town, picked);
          _history.insert(
            0,
            St3HistoryEntry(id: ++_historyId, tea: tea, n: picked.length),
          );
          if (_history.length > 6) _history.removeLast();
          _note =
              'We asked ${picked.length} people picked at random. $tea of them said tea.';
        }
      });
    });
  }

  void _run100Studies() {
    _stopStudies();
    final results = st3RunStudies(
      _studyTown,
      _studySize,
      _studyStrictness.alpha,
      _rng,
    );
    setState(() {
      _studies = results;
      _studiesFilled = 0;
      _runningStudies = true;
      final pct = (_studyStrictness.alpha * 100).round();
      _note =
          'Each study is a new random sample of $_studySize people, tested at $pct% strictness.';
    });
    _studyTimer = Timer.periodic(const Duration(milliseconds: 24), (_) {
      if (!mounted) {
        _stopStudies();
        return;
      }
      setState(() {
        _studiesFilled = math.min(results.length, _studiesFilled + 5);
        if (_studiesFilled >= results.length) {
          _stopStudies();
        }
      });
    });
  }

  bool get _sampleDone =>
      _sample != null && !_asking && _revealed >= _sample!.length;

  St3TestResult? get _result {
    if (!_sampleDone || _sample == null) return null;
    final tea = st3CountTea(_town, _sample!);
    return st3ProportionZTest(tea, _sample!.length, _strictness.alpha);
  }

  String _personCaption(int index) {
    final revealed = _truthShown || (_sampleSet.contains(index) && _sampleDone);
    if (!revealed) return 'Person ${index + 1}: We haven\'t asked this person yet.';
    return _town[index] == St3Preference.tea
        ? 'Person ${index + 1}: Prefers tea.'
        : 'Person ${index + 1}: Prefers coffee.';
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final claimTrue = _townKind == St3TownKind.right;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBannerAndSteps(),
        const SizedBox(height: 12),
        _buildStepCard(result, claimTrue),
        const SizedBox(height: 12),
        if (_step < 5) ...[
          _buildTownCard(),
          const SizedBox(height: 12),
          _buildSampleCard(result),
        ] else
          _buildStudiesCard(),
        const SizedBox(height: 10),
        HintBanner(_note, icon: Icons.info_outline_rounded),
      ],
    );
  }

  Widget _buildBannerAndSteps() {
    return _SectionCard(
      title: 'The café claim',
      headerTrailing: TextButton.icon(
        onPressed: _startOver,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: AppColors.maroon,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        icon: const Icon(Icons.restart_alt_rounded, size: 16),
        label: const Text(
          'Start over',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: const Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Claim: half prefer tea',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.maroon,
                  ),
                ),
                Text(
                  '(null hypothesis H0: p0 = 0.50)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (num, label) in _stepTabs)
                ChoiceChip(
                  selected: _step == num,
                  showCheckmark: false,
                  label: Text(label),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _step == num ? AppColors.maroon : AppColors.ink,
                  ),
                  selectedColor: AppColors.blush,
                  backgroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(
                    color: _step == num ? AppColors.maroon : AppColors.line,
                  ),
                  onSelected: (_) {
                    if (num == 3 && !_sampleDone) return;
                    if (num == 4 && !_checked) return;
                    setState(() {
                      _step = num;
                      if (num == 5) {
                        _note = 'Same test, but now we repeat it on 100 fresh samples.';
                      }
                    });
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard(St3TestResult? result, bool claimTrue) {
    switch (_step) {
      case 1:
        return _SectionCard(
          title: 'Step 1: The claim',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'A café owner says half of all people in town prefer tea. Let\'s check that claim without asking everyone.',
                style: TextStyle(fontSize: 13.5, color: AppColors.ink, height: 1.4),
              ),
              const SizedBox(height: 12),
              const _FieldLabel('Which town are we in?'),
              const SizedBox(height: 6),
              SegmentPicker<St3TownKind>(
                value: _townKind,
                items: [
                  for (final k in St3TownKind.values) (k, k.label, null),
                ],
                onChanged: _changeTown,
              ),
              const SizedBox(height: 10),
              const _FieldLabel('How many people to ask? (n)'),
              const SizedBox(height: 6),
              SegmentPicker<int>(
                value: _sampleSize,
                items: [for (final n in st3SampleSizes) (n, '$n', null)],
                onChanged: _changeSampleSize,
              ),
              const SizedBox(height: 10),
              const _FieldLabel('How strict should we be? (α)'),
              const SizedBox(height: 6),
              SegmentPicker<St3Strictness>(
                value: _strictness,
                items: [
                  for (final s in St3Strictness.values) (s, s.shortLabel, null),
                ],
                onChanged: _changeStrictness,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _step = 2;
                    _note =
                        'Good. We\'ll ask a small random group instead of all 400 people.';
                  });
                },
                style: _primaryStyle(),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Let\'s test it', style: TextStyle(fontSize: 14)),
              ),
            ],
          ),
        );
      case 2:
        return _SectionCard(
          title: 'Step 2: Take a sample',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pick how many people to ask, then ask them at random without replacement.',
                style: TextStyle(fontSize: 13.5, color: AppColors.ink, height: 1.4),
              ),
              const SizedBox(height: 10),
              const _FieldLabel('Sample size (n)'),
              const SizedBox(height: 6),
              SegmentPicker<int>(
                value: _sampleSize,
                items: [for (final n in st3SampleSizes) (n, '$n', null)],
                onChanged: _changeSampleSize,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _asking ? null : _askSample,
                    style: _primaryStyle(),
                    icon: const Icon(Icons.group_add_rounded, size: 18),
                    label: Text(
                      _asking
                          ? 'Asking…'
                          : (_sample == null ? 'Ask them' : 'Ask a new group'),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  if (_sampleDone)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _step = 3),
                      style: _outlineStyle(),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text(
                        'Next: make your call',
                        style: TextStyle(fontSize: 13.5),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      case 3:
        return _SectionCard(
          title: 'Step 3: Make your call',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Before we check, what\'s your gut feeling from this sample?',
                style: TextStyle(fontSize: 13.5, color: AppColors.ink, height: 1.4),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    selected: _call == St3Call.doubt,
                    showCheckmark: false,
                    label: const Text('I doubt the claim'),
                    selectedColor: AppColors.blush,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _call == St3Call.doubt
                          ? AppColors.maroon
                          : AppColors.ink,
                    ),
                    side: BorderSide(
                      color: _call == St3Call.doubt
                          ? AppColors.maroon
                          : AppColors.line,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _call = St3Call.doubt;
                        _note =
                            'You doubt the claim. Now let\'s see what the numbers say.';
                      });
                    },
                  ),
                  ChoiceChip(
                    selected: _call == St3Call.keep,
                    showCheckmark: false,
                    label: const Text('I still believe it'),
                    selectedColor: AppColors.blush,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _call == St3Call.keep
                          ? AppColors.maroon
                          : AppColors.ink,
                    ),
                    side: BorderSide(
                      color: _call == St3Call.keep
                          ? AppColors.maroon
                          : AppColors.line,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _call = St3Call.keep;
                        _note =
                            'You still believe the claim. Now let\'s see what the numbers say.';
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const _FieldLabel('Strictness (α)'),
              const SizedBox(height: 6),
              SegmentPicker<St3Strictness>(
                value: _strictness,
                items: [
                  for (final s in St3Strictness.values) (s, s.shortLabel, null),
                ],
                onChanged: _changeStrictness,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!_checked)
                    FilledButton.icon(
                      onPressed: (_call == null || result == null)
                          ? null
                          : () {
                              setState(() {
                                _checked = true;
                                _note =
                                    'We worked out how surprising this sample would be if half really preferred tea.';
                              });
                            },
                      style: _primaryStyle(),
                      icon: const Icon(Icons.fact_check_rounded, size: 18),
                      label: const Text(
                        'Check my call',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  if (_checked)
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _step = 4;
                          _truthShown = true;
                          _note =
                              'Here is everyone\'s real answer. Ringed dots are the people we asked.';
                        });
                      },
                      style: _outlineStyle(),
                      icon: const Icon(Icons.visibility_rounded, size: 18),
                      label: const Text(
                        'Show the real town',
                        style: TextStyle(fontSize: 13.5),
                      ),
                    ),
                ],
              ),
              if (_checked && result != null) ...[
                const SizedBox(height: 14),
                _buildVerdictBox(result),
              ],
            ],
          ),
        );
      case 4:
        final outcome = result == null
            ? null
            : st3OutcomeOf(claimTrue: claimTrue, doubt: result.doubt);
        return _SectionCard(
          title: 'Step 4: Reveal the truth',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Actual town: ${_townKind.teaCount} of $st3PopulationSize prefer tea (${((_townKind.teaCount / st3PopulationSize) * 100).round()}%).',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (!_truthShown)
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _truthShown = true;
                      _note =
                          'Here is everyone\'s real answer. Ringed dots are the people we asked.';
                    });
                  },
                  style: _primaryStyle(),
                  icon: const Icon(Icons.visibility_rounded, size: 18),
                  label: const Text(
                    'Show the real town',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
              if (outcome != null && _truthShown) ...[
                const SizedBox(height: 8),
                _buildOutcomeStamp(outcome, _strictness.alpha),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _step = 5;
                    _note =
                        'Same test, but now we repeat it on 100 fresh samples.';
                  });
                },
                style: _outlineStyle(),
                icon: const Icon(Icons.grid_view_rounded, size: 18),
                label: const Text(
                  'Next: repeat it 100 times',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
            ],
          ),
        );
      default:
        return _SectionCard(
          title: 'Step 5: Repeat it 100 times',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'One sample can be lucky or unlucky. Run 100 separate studies to measure false alarms (Type I) or catch rate (power).',
                style: TextStyle(fontSize: 13.5, color: AppColors.ink, height: 1.4),
              ),
              const SizedBox(height: 10),
              const _FieldLabel('Which town?'),
              const SizedBox(height: 6),
              SegmentPicker<St3TownKind>(
                value: _studyTown,
                items: [
                  for (final k in St3TownKind.values) (k, k.label, null),
                ],
                onChanged: (k) {
                  setState(() {
                    _stopStudies();
                    _studyTown = k;
                    _studies = null;
                    _studiesFilled = 0;
                    _note = 'Settings changed, so the old studies were cleared.';
                  });
                },
              ),
              const SizedBox(height: 10),
              const _FieldLabel('Sample size (n)'),
              const SizedBox(height: 6),
              SegmentPicker<int>(
                value: _studySize,
                items: [for (final n in st3SampleSizes) (n, '$n', null)],
                onChanged: (n) {
                  setState(() {
                    _stopStudies();
                    _studySize = n;
                    _studies = null;
                    _studiesFilled = 0;
                    _note = 'Settings changed, so the old studies were cleared.';
                  });
                },
              ),
              const SizedBox(height: 10),
              const _FieldLabel('Strictness (α)'),
              const SizedBox(height: 6),
              SegmentPicker<St3Strictness>(
                value: _studyStrictness,
                items: [
                  for (final s in St3Strictness.values) (s, s.shortLabel, null),
                ],
                onChanged: (s) {
                  setState(() {
                    _stopStudies();
                    _studyStrictness = s;
                    _studies = null;
                    _studiesFilled = 0;
                    _note = 'Settings changed, so the old studies were cleared.';
                  });
                },
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _runningStudies ? null : _run100Studies,
                style: _primaryStyle(),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(
                  _runningStudies
                      ? 'Running…'
                      : (_studies == null ? 'Run 100 studies' : 'Run again'),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildVerdictBox(St3TestResult result) {
    final pct = st3FormatPercent(result.pValue);
    final alphaPct = (result.alpha * 100).round();
    final fill = st3SurpriseFill(result.pValue);
    final mark = st3StrictnessMark(result.alpha);
    final word = st3SurpriseWord(fill);
    final callComp = _call == null
        ? null
        : (_call == St3Call.doubt
              ? (result.doubt
                    ? 'You said you doubt it, and the test agrees.'
                    : 'You said you doubt it, but the test says there isn\'t enough evidence yet.')
              : (result.doubt
                    ? 'You said you\'d still believe it, but the test says the sample is unusual.'
                    : 'You said you\'d still believe it, and the test agrees.'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Surprise meter
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Surprise level (p-value)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$word · p = ${st3FormatFixed(result.pValue, 4)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.maroon,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 22,
                child: CustomPaint(
                  size: const Size(double.infinity, 22),
                  painter: _SurpriseMeterPainter(
                    fill: fill,
                    strictnessMark: mark,
                    doubt: result.doubt,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Not surprising',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Very surprising',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: result.doubt ? AppColors.blush : AppColors.tipBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: (result.doubt ? AppColors.maroon : AppColors.tip)
                  .withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result.doubt
                    ? 'Evidence is strong enough to doubt the claim (reject H0).'
                    : 'Not enough evidence to doubt the claim (fail to reject H0).',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: result.doubt
                      ? AppColors.maroon
                      : const Color(0xFF174EA6),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                result.doubt
                    ? 'A sample this far from half would show up in only about $pct% of samples if the claim were true — rarer than α = $alphaPct%.'
                    : 'A sample like this would show up in about $pct% of samples even if the claim were true. That doesn\'t prove the claim is true.',
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
              if (callComp != null) ...[
                const SizedBox(height: 6),
                Text(
                  callComp,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ],
          ),
        ),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 4),
            title: const Text(
              'Show the maths',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.maroon,
              ),
            ),
            children: [
              _MathRow('Sample tea drinkers', '${result.tea} / ${result.n}'),
              _MathRow('Sample share (p̂)', st3FormatFixed(result.pHat, 3)),
              _MathRow('Claimed share (p₀)', st3FormatFixed(result.p0, 2)),
              _MathRow('Expected if H0 true', '${result.expected}'),
              _MathRow('Standard error (SE)', st3FormatFixed(result.se, 4)),
              _MathRow('z-statistic', st3FormatFixed(result.z, 3)),
              _MathRow('Two-sided p-value', st3FormatFixed(result.pValue, 4)),
              _MathRow('Strictness (α)', st3FormatFixed(result.alpha, 2)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOutcomeStamp(St3Outcome outcome, double alpha) {
    final alphaPct = (alpha * 100).round();
    final (heading, body, good) = switch (outcome) {
      St3Outcome.falseAlarm => (
        'False alarm (Type I error)',
        'The café was right, but this sample made us doubt it. This happens by design about $alphaPct% of the time.',
        false,
      ),
      St3Outcome.correctKeep => (
        'Correct',
        'The café was right and we didn\'t doubt it.',
        true,
      ),
      St3Outcome.correctCatch => (
        'Correct catch',
        'The claim was wrong and the sample showed it.',
        true,
      ),
      St3Outcome.missedMistake => (
        'Missed mistake (Type II error)',
        'The claim was wrong, but this sample wasn\'t enough to show it. Bigger samples miss less often.',
        false,
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: good ? AppColors.rightBg : AppColors.wrongBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (good ? AppColors.right : AppColors.wrong).withValues(
            alpha: 0.3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: good ? AppColors.right : AppColors.wrong,
            ),
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 13, height: 1.35)),
        ],
      ),
    );
  }

  Widget _buildTownCard() {
    return _SectionCard(
      title: 'Town (400 people)',
      headerTrailing: Text(
        _truthShown ? 'Truth revealed' : 'Hidden until step 4',
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: AspectRatio(
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onTapDown: (details) {
                        final size = constraints.biggest;
                        if (size.width <= 0 || size.height <= 0) return;
                        final col = (details.localPosition.dx / size.width * 20)
                            .floor()
                            .clamp(0, 19);
                        final row =
                            (details.localPosition.dy / size.height * 20)
                                .floor()
                                .clamp(0, 19);
                        setState(() => _inspectedPerson = row * 20 + col);
                      },
                      child: CustomPaint(
                        size: constraints.biggest,
                        painter: _TownGridPainter(
                          town: _town,
                          sample: _sample ?? const [],
                          revealedCount: _revealed,
                          truthShown: _truthShown,
                          inspected: _inspectedPerson,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (_inspectedPerson != null) ...[
            Text(
              _personCaption(_inspectedPerson!),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
          ],
          const Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _DotLegend(label: 'Prefers tea', color: _teaColor),
              _DotLegend(label: 'Prefers coffee', color: _coffeeColor),
              _DotLegend(label: 'Not asked yet', color: _unknownColor),
              _DotLegend(
                label: 'In our sample',
                color: Colors.transparent,
                border: _ringColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSampleCard(St3TestResult? result) {
    final sample = _sample;
    final teaShown = sample == null
        ? 0
        : st3CountTea(_town, sample.take(_revealed).toList());
    final expected = (_sampleSize * st3ClaimedShare).round();

    return _SectionCard(
      title: 'Sample',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sample == null)
            const Text(
              'Nobody has been asked yet. In step 2 you\'ll pick people at random.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            )
          else ...[
            Row(
              children: [
                _CompactMetric('Asked', '$_revealed / ${sample.length}'),
                const SizedBox(width: 8),
                _CompactMetric('Expected tea', '$expected'),
                const SizedBox(width: 8),
                _CompactMetric('Got tea', '$teaShown'),
              ],
            ),
            const SizedBox(height: 10),
            _BarComparison(
              label: 'What we\'d expect (50%)',
              fraction: st3ClaimedShare,
              color: const Color(0xFF94A3B8),
            ),
            const SizedBox(height: 6),
            _BarComparison(
              label: 'What we got (${_revealed == 0 ? 0 : ((teaShown / _revealed) * 100).round()}%)',
              fraction: _revealed == 0 ? 0 : teaShown / _revealed,
              color: _teaColor,
            ),
          ],
          if (_history.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Recent samples (same town, different samples):',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final entry in _history)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Text(
                      '${entry.tea}/${entry.n} tea',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStudiesCard() {
    final studies = _studies;
    final doubted = studies == null
        ? 0
        : studies.take(_studiesFilled).where((d) => d).length;
    final expectedFalseAlarms = (_studyStrictness.alpha * st3StudyCount).round();

    return _SectionCard(
      title: '100 Studies',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (studies == null)
            const Text(
              'Tap "Run 100 studies" above to simulate 100 fresh random samples.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            )
          else ...[
            Row(
              children: [
                _CompactMetric('Studies', '$_studiesFilled / $st3StudyCount'),
                const SizedBox(width: 8),
                _CompactMetric('Doubted', '$doubted'),
                const SizedBox(width: 8),
                _CompactMetric(
                  _studyTown == St3TownKind.right ? 'Type I %' : 'Power %',
                  _studiesFilled == 0
                      ? '0%'
                      : '${((doubted / _studiesFilled) * 100).round()}%',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(
                    painter: _StudyGridPainter(
                      studies: studies,
                      filled: _studiesFilled,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _DotLegend(label: 'Doubted the claim', color: AppColors.maroon),
                _DotLegend(label: 'Didn\'t doubt it', color: _unknownColor),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _studyTown == St3TownKind.right
                  ? '$doubted of $_studiesFilled studies doubted the claim even though it was true (false alarms / Type I errors; expected about $expectedFalseAlarms of 100).'
                  : '$doubted of $_studiesFilled studies caught the mistake (catch rate / statistical power). Bigger samples catch mistakes more often.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  ButtonStyle _primaryStyle() => FilledButton.styleFrom(
    minimumSize: const Size(0, 42),
    padding: const EdgeInsets.symmetric(horizontal: 14),
  );

  ButtonStyle _outlineStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size(0, 42),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    side: const BorderSide(color: AppColors.line, width: 1.2),
    foregroundColor: AppColors.ink,
    backgroundColor: Colors.white,
  );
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

class _BarComparison extends StatelessWidget {
  final String label;
  final double fraction;
  final Color color;
  const _BarComparison({
    required this.label,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: AppColors.line,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _DotLegend extends StatelessWidget {
  final String label;
  final Color color;
  final Color? border;
  const _DotLegend({required this.label, required this.color, this.border});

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
            shape: BoxShape.circle,
            border: border == null ? null : Border.all(color: border!, width: 2),
          ),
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

class _MathRow extends StatelessWidget {
  final String label;
  final String value;
  const _MathRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SurpriseMeterPainter extends CustomPainter {
  final double fill;
  final double strictnessMark;
  final bool doubt;

  const _SurpriseMeterPainter({
    required this.fill,
    required this.strictnessMark,
    required this.doubt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 5, size.width, 12),
      const Radius.circular(6),
    );
    canvas.drawRRect(trackRect, Paint()..color = AppColors.line);

    final fillWidth = (size.width * fill.clamp(0.0, 1.0));
    if (fillWidth > 0) {
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 5, fillWidth, 12),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        fillRect,
        Paint()..color = doubt ? AppColors.maroon : AppColors.tip,
      );
    }

    final markX = size.width * strictnessMark.clamp(0.0, 1.0);
    canvas.drawLine(
      Offset(markX, 0),
      Offset(markX, size.height),
      Paint()
        ..color = AppColors.ink
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(_SurpriseMeterPainter old) =>
      old.fill != fill ||
      old.strictnessMark != strictnessMark ||
      old.doubt != doubt;
}

class _TownGridPainter extends CustomPainter {
  final List<St3Preference> town;
  final List<int> sample;
  final int revealedCount;
  final bool truthShown;
  final int? inspected;

  const _TownGridPainter({
    required this.town,
    required this.sample,
    required this.revealedCount,
    required this.truthShown,
    this.inspected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 20;
    final cellH = size.height / 20;
    final radius = math.min(cellW, cellH) * 0.36;
    final samplePos = <int, int>{
      for (var i = 0; i < sample.length; i++) sample[i]: i,
    };

    for (var i = 0; i < st3PopulationSize; i++) {
      final row = i ~/ 20;
      final col = i % 20;
      final center = Offset((col + 0.5) * cellW, (row + 0.5) * cellH);
      final pos = samplePos[i];
      final inSample = pos != null;
      final isRevealed = truthShown || (pos != null && pos < revealedCount);

      final color = !isRevealed
          ? _unknownColor
          : (town[i] == St3Preference.tea ? _teaColor : _coffeeColor);

      canvas.drawCircle(center, radius, Paint()..color = color);

      if (inSample && pos < revealedCount) {
        canvas.drawCircle(
          center,
          radius + 1.2,
          Paint()
            ..color = _ringColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }

      if (inspected == i) {
        canvas.drawCircle(
          center,
          radius + 2.4,
          Paint()
            ..color = AppColors.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TownGridPainter old) =>
      old.town != town ||
      old.sample != sample ||
      old.revealedCount != revealedCount ||
      old.truthShown != truthShown ||
      old.inspected != inspected;
}

class _StudyGridPainter extends CustomPainter {
  final List<bool> studies;
  final int filled;

  const _StudyGridPainter({required this.studies, required this.filled});

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 10;
    final cellH = size.height / 10;
    const gap = 3.0;

    for (var i = 0; i < st3StudyCount; i++) {
      final r = i ~/ 10;
      final c = i % 10;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          c * cellW + gap / 2,
          r * cellH + gap / 2,
          math.max(1, cellW - gap),
          math.max(1, cellH - gap),
        ),
        const Radius.circular(4),
      );
      final color = i >= filled
          ? AppColors.line
          : (studies[i] ? AppColors.maroon : _unknownColor);
      canvas.drawRRect(rect, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_StudyGridPainter old) =>
      old.studies != studies || old.filled != filled;
}
