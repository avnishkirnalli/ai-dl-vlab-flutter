import 'dart:convert';

/// Validation error thrown when a CSP definition or puzzle draft is invalid.
class CspValidationException implements Exception {
  final String message;
  const CspValidationException(this.message);

  @override
  String toString() => message;
}

typedef CspPairPredicate = bool Function(Object left, Object right);
typedef CspUnaryPredicate = bool Function(Object value);

/// A CSP variable with a finite domain and optional given clue.
class CspVariable {
  final String id;
  final List<Object> domain;
  final Object? given;

  const CspVariable({
    required this.id,
    required this.domain,
    this.given,
  });
}

/// Unary constraint restricting a single variable's allowed values.
class CspUnaryConstraint {
  final String variable;
  final CspUnaryPredicate accepts;

  const CspUnaryConstraint({
    required this.variable,
    required this.accepts,
  });
}

/// Binary constraint between two distinct variables.
class CspBinaryConstraint {
  final String left;
  final String right;
  final CspPairPredicate accepts;

  const CspBinaryConstraint({
    required this.left,
    required this.right,
    required this.accepts,
  });
}

/// Complete CSP problem specification.
class CspProblem {
  final List<CspVariable> variables;
  final List<CspUnaryConstraint> unary;
  final List<CspBinaryConstraint> binary;

  const CspProblem({
    required this.variables,
    this.unary = const [],
    required this.binary,
  });
}

/// Solver strategy supported by AI-2.
enum CspSolver {
  backtracking('Backtracking'),
  forward('Forward checking'),
  mac('AC-3 with MAC');

  final String label;
  const CspSolver(this.label);
}

/// Variable-selection and solver configuration.
class CspOptions {
  final CspSolver solver;
  final bool mrv;
  final bool degree;

  const CspOptions({
    this.solver = CspSolver.backtracking,
    this.mrv = true,
    this.degree = true,
  });

  CspOptions copyWith({
    CspSolver? solver,
    bool? mrv,
    bool? degree,
  }) {
    return CspOptions(
      solver: solver ?? this.solver,
      mrv: mrv ?? this.mrv,
      degree: degree ?? this.degree,
    );
  }

  String get orderingLabel =>
      mrv ? (degree ? 'MRV + degree' : 'MRV') : 'Input order';
}

/// Search lifecycle status.
enum CspStatus {
  running('Ready'),
  solved('Solved'),
  unsatisfiable('Unsatisfiable'),
  invalid('Invalid'),
  cancelled('Cancelled'),
  consistent('Arc-consistent');

  final String label;
  const CspStatus(this.label);
}

/// Event kinds emitted as the CSP search steps forward.
enum CspEventKind {
  attempt,
  assign,
  conflict,
  prune,
  restore,
  backtrack,
  complete,
}

/// A single step event in the CSP execution trace.
class CspEvent {
  final CspEventKind kind;
  final String? variable;
  final Object? value;
  final List<String> neighbors;
  final String message;

  const CspEvent({
    required this.kind,
    this.variable,
    this.value,
    this.neighbors = const [],
    required this.message,
  });
}

/// Counters tracking search effort.
class CspCounters {
  int assignments;
  int backtracks;
  int pruned;

  CspCounters({
    this.assignments = 0,
    this.backtracks = 0,
    this.pruned = 0,
  });

  CspCounters copy() => CspCounters(
    assignments: assignments,
    backtracks: backtracks,
    pruned: pruned,
  );
}

/// Most recent domain modification on a variable in the last advance batch.
enum CspChangeKind { prune, restore }

/// Immutable snapshot of the CSP solver state for UI rendering.
class CspSnapshot {
  final CspStatus status;
  final Map<String, Object> assignments;
  final Map<String, List<Object>> domains;
  final CspCounters counters;
  final CspEvent? event;
  final Map<String, CspChangeKind> recentChanges;

  const CspSnapshot({
    required this.status,
    required this.assignments,
    required this.domains,
    required this.counters,
    this.event,
    required this.recentChanges,
  });
}

/// Returns values in [left] that have no supporting partner in [right] under [accepts].
List<Object> revise(
  List<Object> left,
  List<Object> right,
  CspPairPredicate accepts,
) {
  return [
    for (final x in left)
      if (!right.any((y) => accepts(x, y))) x,
  ];
}

class _TrailEntry {
  final String id;
  final Object value;
  final int index;
  const _TrailEntry(this.id, this.value, this.index);
}

/// Stepwise CSP search engine supporting Backtracking, Forward Checking, and MAC/AC-3.
class CspSearch {
  final CspProblem problem;
  final CspOptions options;
  final bool propagationOnly;

  final Map<String, List<Object>> _domains = {};
  final Map<String, Object> _assignment = {};
  final Map<String, Map<String, List<CspPairPredicate>>> _neighbors = {};
  final Map<String, Object> _given = {};
  final CspCounters _counters = CspCounters();
  final List<_TrailEntry> _trail = [];
  final Map<String, CspChangeKind> _changes = {};

  CspStatus _status = CspStatus.running;
  CspEvent? _event;
  bool _lastOk = false;
  late final Iterator<CspEvent> _trace;

  CspSearch(
    this.problem,
    this.options, {
    this.propagationOnly = false,
  }) {
    try {
      _validate();
      _trace = _run().iterator;
    } on CspValidationException catch (e) {
      _event = _finish(CspStatus.invalid, e.message);
      _trace = const <CspEvent>[].iterator;
    }
  }

  CspEvent _finish(CspStatus result, String message) {
    _status = result;
    return CspEvent(kind: CspEventKind.complete, message: message);
  }

  void _validate() {
    if (problem.variables.isEmpty) {
      throw const CspValidationException('Add at least one variable.');
    }
    for (final variable in problem.variables) {
      final id = variable.id;
      final domain = variable.domain;
      final clue = variable.given;
      if (id.trim().isEmpty || _domains.containsKey(id)) {
        throw const CspValidationException(
          'Variable IDs must be unique and nonempty.',
        );
      }
      if (domain.isEmpty ||
          domain.toSet().length != domain.length ||
          domain.any((v) => v is num && !v.isFinite)) {
        throw CspValidationException(
          'Domain for $id must contain distinct, valid values.',
        );
      }
      if (clue != null && !domain.contains(clue)) {
        throw CspValidationException('Clue for $id is outside its domain.');
      }
      _domains[id] = clue == null ? List<Object>.of(domain) : <Object>[clue];
      _neighbors[id] = <String, List<CspPairPredicate>>{};
      if (clue != null) {
        _given[id] = clue;
        _assignment[id] = clue;
      }
    }
    for (final unary in problem.unary) {
      if (!_domains.containsKey(unary.variable)) {
        throw CspValidationException(
          'Unknown variable ${unary.variable} in unary constraint.',
        );
      }
      final clue = _given[unary.variable];
      if (clue != null && !unary.accepts(clue)) {
        throw CspValidationException(
          'Clue for ${unary.variable} violates a unary constraint.',
        );
      }
    }
    for (final constraint in problem.binary) {
      final left = constraint.left;
      final right = constraint.right;
      final accepts = constraint.accepts;
      if (left == right ||
          !_neighbors.containsKey(left) ||
          !_neighbors.containsKey(right)) {
        throw const CspValidationException(
          'Binary constraints must link two distinct existing variables.',
        );
      }
      final l = _given[left];
      final r = _given[right];
      if (l != null && r != null && !accepts(l, r)) {
        throw CspValidationException('Conflicting clues at $left and $right.');
      }
      _addArc(left, right, accepts);
      _addArc(right, left, (y, x) => accepts(x, y));
    }
  }

  void _addArc(String from, String to, CspPairPredicate accepts) {
    final arcs = _neighbors[from]!;
    final tests = arcs.putIfAbsent(to, () => <CspPairPredicate>[]);
    tests.add(accepts);
  }

  List<String> _assignedConflicts(String id, Object value) {
    final conflicts = <String>[];
    for (final entry in _neighbors[id]!.entries) {
      final other = _assignment[entry.key];
      if (other != null && !entry.value.every((check) => check(value, other))) {
        conflicts.add(entry.key);
      }
    }
    return conflicts;
  }

  Iterable<CspEvent> _prune(
    String id,
    List<Object> values,
    String cause,
  ) sync* {
    final domain = _domains[id]!;
    for (final value in values) {
      final index = domain.indexOf(value);
      if (index < 0) continue;
      _trail.add(_TrailEntry(id, value, index));
      domain.removeAt(index);
      _counters.pruned++;
      _changes[id] = CspChangeKind.prune;
      yield CspEvent(
        kind: CspEventKind.prune,
        variable: id,
        value: value,
        message: 'Removed $value from $id. $cause',
      );
    }
  }

  _TrailEntry _restoreLast() {
    final entry = _trail.removeLast();
    _domains[entry.id]!.insert(entry.index, entry.value);
    return entry;
  }

  Iterable<CspEvent> _restore(int marker) sync* {
    while (_trail.length > marker) {
      final entry = _restoreLast();
      _changes[entry.id] = CspChangeKind.restore;
      yield CspEvent(
        kind: CspEventKind.restore,
        variable: entry.id,
        value: entry.value,
        message: 'Restored candidate ${entry.value} in ${entry.id}.',
      );
    }
  }

  Iterable<CspEvent> _forward(String id) sync* {
    final value = _assignment[id]!;
    for (final entry in _neighbors[id]!.entries) {
      final peer = entry.key;
      if (_assignment.containsKey(peer)) continue;
      final tests = entry.value;
      final removed = [
        for (final other in _domains[peer]!)
          if (!tests.every((check) => check(value, other))) other,
      ];
      yield* _prune(peer, removed, 'Forward check from $id.');
      if (_domains[peer]!.isEmpty) {
        yield CspEvent(
          kind: CspEventKind.conflict,
          variable: peer,
          neighbors: [id],
          message: 'No candidates remain in $peer.',
        );
        _lastOk = false;
        return;
      }
    }
    _lastOk = true;
  }

  Iterable<CspEvent> _ac3(List<(String, String)> seeds) sync* {
    // A pending arc appears once. Deleting it before revision allows later requeueing.
    final pending = <String, (String, String)>{};
    for (final pair in seeds) {
      pending[jsonEncode([pair.$1, pair.$2])] = pair;
    }
    while (pending.isNotEmpty) {
      final firstKey = pending.keys.first;
      final pair = pending.remove(firstKey)!;
      final from = pair.$1;
      final to = pair.$2;
      final tests = _neighbors[from]![to]!;
      final removed = revise(
        _domains[from]!,
        _domains[to]!,
        (x, y) => tests.every((check) => check(x, y)),
      );
      if (removed.isEmpty) continue;
      yield* _prune(from, removed, 'AC-3 found no support in $to.');
      if (_domains[from]!.isEmpty) {
        yield CspEvent(
          kind: CspEventKind.conflict,
          variable: from,
          neighbors: [to],
          message: 'Arc consistency emptied $from.',
        );
        _lastOk = false;
        return;
      }
      for (final peer in _neighbors[from]!.keys) {
        if (peer != to) {
          pending[jsonEncode([peer, from])] = (peer, from);
        }
      }
    }
    _lastOk = true;
  }

  String? _chooseVariable() {
    String? best;
    var bestRemaining = 1 << 30;
    var bestDegree = -1;
    for (final variable in problem.variables) {
      final id = variable.id;
      if (_assignment.containsKey(id)) continue;
      if (!options.mrv) return id;
      final remaining = _domains[id]!
          .where((value) => _assignedConflicts(id, value).isEmpty)
          .length;
      final degree = options.degree
          ? _neighbors[id]!.keys
                .where((peer) => !_assignment.containsKey(peer))
                .length
          : 0;
      if (remaining < bestRemaining ||
          (remaining == bestRemaining && degree > bestDegree)) {
        best = id;
        bestRemaining = remaining;
        bestDegree = degree;
      }
    }
    return best;
  }

  Iterable<CspEvent> _search() sync* {
    final id = _chooseVariable();
    if (id == null) {
      _lastOk = true;
      return;
    }
    final candidates = List<Object>.of(_domains[id]!);
    for (final value in candidates) {
      _counters.assignments++;
      yield CspEvent(
        kind: CspEventKind.attempt,
        variable: id,
        value: value,
        message: 'Trying $id = $value.',
      );
      final conflicts = _assignedConflicts(id, value);
      if (conflicts.isNotEmpty) {
        yield CspEvent(
          kind: CspEventKind.conflict,
          variable: id,
          value: value,
          neighbors: conflicts,
          message: '$id conflicts with ${conflicts.join(', ')}.',
        );
        continue;
      }
      final marker = _trail.length;
      _assignment[id] = value;
      yield CspEvent(
        kind: CspEventKind.assign,
        variable: id,
        value: value,
        message: 'Assigned $value to $id.',
      );
      var valid = true;
      if (options.solver != CspSolver.backtracking) {
        yield* _prune(
          id,
          _domains[id]!.where((c) => c != value).toList(),
          'Restricted to the chosen value.',
        );
        if (options.solver == CspSolver.forward) {
          yield* _forward(id);
          valid = _lastOk;
        } else {
          yield* _ac3([for (final peer in _neighbors[id]!.keys) (peer, id)]);
          valid = _lastOk;
        }
      }
      if (valid) {
        yield* _search();
        if (_lastOk) {
          _lastOk = true;
          return;
        }
      }
      _assignment.remove(id);
      _counters.backtracks++;
      yield CspEvent(
        kind: CspEventKind.backtrack,
        variable: id,
        value: value,
        message: 'Backtracked from $id = $value.',
      );
      yield* _restore(marker);
    }
    _lastOk = false;
  }

  Iterable<CspEvent> _run() sync* {
    for (final unary in problem.unary) {
      final removed = _domains[unary.variable]!
          .where((value) => !unary.accepts(value))
          .toList();
      yield* _prune(unary.variable, removed, 'Unary restriction.');
      if (_domains[unary.variable]!.isEmpty) {
        yield _finish(
          CspStatus.unsatisfiable,
          'Unary restrictions emptied ${unary.variable}.',
        );
        return;
      }
    }
    if (propagationOnly || options.solver == CspSolver.mac) {
      final arcs = <(String, String)>[
        for (final entry in _neighbors.entries)
          for (final peer in entry.value.keys) (entry.key, peer),
      ];
      yield* _ac3(arcs);
      if (!_lastOk) {
        yield _finish(
          CspStatus.unsatisfiable,
          'Propagation found a contradiction.',
        );
        return;
      }
    } else if (options.solver == CspSolver.forward) {
      for (final id in _given.keys) {
        yield* _forward(id);
        if (!_lastOk) {
          yield _finish(
            CspStatus.unsatisfiable,
            'Forward checking from the clues found a contradiction.',
          );
          return;
        }
      }
    }
    if (propagationOnly) {
      yield _finish(
        CspStatus.consistent,
        'Arc consistency reached. Search is still needed to establish a solution.',
      );
    } else {
      yield* _search();
      if (_lastOk) {
        yield _finish(
          CspStatus.solved,
          'Found a complete assignment that satisfies every constraint.',
        );
      } else {
        yield _finish(CspStatus.unsatisfiable, 'All search branches failed.');
      }
    }
  }

  /// Advances the search by up to [maxEvents] events (or until [timeBudgetMs] elapses).
  CspEvent? advance({int maxEvents = 1, int? timeBudgetMs}) {
    _changes.clear();
    final stopwatch = timeBudgetMs == null ? null : (Stopwatch()..start());
    for (var i = 0; i < maxEvents && _status == CspStatus.running; i++) {
      if (!_trace.moveNext()) break;
      _event = _trace.current;
      if (stopwatch != null && stopwatch.elapsedMilliseconds >= timeBudgetMs!) {
        break;
      }
    }
    return _event;
  }

  /// Cancels an active search and restores initial clues and domains.
  void cancel() {
    if (_status != CspStatus.running) return;
    while (_trail.isNotEmpty) {
      _restoreLast();
    }
    _assignment
      ..clear()
      ..addAll(_given);
    _changes.clear();
    _event = _finish(
      CspStatus.cancelled,
      'Cancelled. Restored the initial domains and clues.',
    );
  }

  /// Captures an immutable snapshot of the current search state.
  CspSnapshot snapshot() {
    return CspSnapshot(
      status: _status,
      assignments: Map<String, Object>.unmodifiable(Map.of(_assignment)),
      domains: Map<String, List<Object>>.unmodifiable({
        for (final entry in _domains.entries)
          entry.key: List<Object>.unmodifiable(entry.value),
      }),
      counters: _counters.copy(),
      event: _event,
      recentChanges: Map<String, CspChangeKind>.unmodifiable(Map.of(_changes)),
    );
  }
}

/// Puzzle mode supported by AI-2.
enum CspMode {
  sudoku('Sudoku'),
  scheduling('Exam scheduling');

  final String label;
  const CspMode(this.label);
}

/// Playback speed preset matching the reference website.
class CspSpeed {
  final String label;
  final int delayMs;
  final int batch;

  const CspSpeed(this.label, this.delayMs, this.batch);
}

const List<CspSpeed> cspSpeeds = [
  CspSpeed('Slow', 340, 1),
  CspSpeed('Normal', 100, 2),
  CspSpeed('Fast', 45, 30),
  CspSpeed('Maximum', 16, 2500),
];

const List<int> _sudokuDigits = [1, 2, 3, 4, 5, 6, 7, 8, 9];

String cellId(int row, int col) => 'R${row + 1}C${col + 1}';

bool _differs(Object left, Object right) => left != right;

enum SudokuPreset { easy, hard }

const Map<SudokuPreset, String> sudokuPresets = {
  SudokuPreset.easy:
      '530070000\n600195000\n098000060\n800060003\n400803001\n700020006\n060000280\n000419005\n000080079',
  SudokuPreset.hard:
      '100007090\n030020008\n009600500\n005300900\n010080002\n600004000\n300000010\n040000007\n007000300',
};

/// Parses a 9x9 Sudoku string (using 1-9 for clues and 0 or . for blanks).
CspProblem sudokuProblem(String text) {
  final cells = text.replaceAll(RegExp(r'\s'), '');
  if (!RegExp(r'^[0-9.]{81}$').hasMatch(cells)) {
    throw const CspValidationException(
      'Enter 81 cells using 1–9 for clues and 0 or . for blanks.',
    );
  }
  final variables = <CspVariable>[
    for (var i = 0; i < 81; i++)
      CspVariable(
        id: cellId(i ~/ 9, i % 9),
        domain: _sudokuDigits,
        given: (cells[i] == '0' || cells[i] == '.') ? null : int.parse(cells[i]),
      ),
  ];

  int box(int i) => (i ~/ 27) * 3 + ((i % 9) ~/ 3);

  final binary = <CspBinaryConstraint>[];
  for (var i = 0; i < 81; i++) {
    for (var j = i + 1; j < 81; j++) {
      if (i ~/ 9 == j ~/ 9 || i % 9 == j % 9 || box(i) == box(j)) {
        binary.add(
          CspBinaryConstraint(
            left: variables[i].id,
            right: variables[j].id,
            accepts: _differs,
          ),
        );
      }
    }
  }
  return CspProblem(variables: variables, binary: binary);
}

const String schedulePresetExams =
    'Algorithms: Mon 09:00, Mon 11:00\n'
    'Databases: Mon 09:00, Mon 11:00, Tue 09:00\n'
    'Networks: Mon 11:00, Tue 09:00\n'
    'Statistics: Mon 09:00, Tue 09:00\n'
    'Operating Systems: Mon 11:00, Tue 09:00';

const String schedulePresetConflicts =
    'Algorithms, Databases\n'
    'Algorithms, Networks\n'
    'Databases, Statistics\n'
    'Databases, Networks\n'
    'Networks, Operating Systems\n'
    'Statistics, Operating Systems';

/// Parses exam domains and binary conflict pairs into a scheduling CSP.
CspProblem schedulingProblem(String exams, String conflicts) {
  List<String> rows(String text) => text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  final variables = <CspVariable>[];
  for (final line in rows(exams)) {
    final colon = line.indexOf(':');
    if (colon <= 0) {
      throw const CspValidationException(
        'Write each exam as Exam name: Slot A, Slot B.',
      );
    }
    final id = line.substring(0, colon).trim();
    final domain = line
        .substring(colon + 1)
        .split(',')
        .map((slot) => slot.trim())
        .toList();
    if (id.isEmpty || domain.any((slot) => slot.isEmpty)) {
      throw const CspValidationException(
        'Each exam needs a name and at least one valid slot.',
      );
    }
    variables.add(CspVariable(id: id, domain: domain));
  }

  if (variables.length > 30 ||
      variables.any((v) => v.domain.length > 20)) {
    throw const CspValidationException(
      'Use up to 30 exams with up to 20 allowed slots per exam.',
    );
  }

  final binary = <CspBinaryConstraint>[];
  for (final line in rows(conflicts)) {
    final pair = line.split(',').map((name) => name.trim()).toList();
    if (pair.length != 2 || pair.any((name) => name.isEmpty)) {
      throw const CspValidationException(
        'Write each conflict as Exam A, Exam B.',
      );
    }
    binary.add(
      CspBinaryConstraint(
        left: pair[0],
        right: pair[1],
        accepts: _differs,
      ),
    );
  }
  return CspProblem(variables: variables, binary: binary);
}
