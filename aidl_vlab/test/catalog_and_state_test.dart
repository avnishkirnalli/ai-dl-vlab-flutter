import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:aidl_vlab/data/experiments.dart';
import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/data/stages.dart';
import 'package:aidl_vlab/sims/sim_registry.dart';
import 'package:aidl_vlab/state/app_state.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:aidl_vlab/widgets/quiz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('49-Experiment / 6-Stage Catalogue', () {
    test('has exactly 6 stages with expected counts [6, 9, 6, 11, 9, 8]', () {
      expect(stages.length, 6);
      expect(stages.map((s) => experimentsForStage(s.id).length).toList(), [6, 9, 6, 11, 9, 8]);
      expect(experiments.length, 49);
      expect(learningPaths.length, 6);
    });

    test('has 48 live, 1 precomputed (DL-8), and 0 comingSoon experiments', () {
      final live = experiments.where((e) => e.simStatus == SimStatus.live).toList();
      final precomputed = experiments.where((e) => e.simStatus == SimStatus.precomputed).toList();
      final comingSoon = experiments.where((e) => e.simStatus == SimStatus.comingSoon).toList();

      expect(live.length, 48);
      expect(precomputed.length, 1);
      expect(precomputed.single.code, 'DL-8');
      expect(comingSoon, isEmpty);
      expect(implementedExperiments.length, 49);

      expect(SimStatus.live.label, 'Live simulation');
      expect(SimStatus.precomputed.label, 'Precomputed demonstration');
      expect(SimStatus.comingSoon.label, 'Coming Soon');
    });

    test('preserves DL-1..DL-9 titles', () {
      expect(experimentByCode['DL-1']!.title, 'Activation Function Explorer');
      expect(experimentByCode['DL-2']!.title, 'Neural Network Training and Backpropagation');
      expect(experimentByCode['DL-3']!.title, 'Optimizers and Learning Rate Comparison');
      expect(experimentByCode['DL-4']!.title, 'Overfitting and Regularization');
      expect(experimentByCode['DL-5']!.title, 'CNN Feature Map Visualization');
      expect(experimentByCode['DL-6']!.title, 'Attention Mechanism Visualizer');
      expect(experimentByCode['DL-7']!.title, 'CNN Image Classification');
      expect(experimentByCode['DL-8']!.title, 'Inception-ResNet Feature Visualization');
      expect(experimentByCode['DL-9']!.title, 'Transformer Attention Mechanism Visualizer');
    });

    test('contains unique IDs, codes, slugs and zero legacy slugs', () {
      expect(experiments.map((e) => e.id).toSet().length, 49);
      expect(experiments.map((e) => e.code).toSet().length, 49);
      expect(experiments.map((e) => e.slug).toSet().length, 49);

      const legacySlugs = {
        'linear-regression',
        'logistic-regression',
        'knn',
        'svm',
        'random-forest',
        'kmeans',
        'ocr',
        'yolo',
        'posenet',
        'backpropagation',
        'cnn',
        'inception-resnet',
        'autoencoders',
      };
      for (final slug in legacySlugs) {
        expect(experimentBySlug.containsKey(slug), isFalse, reason: 'Legacy slug $slug must not exist');
      }
    });

    test('every experiment has non-empty aim, outcomes, valid level, and non-dummy glossary', () {
      const validLevels = {'Beginner', 'Intermediate', 'Advanced'};
      for (final exp in experiments) {
        expect(exp.aim.trim(), isNotEmpty, reason: '${exp.code} aim empty');
        expect(exp.outcomes.length, greaterThanOrEqualTo(3), reason: '${exp.code} outcomes');
        expect(exp.minutes, greaterThan(0), reason: '${exp.code} minutes');
        expect(validLevels.contains(exp.level), isTrue, reason: '${exp.code} level');
        expect(exp.glossary.length, 4, reason: '${exp.code} glossary length');
        expect(exp.keyTerms.length, 4);
        for (final g in exp.glossary) {
          expect(g.term.trim(), isNotEmpty);
          expect(g.definition.trim(), isNotEmpty);
          expect(g.definition.toLowerCase(), isNot(contains('dummy')));
        }
      }
    });

    test('prerequisites <-> unlocks form a valid bidirectional acyclic DAG', () {
      for (final a in experiments) {
        for (final prereq in a.prerequisites) {
          expect(prereq, isNot(a.code), reason: 'Self-loop in ${a.code}');
          final b = experimentByCode[prereq];
          expect(b, isNotNull, reason: 'Unknown prereq $prereq in ${a.code}');
          expect(b!.unlocks, contains(a.code), reason: '${b.code}.unlocks missing ${a.code}');
        }
        for (final unlock in a.unlocks) {
          expect(unlock, isNot(a.code), reason: 'Self-loop in ${a.code}');
          final b = experimentByCode[unlock];
          expect(b, isNotNull, reason: 'Unknown unlock $unlock in ${a.code}');
          expect(b!.prerequisites, contains(a.code), reason: '${b.code}.prerequisites missing ${a.code}');
        }
      }

      // Kahn topological sort must visit all 47 nodes.
      final inDegree = <String, int>{
        for (final e in experiments) e.code: e.prerequisites.length,
      };
      final queue = Queue<String>.from([
        for (final e in experiments)
          if (inDegree[e.code] == 0) e.code,
      ]);
      final visited = <String>[];
      while (queue.isNotEmpty) {
        final cur = queue.removeFirst();
        visited.add(cur);
        for (final next in experimentByCode[cur]!.unlocks) {
          inDegree[next] = inDegree[next]! - 1;
          if (inDegree[next] == 0) queue.add(next);
        }
      }
      expect(visited.length, 49, reason: 'DAG contains a cycle');
    });

    testWidgets('buildSimulation renders cleanly for all 49 experiments', (tester) async {
      for (final exp in experiments) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: SingleChildScrollView(child: buildSimulation(exp)),
            ),
          ),
        );
        if (!exp.hasSimulation) {
          expect(find.text(exp.title), findsOneWidget);
        }
        expect(tester.takeException(), isNull, reason: 'Exception in ${exp.code}');
      }
    });
  });

  group('AppState invariants', () {
    test('handles orphaned legacy slugs in SharedPreferences and empty postTest safely', () async {
      SharedPreferences.setMockInitialValues({
        'aidl_progress_v1': jsonEncode({
          'legacy-cnn': {
            'done': [0, 1],
            'last': 2,
            'best': 5,
            'attempts': 1,
            'bm': false,
            'opened': DateTime.now().toIso8601String(),
          },
          experimentByCode['MA-2']!.slug: {
            'done': [0, 1, 2, 3, 4, 5, 6],
            'last': 6,
            'best': 3,
            'attempts': 1,
            'bm': true,
            'opened': DateTime.now().toIso8601String(),
          },
        }),
      });
      final state = AppState();
      await state.load();

      expect(state.continueExperiment, isNull);
      expect(state.averageScore.isNaN, isFalse);
      expect(state.averageScore, closeTo(0.3, 1e-9));
      expect(state.completedCount, 1);
      expect(state.stageCompletedCount(StageId.ma), 1);
      expect(state.stageProgress(StageId.ma), greaterThan(0));
      expect(state.pathProgress(const LearningPath('Empty', 'Beginner', '', Icons.abc, [], Colors.red)), 0);

      final badges = state.badges;
      expect(badges.length, 8);
      expect(badges.last.description, 'Complete all 49 experiments');
      expect(badges.first.earned, isTrue);

      state.resetAll();
      expect(state.completedCount, 0);
      expect(state.stepsDone, 0);
    });

    test('AppState.load clears partial _progress on corrupt JSON and falls back to clean demo seed', () async {
      // Partially valid entry followed by malformed entry inside JSON map
      SharedPreferences.setMockInitialValues({
        'aidl_progress_v1': jsonEncode({
          experimentByCode['ML-1']!.slug: {
            'done': [0, 1, 2],
            'last': 2,
            'best': 2,
            'attempts': 1,
            'bm': true,
          },
          experimentByCode['DL-1']!.slug: 'corrupt-entry',
        }),
      });
      final state = AppState();
      await state.load();

      // Partial ML-1 entry must be cleared, not retained alongside _seedDemo().
      expect(state.of(experimentByCode['ML-1']!.slug).started, isFalse);
      expect(state.of(experimentByCode['ML-1']!.slug).bookmarked, isFalse);
      expect(state.completedCount, 1); // MA-1 from _seedDemo()
      expect(state.continueExperiment?.code, 'DL-5'); // DL-5 from _seedDemo()
    });

    testWidgets('QuizView.didUpdateWidget resets state when questions change', (tester) async {
      const q1 = [Question('First bank question?', ['Opt A', 'Opt B'], 0, 'Because A')];
      const q2 = [Question('Second bank question?', ['Opt X', 'Opt Y'], 1, 'Because Y')];

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: QuizView(
              questions: q1,
              title: 'Pre-test',
              graded: false,
              onFinished: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('First bank question?'), findsOneWidget);

      await tester.tap(find.text('Opt A'));
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pump();
      expect(find.text('Because A'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: QuizView(
              questions: q2,
              title: 'Pre-test',
              graded: false,
              onFinished: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Second bank question?'), findsOneWidget);
      expect(find.text('Because A'), findsNothing);
      expect(find.text('1/1'), findsOneWidget);
    });

    test('bundled 15 TFLite models and key data JSONs exist with valid headers', () {
      const models = [
        'assets/models/dl5/dl5_ae_b2_dae.tflite',
        'assets/models/dl5/dl5_ae_b2_linear.tflite',
        'assets/models/dl5/dl5_ae_b2_relu.tflite',
        'assets/models/dl5/dl5_ae_b8_dae.tflite',
        'assets/models/dl5/dl5_ae_b8_linear.tflite',
        'assets/models/dl5/dl5_ae_b8_relu.tflite',
        'assets/models/dl5/dl5_ae_b32_dae.tflite',
        'assets/models/dl5/dl5_ae_b32_linear.tflite',
        'assets/models/dl5/dl5_ae_b32_relu.tflite',
        'assets/models/dl6/dl6_mobilenetv2_fp16.tflite',
        'assets/models/dl7/dl7_digit_c1.tflite',
        'assets/models/dl7/dl7_digit_c2.tflite',
        'assets/models/dl7/dl7_digit_c3.tflite',
        'assets/models/dl7/dl7_shape_c2.tflite',
        'assets/models/dl9/dl9_tiny_mlm_fp16.tflite',
      ];
      for (final path in models) {
        final bytes = File(path).readAsBytesSync();
        expect(String.fromCharCodes(bytes.sublist(4, 8)), 'TFL3', reason: 'Invalid TFLite header in $path');
      }
      for (final jsonPath in const [
        'assets/data/dl5/dl5_demo_samples.json',
        'assets/data/dl6/dl6_imagenet_labels.json',
        'assets/data/dl8/dl8_samples.json',
        'assets/data/dl9/dl9_examples.json',
        'assets/data/dl9/dl9_vocab.json',
      ]) {
        final raw = File(jsonPath).readAsStringSync();
        expect(jsonDecode(raw), isNotNull);
      }
    });
  });
}
