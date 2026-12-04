import 'dart:convert';
import 'dart:io';

import 'package:aidl_vlab/data/experiments.dart';
import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/data/stages.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Directory _resolveProjectRoot() {
  final cwd = Directory.current;
  if (File('${cwd.path}/pubspec.yaml').existsSync()) {
    return cwd;
  }
  final sub = Directory('${cwd.path}/aidl_vlab');
  if (File('${sub.path}/pubspec.yaml').existsSync()) {
    return sub;
  }
  return cwd;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const expectedStageCounts = <StageId, (String prefix, int count)>{
    StageId.ma: ('MA', 6),
    StageId.st: ('ST', 9),
    StageId.sc: ('SC', 6),
    StageId.ml: ('ML', 11),
    StageId.dl: ('DL', 7),
    StageId.ai: ('AI', 8),
  };

  const implementedCodes = <String>{
    'MA-1',
    'MA-2',
    'MA-3',
    'MA-4',
    'MA-5',
    'ST-1',
    'ST-2',
    'ST-3',
    'ST-4',
    'ST-5',
    'ST-6',
    'ST-7',
    'ST-8',
    'SC-2',
    'SC-4',
    'DL-1',
    'DL-2',
    'DL-3',
    'DL-4',
    'DL-5',
    'DL-6',
    'DL-7',
  };

  const legacySlugs = <String>[
    'linear-regression',
    'logistic-regression',
    'knn',
    'svm',
    'random-forest',
    'kmeans',
    'ocr',
    'yolo',
    'posenet',
  ];

  const legacySimFiles = <String>[
    'lib/sims/linear_regression_sim.dart',
    'lib/sims/logistic_regression_sim.dart',
    'lib/sims/knn_sim.dart',
    'lib/sims/svm_sim.dart',
    'lib/sims/random_forest_sim.dart',
    'lib/sims/kmeans_sim.dart',
    'lib/sims/ocr_sim.dart',
    'lib/sims/yolo_sim.dart',
    'lib/sims/posenet_sim.dart',
    'lib/sims/digits.dart',
  ];

  const tfliteModels = <String>[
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

  const dl8Ids = <String>[
    'img01',
    'img02',
    'img03',
    'img04',
    'img06',
    'img07',
    'img08',
    'img09',
    'img12',
    'img15',
    'img16',
    'img19',
  ];

  const dl8Layers = <String>['activation_4', 'block17_10_ac', 'block8_5_ac'];

  final allDataAssets = <String>[
    'assets/data/dl5/dl5_demo_samples.json',
    'assets/data/dl6/dl6_imagenet_labels.json',
    for (var i = 1; i <= 20; i++)
      'assets/data/dl6/dl6_samples/${i.toString().padLeft(2, '0')}.jpg',
    'assets/data/dl8/dl8_samples.json',
    for (final id in dl8Ids) 'assets/data/dl8/dl8_images/$id.jpg',
    for (final id in dl8Ids)
      for (final layer in dl8Layers)
        'assets/data/dl8/dl8_fmaps/${id}_$layer.png',
    'assets/data/dl9/dl9_examples.json',
    'assets/data/dl9/dl9_vocab.json',
  ];

  group('Tier 1 — 6-Stage, 47-Experiment Catalogue & Honesty Labels', () {
    test('contains all 6 stages and exactly 47 unique experiments', () {
      expect(stages.length, 6);
      expect(stages.map((s) => s.id).toSet(), StageId.values.toSet());
      expect(experiments.length, 47);

      final codes = experiments.map((e) => e.code).toSet();
      final slugs = experiments.map((e) => e.slug).toSet();
      expect(codes.length, 47);
      expect(slugs.length, 47);

      for (final entry in expectedStageCounts.entries) {
        final stageId = entry.key;
        final (prefix, expectedCount) = entry.value;
        final inStage = experiments.where((e) => e.stage == stageId).toList();
        expect(
          inStage.length,
          expectedCount,
          reason: 'Stage $prefix should have $expectedCount labs',
        );
        for (var i = 1; i <= expectedCount; i++) {
          expect(
            inStage.any((e) => e.code == '$prefix-$i'),
            isTrue,
            reason: 'Missing code $prefix-$i in stage $prefix',
          );
        }
      }
    });

    test(
      'assigns exact simulation honesty statuses across all 47 experiments',
      () {
        final live = experiments
            .where((e) => e.simStatus == SimStatus.live)
            .toList();
        final precomputed = experiments
            .where((e) => e.simStatus == SimStatus.precomputed)
            .toList();
        final comingSoon = experiments
            .where((e) => e.simStatus == SimStatus.comingSoon)
            .toList();

        expect(live.length, 21);
        expect(precomputed.length, 1);
        expect(comingSoon.length, 25);

        expect(precomputed.single.code, 'DL-6');
        expect(precomputed.single.simStatus.label, 'Precomputed demonstration');

        for (final exp in live) {
          expect(
            implementedCodes.contains(exp.code),
            isTrue,
            reason: '${exp.code} should be in implemented set',
          );
          expect(exp.simStatus.label, 'Live simulation');
        }
        for (final exp in comingSoon) {
          expect(
            implementedCodes.contains(exp.code),
            isFalse,
            reason: '${exp.code} should not be Coming Soon',
          );
          expect(exp.simStatus.label, 'Coming Soon');
        }
      },
    );

    test('fixes DL-5 / DL-6 title swap and maps Stage 3 & Stage 5 DL titles accurately', () {
      final byCode = {for (final e in experiments) e.code: e};
      expect(byCode['SC-2']!.title.toLowerCase(), contains('activation'));
      expect(byCode['SC-4']!.title.toLowerCase(), contains('neural network'));
      expect(byCode['DL-1']!.title.toLowerCase(), contains('optimizer'));
      expect(byCode['DL-2']!.title.toLowerCase(), contains('overfitting'));
      expect(byCode['DL-3']!.title.toLowerCase(), contains('autoencoder'));
      expect(
        byCode['DL-4']!.title.toLowerCase(),
        anyOf(contains('mobilenet'), contains('feature map')),
      );
      expect(
        byCode['DL-5']!.title.toLowerCase(),
        contains('cnn image classification'),
      );
      expect(byCode['DL-6']!.title.toLowerCase(), contains('inception-resnet'));
      expect(byCode['DL-7']!.title.toLowerCase(), contains('transformer'));
    });

    test('prerequisites and unlocks form a valid bidirectional acyclic DAG across all 47 labs', () {
      final byCode = {for (final e in experiments) e.code: e};

      for (final exp in experiments) {
        for (final prereq in exp.prerequisites) {
          expect(
            byCode.containsKey(prereq),
            isTrue,
            reason: '${exp.code} has unknown prereq $prereq',
          );
          expect(
            byCode[prereq]!.unlocks,
            contains(exp.code),
            reason: 'Missing bidirectional unlock: $prereq -> ${exp.code}',
          );
        }
        for (final next in exp.unlocks) {
          expect(
            byCode.containsKey(next),
            isTrue,
            reason: '${exp.code} has unknown unlock $next',
          );
          expect(
            byCode[next]!.prerequisites,
            contains(exp.code),
            reason: 'Missing bidirectional prereq: $next <- ${exp.code}',
          );
        }
      }

      // Cycle detection via 3-color DFS (0=unvisited, 1=visiting, 2=done)
      final state = <String, int>{};
      void dfs(String code) {
        state[code] = 1;
        for (final next in byCode[code]!.unlocks) {
          expect(
            state[next],
            isNot(1),
            reason: 'Cycle detected involving $code -> $next',
          );
          if ((state[next] ?? 0) == 0) dfs(next);
        }
        state[code] = 2;
      }

      for (final exp in experiments) {
        if ((state[exp.code] ?? 0) == 0) dfs(exp.code);
      }
    });

    test('all 25 Coming Soon labs have non-empty overview, objectives, level, stage, and graph metadata', () {
      final comingSoon = experiments
          .where((e) => e.simStatus == SimStatus.comingSoon)
          .toList();
      expect(comingSoon.length, 25);

      for (final exp in comingSoon) {
        expect(
          exp.title.trim(),
          isNotEmpty,
          reason: '${exp.code} missing title',
        );
        expect(
          exp.tagline.trim(),
          isNotEmpty,
          reason: '${exp.code} missing tagline',
        );
        expect(
          exp.level,
          anyOf('Beginner', 'Intermediate', 'Advanced'),
          reason: '${exp.code} invalid level',
        );
        expect(
          exp.aim.trim(),
          isNotEmpty,
          reason: '${exp.code} missing overview/aim',
        );
        expect(
          exp.outcomes,
          isNotEmpty,
          reason: '${exp.code} missing objectives/outcomes',
        );
        expect(
          exp.prerequisites.isNotEmpty || exp.unlocks.isNotEmpty,
          isTrue,
          reason: '${exp.code} isolated from curriculum prerequisites/unlocks',
        );
      }
    });
  });

  group('Tier 1 — Rich Academic Content (22 Implemented Labs)', () {
    final implemented = experiments
        .where((e) => e.simStatus != SimStatus.comingSoon)
        .toList();

    test('all 22 implemented labs have non-boilerplate theory with formulas, real glossary, procedure, and references', () {
      expect(implemented.length, 22);

      for (final exp in implemented) {
        expect(exp.aim.trim(), isNotEmpty, reason: '${exp.code} aim empty');
        expect(
          exp.outcomes.length,
          greaterThanOrEqualTo(2),
          reason: '${exp.code} needs >=2 outcomes',
        );

        // Theory & at least one mathematical equation across sections
        expect(exp.theory, isNotEmpty, reason: '${exp.code} theory empty');
        final hasEquation = exp.theory.any(
          (s) => (s.equation ?? '').trim().isNotEmpty,
        );
        expect(
          hasEquation,
          isTrue,
          reason: '${exp.code} must include at least one formula/equation',
        );
        for (final sec in exp.theory) {
          expect(sec.heading.trim(), isNotEmpty);
          expect(
            sec.body.trim().length,
            greaterThanOrEqualTo(30),
            reason: '${exp.code} theory section too short',
          );
          expect(sec.heading, isNot('Concept preview'));
          expect(
            sec.body,
            isNot(
              contains('will be added when this experiment is implemented'),
            ),
          );
        }

        // Glossary (real definitions, zero dummy text)
        expect(exp.glossary, isNotEmpty, reason: '${exp.code} glossary empty');
        for (final g in exp.glossary) {
          expect(g.term.trim(), isNotEmpty);
          expect(g.definition.trim(), isNotEmpty);
          expect(
            g.definition,
            isNot(contains('Dummy text')),
            reason: '${exp.code} has dummy glossary text',
          );
        }
        expect(exp.keyTerms, exp.glossary.map((g) => g.term).toList());

        // Procedure & References
        expect(
          exp.procedure.length,
          greaterThanOrEqualTo(3),
          reason: '${exp.code} needs >=3 procedure steps',
        );
        for (final step in exp.procedure) {
          expect(step.action.trim(), isNotEmpty);
          expect(step.expected.trim(), isNotEmpty);
        }
        expect(
          exp.references,
          isNotEmpty,
          reason: '${exp.code} references empty',
        );
        for (final ref in exp.references) {
          expect(ref.title.trim(), isNotEmpty);
          expect(ref.source.trim(), isNotEmpty);
        }
      }
    });

    test('all 22 implemented labs have 5 pre-test + 10 post-test MCQs with valid answers and explanations', () {
      expect(implemented.length, 22);
      for (final exp in implemented) {
        expect(
          exp.preTest.length,
          5,
          reason: '${exp.code} must have 5 pre-test MCQs',
        );
        expect(
          exp.postTest.length,
          10,
          reason: '${exp.code} must have 10 post-test MCQs',
        );

        for (final (idx, q) in [...exp.preTest, ...exp.postTest].indexed) {
          expect(
            q.text.trim(),
            isNotEmpty,
            reason: '${exp.code} Q#$idx empty text',
          );
          expect(
            q.options.length,
            greaterThanOrEqualTo(2),
            reason: '${exp.code} Q#$idx <2 options',
          );
          expect(
            q.answer,
            inInclusiveRange(0, q.options.length - 1),
            reason: '${exp.code} Q#$idx bad answer index',
          );
          expect(
            q.explanation.trim(),
            isNotEmpty,
            reason: '${exp.code} Q#$idx missing explanation',
          );
        }
      }
    });
  });

  group('Tier 1 — Legacy Deletion Verification', () {
    test('none of the 9 legacy slugs exist in active catalogue', () {
      for (final slug in legacySlugs) {
        expect(
          experimentBySlug.containsKey(slug),
          isFalse,
          reason: 'Legacy slug "$slug" still in experimentBySlug',
        );
        expect(
          experiments.any((e) => e.slug == slug),
          isFalse,
          reason: 'Legacy slug "$slug" still in experiments',
        );
      }
    });

    test('all 9 legacy simulation Dart files, digits.dart, and 9 legacy golden PNGs are deleted', () {
      final root = _resolveProjectRoot();
      for (final relPath in legacySimFiles) {
        expect(
          File('${root.path}/$relPath').existsSync(),
          isFalse,
          reason: 'Legacy file still exists on disk: $relPath',
        );
      }
      for (final slug in legacySlugs) {
        final goldenPath = 'test/goldens/sim_$slug.png';
        expect(
          File('${root.path}/$goldenPath').existsSync(),
          isFalse,
          reason: 'Legacy golden still exists on disk: $goldenPath',
        );
      }
    });
  });

  group(
    'Tier 1 — Bundled 15 .tflite Models, 73 Data Assets & Android noCompress',
    () {
      test('android/app/build.gradle.kts configures noCompress for tflite', () {
        final root = _resolveProjectRoot();
        final gradleFile = File('${root.path}/android/app/build.gradle.kts');
        expect(gradleFile.existsSync(), isTrue);
        final text = gradleFile.readAsStringSync();
        expect(text, contains('noCompress'));
        expect(text, contains('tflite'));
      });

      test('pubspec.yaml declares tflite_flutter, image, and all leaf asset directories', () {
        final root = _resolveProjectRoot();
        final pubspecText = File('${root.path}/pubspec.yaml')
            .readAsStringSync();

        expect(pubspecText, contains('tflite_flutter'));
        expect(pubspecText, contains('image:'));

        const requiredAssetDirs = <String>[
          'assets/models/dl5/',
          'assets/models/dl6/',
          'assets/models/dl7/',
          'assets/models/dl9/',
          'assets/data/dl5/',
          'assets/data/dl6/',
          'assets/data/dl6/dl6_samples/',
          'assets/data/dl8/',
          'assets/data/dl8/dl8_images/',
          'assets/data/dl8/dl8_fmaps/',
          'assets/data/dl9/',
        ];
        for (final dir in requiredAssetDirs) {
          expect(
            pubspecText,
            contains(dir),
            reason: 'pubspec.yaml missing leaf asset directory $dir',
          );
        }
      });

      test('all 15 .tflite models exist, load via rootBundle, and have valid TFL3 FlatBuffer magic', () async {
        final root = _resolveProjectRoot();
        expect(tfliteModels.length, 15);

        for (final assetPath in tfliteModels) {
          final diskFile = File('${root.path}/$assetPath');
          expect(
            diskFile.existsSync(),
            isTrue,
            reason: 'Missing model on disk: $assetPath',
          );
          expect(
            diskFile.lengthSync(),
            greaterThan(1024),
            reason: 'Model unexpectedly tiny: $assetPath',
          );

          final bytes = await rootBundle.load(assetPath);
          final list = bytes.buffer.asUint8List(
            bytes.offsetInBytes,
            bytes.lengthInBytes,
          );
          expect(list.length, greaterThan(1024));
          // FlatBuffer identifier 'TFL3' sits at bytes 4..8
          final magic = String.fromCharCodes(list.sublist(4, 8));
          expect(
            magic,
            'TFL3',
            reason: 'Invalid TFLite FlatBuffer magic in $assetPath',
          );
        }
      });

      test('all 73 assets/data files exist, load via rootBundle, and JSON schemas parse cleanly', () async {
        final root = _resolveProjectRoot();
        expect(allDataAssets.length, 73);

        for (final assetPath in allDataAssets) {
          final diskFile = File('${root.path}/$assetPath');
          expect(
            diskFile.existsSync(),
            isTrue,
            reason: 'Missing data asset on disk: $assetPath',
          );
          expect(
            diskFile.lengthSync(),
            greaterThan(0),
            reason: 'Empty data asset: $assetPath',
          );

          final data = await rootBundle.load(assetPath);
          expect(
            data.lengthInBytes,
            greaterThan(0),
            reason: 'Failed rootBundle.load for $assetPath',
          );
        }

        // Validate JSON schemas
        final dl5Json = jsonDecode(
          await rootBundle.loadString('assets/data/dl5/dl5_demo_samples.json'),
        ) as Map<String, dynamic>;
        final dl5Samples = dl5Json['samples'] as List<dynamic>;
        expect(dl5Samples.length, 14);
        expect(
          dl5Samples.where((s) => (s as Map)['kind'] == 'digit').length,
          10,
        );
        expect(
          dl5Samples.where((s) => (s as Map)['kind'] == 'unusual').length,
          4,
        );

        final dl6Labels = jsonDecode(
          await rootBundle.loadString(
            'assets/data/dl6/dl6_imagenet_labels.json',
          ),
        ) as List<dynamic>;
        expect(dl6Labels.length, 1000);

        final dl8Json = jsonDecode(
          await rootBundle.loadString('assets/data/dl8/dl8_samples.json'),
        ) as Map<String, dynamic>;
        expect(dl8Json['precomputed'], isTrue);
        expect((dl8Json['images'] as List<dynamic>).length, 12);
        expect((dl8Json['layers'] as List<dynamic>).length, 3);

        final dl9Vocab = jsonDecode(
          await rootBundle.loadString('assets/data/dl9/dl9_vocab.json'),
        ) as Map<String, dynamic>;
        expect((dl9Vocab['tokens'] as List<dynamic>).length, 56);
        expect(dl9Vocab['max_len'], 12);
        expect(dl9Vocab['mask_id'], 1);

        final dl9Examples = jsonDecode(
          await rootBundle.loadString('assets/data/dl9/dl9_examples.json'),
        ) as Map<String, dynamic>;
        expect((dl9Examples['examples'] as List<dynamic>).length, 12);
      });
    },
  );
}
