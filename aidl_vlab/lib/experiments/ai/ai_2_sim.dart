import 'dart:async';

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ai_2_math.dart';

class _CspPuzzle {
  final String name;
  final CspMode mode;
  final CspProblem problem;

  const _CspPuzzle({
    required this.name,
    required this.mode,
    required this.problem,
  });
}

class _ObservationRow {
  final String puzzle;
  final String solver;
  final String ordering;
  final CspSnapshot snapshot;

  const _ObservationRow({
    required this.puzzle,
    required this.solver,
    required this.ordering,
    required this.snapshot,
  });
}

class _CompareJob {
  final CspSearch engine;
  final String name;
  final String order;
  final String label;

  const _CompareJob({
    required this.engine,
    required this.name,
    required this.order,
    required this.label,
  });
}

/// Interactive Constraint Satisfaction Problems simulation for AI-2.
class Ai2Simulation extends StatefulWidget {
  const Ai2Simulation({super.key});

  @override
  State<Ai2Simulation> createState() => _Ai2SimulationState();
}

class _Ai2SimulationState extends State<Ai2Simulation> {
  late _CspPuzzle _puzzle;
  CspOptions _options = const CspOptions();
  CspMode _mode = CspMode.sudoku;

  late final TextEditingController _sudokuCtrl;
  late final TextEditingController _examsCtrl;
  late final TextEditingController _conflictsCtrl;

  String _error = '';
  late CspSearch _engine;
  late CspSnapshot _snapshot;
  bool _playing = false;
  bool _standalone = false;
  int _speedIndex = 1; // Normal
  final List<_ObservationRow> _rows = [];

  String? _comparison;
  final List<_CompareJob> _jobs = [];
  Timer? _playTimer;
  Timer? _compareTimer;
  String? _selectedCellId;

  @override
  void initState() {
    super.initState();
    final easyText = sudokuPresets[SudokuPreset.easy]!;
    _puzzle = _CspPuzzle(
      name: 'Easy Sudoku',
      mode: CspMode.sudoku,
      problem: sudokuProblem(easyText),
    );
    _sudokuCtrl = TextEditingController(text: easyText);
    _examsCtrl = TextEditingController(text: schedulePresetExams);
    _conflictsCtrl = TextEditingController(text: schedulePresetConflicts);
    _engine = CspSearch(_puzzle.problem, _options);
    _snapshot = _engine.snapshot();
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    _compareTimer?.cancel();
    _sudokuCtrl.dispose();
    _examsCtrl.dispose();
    _conflictsCtrl.dispose();
    super.dispose();
  }

  void _stopPlay() {
    _playTimer?.cancel();
    _playTimer = null;
    _playing = false;
  }

  void _stopComparison() {
    _compareTimer?.cancel();
    _compareTimer = null;
    for (final job in _jobs) {
      job.engine.cancel();
    }
    _jobs.clear();
    _comparison = null;
  }

  CspSearch _begin(
    _CspPuzzle nextPuzzle,
    CspOptions nextOptions, {
    bool propagate = false,
  }) {
    _engine.cancel();
    final next = CspSearch(
      nextPuzzle.problem,
      nextOptions,
      propagationOnly: propagate,
    );
    _engine = next;
    _snapshot = next.snapshot();
    _standalone = propagate;
    return next;
  }

  void _changePuzzle(_CspPuzzle next) {
    setState(() {
      _stopPlay();
      _stopComparison();
      _error = '';
      _selectedCellId = null;
      _puzzle = next;
      _begin(next, _options);
    });
  }

  void _selectSudokuPreset(SudokuPreset preset) {
    final text = sudokuPresets[preset]!;
    final label = preset == SudokuPreset.easy ? 'Easy Sudoku' : 'Hard Sudoku';
    _mode = CspMode.sudoku;
    _sudokuCtrl.text = text;
    _changePuzzle(
      _CspPuzzle(
        name: label,
        mode: CspMode.sudoku,
        problem: sudokuProblem(text),
      ),
    );
  }

  void _selectTimetablePreset() {
    _mode = CspMode.scheduling;
    _examsCtrl.text = schedulePresetExams;
    _conflictsCtrl.text = schedulePresetConflicts;
    _changePuzzle(
      _CspPuzzle(
        name: 'Exam timetable',
        mode: CspMode.scheduling,
        problem: schedulingProblem(
          schedulePresetExams,
          schedulePresetConflicts,
        ),
      ),
    );
  }

  void _applyCustomPuzzle() {
    setState(() {
      _stopPlay();
      _stopComparison();
    });
    try {
      final problem = _mode == CspMode.sudoku
          ? sudokuProblem(_sudokuCtrl.text)
          : schedulingProblem(_examsCtrl.text, _conflictsCtrl.text);
      _changePuzzle(
        _CspPuzzle(
          name: _mode == CspMode.sudoku ? 'Custom Sudoku' : 'Custom timetable',
          mode: _mode,
          problem: problem,
        ),
      );
    } on CspValidationException catch (e) {
      setState(() {
        _engine.cancel();
        _snapshot = _engine.snapshot();
        _error = e.message;
      });
    }
  }

  void _updateOptions(CspOptions next) {
    setState(() {
      _stopPlay();
      _stopComparison();
      _options = next;
      _begin(_puzzle, next);
    });
  }

  void _advance(CspSearch target, int batch) {
    target.advance(maxEvents: batch, timeBudgetMs: 8);
    final next = target.snapshot();
    setState(() {
      _snapshot = next;
      if (next.status != CspStatus.running) {
        _stopPlay();
      }
    });
  }

  void _startPlayTimer() {
    _playTimer?.cancel();
    final speed = cspSpeeds[_speedIndex];
    _playTimer = Timer.periodic(Duration(milliseconds: speed.delayMs), (_) {
      if (!mounted) {
        _stopPlay();
        return;
      }
      _advance(_engine, speed.batch);
    });
  }

  void _toggleRun() {
    if (_playing) {
      setState(_stopPlay);
      return;
    }
    setState(() {
      final restart = _standalone || _snapshot.status != CspStatus.running;
      final current = restart ? _begin(_puzzle, _options) : _engine;
      if (current.snapshot().status == CspStatus.running) {
        _playing = true;
        _startPlayTimer();
      }
    });
  }

  void _propagateOnly() {
    setState(() {
      _stopComparison();
      final next = _begin(_puzzle, _options, propagate: true);
      if (next.snapshot().status == CspStatus.running) {
        _playing = true;
        _startPlayTimer();
      }
    });
  }

  void _resetSearch() {
    setState(() {
      _stopPlay();
      _stopComparison();
      _error = '';
      _begin(_puzzle, _options);
    });
  }

  void _cancelSearch() {
    setState(() {
      _stopPlay();
      _engine.cancel();
      _snapshot = _engine.snapshot();
    });
  }

  void _startComparison() {
    setState(() {
      _stopPlay();
      _stopComparison();
      for (final solver in CspSolver.values) {
        _jobs.add(
          _CompareJob(
            engine: CspSearch(
              _puzzle.problem,
              _options.copyWith(solver: solver),
            ),
            name: _puzzle.name,
            order: _options.orderingLabel,
            label: solver.label,
          ),
        );
      }
      _comparison = _jobs.first.label;
      _compareTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
        if (!mounted || _jobs.isEmpty) {
          setState(_stopComparison);
          return;
        }
        final job = _jobs.first;
        job.engine.advance(maxEvents: 3000, timeBudgetMs: 8);
        final result = job.engine.snapshot();
        if (result.status == CspStatus.running) return;
        setState(() {
          _jobs.removeAt(0);
          _rows.add(
            _ObservationRow(
              puzzle: job.name,
              solver: job.label,
              ordering: job.order,
              snapshot: result,
            ),
          );
          if (_jobs.isEmpty) {
            _compareTimer?.cancel();
            _compareTimer = null;
            _comparison = null;
          } else {
            _comparison = _jobs.first.label;
          }
        });
      });
    });
  }

  String get _displayStatus {
    if (_error.isNotEmpty) return 'Invalid';
    if (_snapshot.status != CspStatus.running) return _snapshot.status.label;
    if (_playing) return 'Running';
    if (_snapshot.event != null) return 'Paused';
    return 'Ready';
  }

  @override
  Widget build(BuildContext context) {
    final busy = _comparison != null;
    final invalid = _snapshot.status == CspStatus.invalid || _error.isNotEmpty;
    final finished = _snapshot.status != CspStatus.running;
    final editable = !busy && !_playing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPuzzleSetupCard(editable),
        const SizedBox(height: 12),
        _buildSolverControlsCard(busy, invalid, finished, editable),
        const SizedBox(height: 12),
        _buildBoardCard(busy, invalid, finished),
        const SizedBox(height: 12),
        _buildObservationsCard(),
      ],
    );
  }

  Widget _buildPuzzleSetupCard(bool editable) {
    return _SectionCard(
      title: 'Puzzle setup',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentPicker<CspMode>(
            value: _mode,
            items: [
              for (final m in CspMode.values) (m, m.label, null),
            ],
            onChanged: (next) {
              if (!editable) return;
              if (next == CspMode.sudoku) {
                _selectSudokuPreset(SudokuPreset.easy);
              } else {
                _selectTimetablePreset();
              }
            },
          ),
          const SizedBox(height: 10),
          if (_mode == CspMode.sudoku)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PresetChip(
                  label: 'Easy preset',
                  selected: _puzzle.name == 'Easy Sudoku',
                  onTap: editable
                      ? () => _selectSudokuPreset(SudokuPreset.easy)
                      : null,
                ),
                _PresetChip(
                  label: 'Hard preset',
                  selected: _puzzle.name == 'Hard Sudoku',
                  onTap: editable
                      ? () => _selectSudokuPreset(SudokuPreset.hard)
                      : null,
                ),
              ],
            )
          else
            _PresetChip(
              label: 'Load timetable preset',
              selected: _puzzle.name == 'Exam timetable',
              onTap: editable ? _selectTimetablePreset : null,
            ),
          const SizedBox(height: 6),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 6),
              title: const Text(
                'Edit custom puzzle',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
              children: [
                if (_mode == CspMode.sudoku) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Sudoku cells (use 0 or . for blanks, 81 cells)',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _sudokuCtrl,
                    maxLines: 9,
                    minLines: 5,
                    enabled: editable,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                    decoration: _inputDecoration(),
                  ),
                ] else ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Exams and allowed slots',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _examsCtrl,
                    maxLines: 5,
                    minLines: 3,
                    enabled: editable,
                    style: const TextStyle(fontSize: 13),
                    decoration: _inputDecoration(),
                  ),
                  const SizedBox(height: 10),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Conflicting exam pairs',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _conflictsCtrl,
                    maxLines: 5,
                    minLines: 3,
                    enabled: editable,
                    style: const TextStyle(fontSize: 13),
                    decoration: _inputDecoration(),
                  ),
                ],
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: editable ? _applyCustomPuzzle : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: const Text('Apply puzzle', style: TextStyle(fontSize: 13.5)),
                  ),
                ),
              ],
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 8),
            _StatusNotice(text: _error, isError: true),
          ],
        ],
      ),
    );
  }

  Widget _buildSolverControlsCard(
    bool busy,
    bool invalid,
    bool finished,
    bool editable,
  ) {
    return _SectionCard(
      title: 'Solver controls',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Solver',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          SegmentPicker<CspSolver>(
            value: _options.solver,
            items: [
              for (final s in CspSolver.values) (s, s.label, null),
            ],
            onChanged: (next) => _updateOptions(_options.copyWith(solver: next)),
          ),
          const SizedBox(height: 10),
          _CheckRow(
            label: 'Minimum remaining values (MRV)',
            value: _options.mrv,
            onChanged: (v) => _updateOptions(_options.copyWith(mrv: v)),
          ),
          _CheckRow(
            label: 'Degree tie-breaker',
            value: _options.degree,
            enabled: _options.mrv,
            onChanged: (v) => _updateOptions(_options.copyWith(degree: v)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Playback speed',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          SegmentPicker<int>(
            value: _speedIndex,
            items: [
              for (var i = 0; i < cspSpeeds.length; i++)
                (i, cspSpeeds[i].label, null),
            ],
            onChanged: (i) {
              setState(() {
                _speedIndex = i;
                if (_playing) _startPlayTimer();
              });
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: (invalid || busy) ? null : _toggleRun,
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
                onPressed: (!editable || finished || invalid)
                    ? null
                    : () => _advance(_engine, 1),
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Step', style: TextStyle(fontSize: 13.5)),
              ),
              OutlinedButton.icon(
                onPressed: _resetSearch,
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset', style: TextStyle(fontSize: 13.5)),
              ),
              OutlinedButton.icon(
                onPressed: (finished || invalid || busy) ? null : _cancelSearch,
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.stop_rounded, size: 18),
                label: const Text('Cancel', style: TextStyle(fontSize: 13.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: (!editable || invalid) ? null : _propagateOnly,
            style: _compactOutlineStyle(),
            icon: const Icon(Icons.hub_rounded, size: 18),
            label: const Text(
              'Propagate only (AC-3)',
              style: TextStyle(fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'MAC runs AC-3 during search. Propagation alone can rule out solutions without finding a complete assignment.',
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

  Widget _buildBoardCard(bool busy, bool invalid, bool finished) {
    final isConflict =
        _snapshot.status == CspStatus.invalid ||
        _snapshot.event?.kind == CspEventKind.conflict;
    final opMessage =
        _snapshot.event?.message ??
        'Run or step through the search to see the next operation.';

    return _SectionCard(
      title: _puzzle.name,
      headerTrailing: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _StatusPill(
            text: _displayStatus,
            status: _snapshot.status,
            hasError: _error.isNotEmpty,
            playing: _playing,
          ),
          Text(
            _standalone ? 'Standalone AC-3' : _options.solver.label,
            style: const TextStyle(
              fontSize: 12.5,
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
                label: 'Assignments',
                value: '${_snapshot.counters.assignments}',
              ),
              const SizedBox(width: 8),
              _CompactMetric(
                label: 'Backtracks',
                value: '${_snapshot.counters.backtracks}',
              ),
              const SizedBox(width: 8),
              _CompactMetric(
                label: 'Values pruned',
                value: '${_snapshot.counters.pruned}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_puzzle.mode == CspMode.sudoku) ...[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return GestureDetector(
                        onTapDown: (details) {
                          final size = constraints.biggest;
                          if (size.width <= 0 || size.height <= 0) return;
                          final col = (details.localPosition.dx / size.width * 9)
                              .floor()
                              .clamp(0, 8);
                          final row =
                              (details.localPosition.dy / size.height * 9)
                                  .floor()
                                  .clamp(0, 8);
                          final tapped = cellId(row, col);
                          setState(() {
                            _selectedCellId =
                                _selectedCellId == tapped ? null : tapped;
                          });
                        },
                        child: CustomPaint(
                          size: constraints.biggest,
                          painter: _SudokuPainter(
                            problem: _puzzle.problem,
                            snapshot: _snapshot,
                            selectedCellId: _selectedCellId,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            if (_selectedCellId != null) ...[
              const SizedBox(height: 8),
              _buildSelectedCellInspector(_selectedCellId!),
            ],
          ] else
            _ScheduleBoard(
              problem: _puzzle.problem,
              snapshot: _snapshot,
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              if (_puzzle.mode == CspMode.sudoku)
                const _LegendChip(label: 'Clues', color: Color(0xFFFAF7F2)),
              const _LegendChip(label: 'Active', color: Color(0xFFDBEAFE)),
              const _LegendChip(label: 'Pruned', color: Color(0xFFFFEDD5)),
              const _LegendChip(label: 'Restored', color: Color(0xFFDCFCE7)),
              const _LegendChip(label: 'Conflict', color: Color(0xFFFEE2E2)),
            ],
          ),
          const SizedBox(height: 10),
          _StatusNotice(text: opMessage, isError: isConflict),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: (!finished ||
                        _snapshot.status == CspStatus.invalid ||
                        _error.isNotEmpty)
                    ? null
                    : () {
                        setState(() {
                          _rows.add(
                            _ObservationRow(
                              puzzle: _puzzle.name,
                              solver: _standalone
                                  ? 'Standalone AC-3'
                                  : _options.solver.label,
                              ordering: _standalone
                                  ? '—'
                                  : _options.orderingLabel,
                              snapshot: _snapshot,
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
              OutlinedButton.icon(
                onPressed: (invalid || _playing || busy)
                    ? null
                    : _startComparison,
                style: _compactOutlineStyle(),
                icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                label: const Text(
                  'Compare all solvers',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
              if (busy)
                OutlinedButton.icon(
                  onPressed: () => setState(_stopComparison),
                  style: _compactOutlineStyle(),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text(
                    'Cancel comparison',
                    style: TextStyle(fontSize: 13.5),
                  ),
                ),
            ],
          ),
          if (_comparison != null) ...[
            const SizedBox(height: 8),
            Text(
              'Comparing on the same puzzle · $_comparison',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.tip,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectedCellInspector(String id) {
    final assigned = _snapshot.assignments[id];
    final domain = _snapshot.domains[id] ?? const [];
    final isClue = _puzzle.problem.variables.any(
      (v) => v.id == id && v.given != null,
    );
    final detail = assigned != null
        ? '${isClue ? 'Clue' : 'Assigned'}: $assigned'
        : 'Candidates: ${domain.isEmpty ? 'none' : domain.join(', ')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Text(
            id,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              detail,
              style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
            ),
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
                            for (final h in const [
                              'Puzzle',
                              'Solver',
                              'Ordering',
                              'Assignments',
                              'Backtracks',
                              'Pruned',
                              'Outcome',
                            ])
                              _TableCell(text: h, header: true),
                          ],
                        ),
                        for (final row in _rows)
                          TableRow(
                            children: [
                              _TableCell(text: row.puzzle),
                              _TableCell(text: row.solver),
                              _TableCell(text: row.ordering),
                              _TableCell(
                                text: '${row.snapshot.counters.assignments}',
                              ),
                              _TableCell(
                                text: '${row.snapshot.counters.backtracks}',
                              ),
                              _TableCell(
                                text: '${row.snapshot.counters.pruned}',
                              ),
                              _TableCell(text: row.snapshot.status.label),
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

  InputDecoration _inputDecoration() {
    return InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.all(10),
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

class _PresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: onTap == null ? null : (_) => onTap!(),
      showCheckmark: false,
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: selected ? AppColors.maroon : AppColors.ink,
      ),
      selectedColor: AppColors.blush,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? AppColors.maroon : AppColors.line),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _CheckRow({
    required this.label,
    required this.value,
    this.enabled = true,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled ? () => onChanged(!value) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Checkbox(
                value: value,
                activeColor: AppColors.maroon,
                onChanged: enabled ? (v) => onChanged(v ?? false) : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: enabled ? AppColors.ink : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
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
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.maroon,
                fontFeatures: [FontFeature.tabularFigures()],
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
  final CspStatus status;
  final bool hasError;
  final bool playing;

  const _StatusPill({
    required this.text,
    required this.status,
    required this.hasError,
    required this.playing,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch ((hasError, status, playing)) {
      (true, _, _) || (_, CspStatus.invalid || CspStatus.unsatisfiable, _) => (
        AppColors.wrongBg,
        AppColors.wrong,
      ),
      (_, CspStatus.solved, _) => (AppColors.rightBg, AppColors.right),
      (_, CspStatus.consistent, _) || (_, _, true) => (
        AppColors.tipBg,
        AppColors.tip,
      ),
      _ => (AppColors.blush, AppColors.maroon),
    };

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

class _LegendChip extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: const Color(0xFF94A3B8)),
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

class _StatusNotice extends StatelessWidget {
  final String text;
  final bool isError;

  const _StatusNotice({required this.text, this.isError = false});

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
  final Color? color;

  const _TableCell({
    required this.text,
    this.header = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: header ? FontWeight.w700 : FontWeight.w500,
          color: color ?? (header ? const Color(0xFF475569) : AppColors.ink),
        ),
      ),
    );
  }
}

class _ScheduleBoard extends StatelessWidget {
  final CspProblem problem;
  final CspSnapshot snapshot;

  const _ScheduleBoard({required this.problem, required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final slotSet = <String>{};
    for (final v in problem.variables) {
      for (final s in v.domain) {
        slotSet.add(s.toString());
      }
    }
    final slots = slotSet.toList();
    final event = snapshot.event;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  decoration: const BoxDecoration(color: AppColors.cream),
                  children: [
                    const _TableCell(text: 'Exam', header: true),
                    for (final slot in slots)
                      _TableCell(text: slot, header: true),
                  ],
                ),
                for (final variable in problem.variables)
                  _buildExamRow(variable, slots, event),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 4),
            title: Text(
              'Exam conflicts (${problem.binary.length})',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.maroon,
              ),
            ),
            children: [
              for (final c in problem.binary)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• ${c.left} and ${c.right}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  TableRow _buildExamRow(
    CspVariable variable,
    List<String> slots,
    CspEvent? event,
  ) {
    final selected = snapshot.assignments[variable.id]?.toString();
    final domain = (snapshot.domains[variable.id] ?? const [])
        .map((e) => e.toString())
        .toSet();
    final conflicts =
        event?.kind == CspEventKind.conflict &&
        (event?.variable == variable.id ||
            (event?.neighbors.contains(variable.id) ?? false));
    final change = snapshot.recentChanges[variable.id];
    final rowBg = conflicts
        ? const Color(0xFFFEE2E2)
        : switch (change) {
            CspChangeKind.prune => const Color(0xFFFFEDD5),
            CspChangeKind.restore => const Color(0xFFDCFCE7),
            null => null,
          };

    return TableRow(
      decoration: rowBg != null ? BoxDecoration(color: rowBg) : null,
      children: [
        _TableCell(text: variable.id, header: true),
        for (final slot in slots)
          Container(
            color: selected == slot ? AppColors.blush : null,
            child: _TableCell(
              text: selected == slot
                  ? 'Assigned'
                  : (domain.contains(slot) && selected == null)
                  ? 'Available'
                  : '—',
              header: selected == slot,
              color: selected == slot
                  ? AppColors.maroon
                  : (domain.contains(slot) && selected == null)
                  ? AppColors.ink
                  : AppColors.muted,
            ),
          ),
      ],
    );
  }
}

class _SudokuPainter extends CustomPainter {
  final CspProblem problem;
  final CspSnapshot snapshot;
  final String? selectedCellId;

  const _SudokuPainter({
    required this.problem,
    required this.snapshot,
    this.selectedCellId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final clues = <String>{
      for (final v in problem.variables)
        if (v.given != null) v.id,
    };
    final cellW = size.width / 9;
    final cellH = size.height / 9;
    final event = snapshot.event;

    for (var row = 0; row < 9; row++) {
      for (var col = 0; col < 9; col++) {
        final id = cellId(row, col);
        final rect = Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH);
        final isClue = clues.contains(id);
        final change = snapshot.recentChanges[id];
        final highlight =
            event?.variable == id || (event?.neighbors.contains(id) ?? false);

        var bg = Colors.white;
        if (isClue) bg = const Color(0xFFFAF7F2);
        if (highlight) {
          bg = event?.kind == CspEventKind.conflict
              ? const Color(0xFFFEE2E2)
              : const Color(0xFFDBEAFE);
        }
        if (change == CspChangeKind.prune) {
          bg = const Color(0xFFFFEDD5);
        } else if (change == CspChangeKind.restore) {
          bg = const Color(0xFFDCFCE7);
        }

        canvas.drawRect(rect, Paint()..color = bg);

        if (selectedCellId == id) {
          canvas.drawRect(
            rect.deflate(1.5),
            Paint()
              ..color = AppColors.maroon
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }

        final assigned = snapshot.assignments[id];
        if (assigned != null) {
          _drawCenteredText(
            canvas,
            '$assigned',
            rect.center,
            fontSize: cellW * 0.54,
            weight: FontWeight.w800,
            color: isClue ? const Color(0xFF800000) : AppColors.ink,
          );
        } else {
          final domain = (snapshot.domains[id] ?? const []).toSet();
          final subW = cellW / 3;
          final subH = cellH / 3;
          final candSize = (cellW * 0.25).clamp(6.0, 12.0);
          for (var d = 1; d <= 9; d++) {
            if (!domain.contains(d)) continue;
            final sr = (d - 1) ~/ 3;
            final sc = (d - 1) % 3;
            final center = Offset(
              rect.left + (sc + 0.5) * subW,
              rect.top + (sr + 0.5) * subH,
            );
            _drawCenteredText(
              canvas,
              '$d',
              center,
              fontSize: candSize,
              weight: FontWeight.w600,
              color: const Color(0xFF64748B),
            );
          }
        }
      }
    }

    // Thin inner gridlines
    final thin = Paint()
      ..color = const Color(0xFFD6D3D1)
      ..strokeWidth = 1;
    for (var i = 1; i < 9; i++) {
      if (i % 3 == 0) continue;
      canvas.drawLine(
        Offset(i * cellW, 0),
        Offset(i * cellW, size.height),
        thin,
      );
      canvas.drawLine(
        Offset(0, i * cellH),
        Offset(size.width, i * cellH),
        thin,
      );
    }

    // Thick 3x3 box lines & outer border
    final thick = Paint()
      ..color = const Color(0xFF475569)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (var i = 3; i < 9; i += 3) {
      canvas.drawLine(
        Offset(i * cellW, 0),
        Offset(i * cellW, size.height),
        thick,
      );
      canvas.drawLine(
        Offset(0, i * cellH),
        Offset(size.width, i * cellH),
        thick,
      );
    }
    canvas.drawRect(Offset.zero & size, thick);
  }

  void _drawCenteredText(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required FontWeight weight,
    required Color color,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_SudokuPainter old) =>
      old.snapshot != snapshot ||
      old.problem != problem ||
      old.selectedCellId != selectedCellId;
}
