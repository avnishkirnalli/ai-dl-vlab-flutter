import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/experiments.dart';
import '../data/models.dart';
import '../data/stages.dart';

class LabProgress {
  final Set<LabStep> done;
  LabStep lastStep;
  int? bestPost; // best post-test score (correct answers)
  int attempts;
  bool bookmarked;
  DateTime? lastOpened;

  LabProgress({
    Set<LabStep>? done,
    this.lastStep = LabStep.aim,
    this.bestPost,
    this.attempts = 0,
    this.bookmarked = false,
    this.lastOpened,
  }) : done = done ?? {};

  double get fraction => done.length / LabStep.values.length;
  bool get completed => done.length == LabStep.values.length;
  bool get started => done.isNotEmpty || lastOpened != null;

  Map<String, dynamic> toJson() => {
    'done': done.map((s) => s.index).toList(),
    'last': lastStep.index,
    'best': bestPost,
    'attempts': attempts,
    'bm': bookmarked,
    'opened': lastOpened?.toIso8601String(),
  };

  factory LabProgress.fromJson(Map<String, dynamic> j) => LabProgress(
    done: {for (final i in (j['done'] as List)) LabStep.values[i as int]},
    lastStep: LabStep.values[j['last'] as int],
    bestPost: j['best'] as int?,
    attempts: (j['attempts'] as int?) ?? 0,
    bookmarked: (j['bm'] as bool?) ?? false,
    lastOpened: j['opened'] == null ? null : DateTime.tryParse(j['opened'] as String),
  );
}

class Achievement {
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final bool earned;
  const Achievement(this.name, this.description, this.icon, this.color, this.earned);
}

/// Local-first progress store. In production this syncs with the `progress`
/// and `attempts` tables so the web and app share state.
class AppState extends ChangeNotifier {
  static const _key = 'aidl_progress_v1';
  final Map<String, LabProgress> _progress = {};
  String userName = 'Priya';
  String college = 'Sardar Patel Institute of Technology';
  int streak = 0;
  SharedPreferences? _prefs;

  void setUserName(String name) {
    final trimmed = name.trim();
    final next = trimmed.isEmpty ? 'Learner' : trimmed;
    if (userName != next) {
      userName = next;
      notifyListeners();
    }
  }

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs!.getString(_key);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _progress.clear();
        map.forEach((k, v) => _progress[k] = LabProgress.fromJson(v as Map<String, dynamic>));
      } else {
        _progress.clear();
        _seedDemo();
      }
    } catch (_) {
      _progress.clear();
      _seedDemo();
    }
    notifyListeners();
  }

  /// Demo data using valid 47-catalogue slugs on first launch.
  void _seedDemo() {
    final ma1 = experimentByCode['MA-1'];
    if (ma1 != null) {
      _progress[ma1.slug] = LabProgress(
        done: LabStep.values.toSet(),
        lastStep: LabStep.references,
        bestPost: ma1.postTest.isNotEmpty ? ma1.postTest.length : null,
        attempts: ma1.postTest.isNotEmpty ? 1 : 0,
        lastOpened: DateTime.now().subtract(const Duration(days: 2)),
      );
    }
    final dl5 = experimentByCode['DL-5'];
    if (dl5 != null) {
      _progress[dl5.slug] = LabProgress(
        done: {LabStep.aim, LabStep.theory, LabStep.preTest, LabStep.procedure},
        lastStep: LabStep.simulation,
        lastOpened: DateTime.now().subtract(const Duration(hours: 3)),
      );
    }
  }

  void _save() {
    final map = _progress.map((k, v) => MapEntry(k, v.toJson()));
    _prefs?.setString(_key, jsonEncode(map));
  }

  LabProgress of(String slug) => _progress.putIfAbsent(slug, LabProgress.new);

  void open(String slug, LabStep step) {
    final p = of(slug);
    p.lastStep = step;
    p.lastOpened = DateTime.now();
    _save();
    notifyListeners();
  }

  void completeStep(String slug, LabStep step) {
    final p = of(slug);
    if (p.done.add(step)) {
      _save();
      notifyListeners();
    }
  }

  void recordPostTest(String slug, int score) {
    final p = of(slug);
    p.attempts++;
    if (p.bestPost == null || score > p.bestPost!) p.bestPost = score;
    p.done.add(LabStep.postTest);
    _save();
    notifyListeners();
  }

  void toggleBookmark(String slug) {
    final p = of(slug);
    p.bookmarked = !p.bookmarked;
    _save();
    notifyListeners();
  }

  void resetAll() {
    _progress.clear();
    _save();
    notifyListeners();
  }

  Experiment? get continueExperiment {
    final open = _progress.entries
        .where((e) => experimentBySlug.containsKey(e.key) && !e.value.completed && e.value.lastOpened != null)
        .toList()
      ..sort((a, b) => b.value.lastOpened!.compareTo(a.value.lastOpened!));
    if (open.isEmpty) return null;
    return experimentBySlug[open.first.key];
  }

  int get completedCount => experiments.where((e) => of(e.slug).completed).length;
  int get inProgressCount => experiments.where((e) => of(e.slug).started && !of(e.slug).completed).length;
  int get stepsDone => experiments.fold(0, (s, e) => s + of(e.slug).done.length);

  double get averageScore {
    final scored = experiments.where((e) => e.postTest.isNotEmpty && of(e.slug).bestPost != null).toList();
    if (scored.isEmpty) return 0;
    return scored.fold<double>(0, (s, e) => s + of(e.slug).bestPost! / e.postTest.length) / scored.length;
  }

  double pathProgress(LearningPath p) {
    final validSlugs = p.slugs.where(experimentBySlug.containsKey).toList();
    if (validSlugs.isEmpty) return 0;
    return validSlugs.fold<double>(0, (s, slug) => s + of(slug).fraction) / validSlugs.length;
  }

  double stageProgress(StageId id) {
    final stageExps = experimentsForStage(id);
    if (stageExps.isEmpty) return 0;
    return stageExps.fold<double>(0, (s, e) => s + of(e.slug).fraction) / stageExps.length;
  }

  int stageCompletedCount(StageId id) =>
      experimentsForStage(id).where((e) => of(e.slug).completed).length;

  List<Achievement> get badges {
    final perfect = experiments.any((e) => e.postTest.isNotEmpty && of(e.slug).bestPost == e.postTest.length);
    return [
      Achievement('First Steps', 'Finish your first experiment', Icons.rocket_launch_rounded, const Color(0xFFFF7043), completedCount >= 1),
      Achievement('On Fire', '7-day learning streak', Icons.local_fire_department_rounded, const Color(0xFFF4511E), streak >= 7),
      Achievement('Perfectionist', 'Score 100% on a post-test', Icons.workspace_premium_rounded, const Color(0xFFE8A317), perfect),
      Achievement(
        'Math Pioneer',
        'Complete all ${stageById[StageId.ma]!.shortTitle} labs',
        stageById[StageId.ma]!.icon,
        stageById[StageId.ma]!.accentColor,
        stageProgress(StageId.ma) >= 1,
      ),
      Achievement(
        'Stats Scholar',
        'Complete all ${stageById[StageId.st]!.shortTitle} labs',
        stageById[StageId.st]!.icon,
        stageById[StageId.st]!.accentColor,
        stageProgress(StageId.st) >= 1,
      ),
      Achievement(
        'Deep Learner',
        'Complete all ${stageById[StageId.dl]!.shortTitle} labs',
        stageById[StageId.dl]!.icon,
        stageById[StageId.dl]!.accentColor,
        stageProgress(StageId.dl) >= 1,
      ),
      Achievement(
        'Explorer',
        'Open 5 different labs',
        Icons.explore_rounded,
        const Color(0xFF00897B),
        experiments.where((e) => of(e.slug).started).length >= 5,
      ),
      Achievement(
        'Lab Legend',
        'Complete all ${experiments.length} experiments',
        Icons.emoji_events_rounded,
        const Color(0xFF990000),
        completedCount == experiments.length,
      ),
    ];
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
