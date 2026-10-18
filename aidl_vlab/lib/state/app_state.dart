import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/experiments.dart';
import '../data/models.dart';

class LabProgress {
  final Set<LabStep> done;
  LabStep lastStep;
  int? bestPost; // best post-test score (correct answers)
  int attempts;
  bool bookmarked;
  DateTime? lastOpened;

  LabProgress({Set<LabStep>? done, this.lastStep = LabStep.aim, this.bestPost, this.attempts = 0, this.bookmarked = false, this.lastOpened})
    : done = done ?? {};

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
  static const _langKey = 'aidl_lang_v1';
  final Map<String, LabProgress> _progress = {};
  String userName = 'Priya';
  String college = 'Sardar Patel Institute of Technology';
  int streak = 7;
  String selectedLanguage = 'English';
  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      selectedLanguage = _prefs!.getString(_langKey) ?? 'English';
      final raw = _prefs!.getString(_key);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        map.forEach((k, v) => _progress[k] = LabProgress.fromJson(v as Map<String, dynamic>));
      } else {
        _seedDemo();
      }
    } catch (_) {
      _seedDemo();
    }
    notifyListeners();
  }

  void setLanguage(String lang) {
    if (selectedLanguage == lang) return;
    selectedLanguage = lang;
    _prefs?.setString(_langKey, lang);
    notifyListeners();
  }

  /// Demo data so the first launch matches the proposal mock-ups.
  void _seedDemo() {
    _progress['backpropagation'] = LabProgress(
      done: LabStep.values.toSet(),
      lastStep: LabStep.references,
      bestPost: 5,
      attempts: 2,
      lastOpened: DateTime.now().subtract(const Duration(days: 2)),
    );
    _progress['cnn'] = LabProgress(
      done: {LabStep.aim, LabStep.theory, LabStep.preTest, LabStep.procedure},
      lastStep: LabStep.simulation,
      lastOpened: DateTime.now().subtract(const Duration(hours: 3)),
    );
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
    final open = _progress.entries.where((e) => !e.value.completed && e.value.lastOpened != null).toList()
      ..sort((a, b) => b.value.lastOpened!.compareTo(a.value.lastOpened!));
    if (open.isEmpty) return null;
    return experimentBySlug[open.first.key];
  }

  int get completedCount => experiments.where((e) => of(e.slug).completed).length;
  int get inProgressCount => experiments.where((e) => of(e.slug).started && !of(e.slug).completed).length;
  int get stepsDone => experiments.fold(0, (s, e) => s + of(e.slug).done.length);

  double get averageScore {
    final scored = experiments.where((e) => of(e.slug).bestPost != null).toList();
    if (scored.isEmpty) return 0;
    return scored.fold<double>(0, (s, e) => s + of(e.slug).bestPost! / e.postTest.length) / scored.length;
  }

  double pathProgress(LearningPath p) => p.slugs.fold<double>(0, (s, slug) => s + of(slug).fraction) / p.slugs.length;

  List<Achievement> get badges {
    bool path(String n) => pathProgress(learningPaths.firstWhere((p) => p.name == n)) >= 1;
    final perfect = experiments.any((e) => of(e.slug).bestPost == e.postTest.length);
    return [
      Achievement('First Steps', 'Finish your first experiment', Icons.rocket_launch_rounded, const Color(0xFFFF7043), completedCount >= 1),
      Achievement('On Fire', '7-day learning streak', Icons.local_fire_department_rounded, const Color(0xFFF4511E), streak >= 7),
      Achievement('Perfectionist', 'Score 100% on a post-test', Icons.workspace_premium_rounded, const Color(0xFFE8A317), perfect),
      Achievement(
        'Neural Ninja',
        'Complete the Neural Networks path',
        Icons.psychology_rounded,
        const Color(0xFF6A1B9A),
        path('Neural Networks'),
      ),
      Achievement('ML Master', 'Complete the ML Basics path', Icons.school_rounded, const Color(0xFFD84315), path('ML Basics')),
      Achievement(
        'Visionary',
        'Complete the Computer Vision path',
        Icons.visibility_rounded,
        const Color(0xFF1565C0),
        path('Computer Vision'),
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
        'Complete all 13 experiments',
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
