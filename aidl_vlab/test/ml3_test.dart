import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_3_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_3_k_means_clustering.dart';
import 'package:aidl_vlab/experiments/ml/ml_3_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-3 K-Means math parity', () {
    test('generates deterministic blobs, unequal groups, and two moons', () {
      final blobs = makeMl3Points();
      expect(blobs, hasLength(132));
      expect(
        blobs.map((point) => point.x),
        makeMl3Points().map((point) => point.x),
      );
      expect(makeMl3Points(seed: 807).first.x, isNot(blobs.first.x));
      expect(
        makeMl3Points(random: () => 0.5).map((point) => point.y),
        makeMl3Points(random: () => 0.5).map((point) => point.y),
      );

      final unequal = makeMl3Points(kind: Ml3DatasetKind.unequal);
      expect(unequal, hasLength(132));
      final moons = makeMl3Points(kind: Ml3DatasetKind.moons);
      expect(moons, hasLength(140));
      expect(moons.last.id, 139);
    });

    test('assigns to nearest centroid and updates cluster means', () {
      const points = [
        Ml3Point(id: 0, x: 0, y: 0),
        Ml3Point(id: 1, x: 0, y: 2),
        Ml3Point(id: 2, x: 10, y: 0),
        Ml3Point(id: 3, x: 10, y: 2),
      ];
      const centroids = [Ml3Centroid(x: 0, y: 0), Ml3Centroid(x: 10, y: 0)];
      final assignments = assignMl3Points(points, centroids);
      expect(assignments, [0, 0, 1, 1]);
      expect(calculateMl3Inertia(points, centroids, assignments), 8);

      final updated = updateMl3Centroids(points, centroids, assignments);
      expect(updated.map((centroid) => (centroid.x, centroid.y)), [
        (0.0, 1.0),
        (10.0, 1.0),
      ]);

      const withEmpty = [...centroids, Ml3Centroid(x: 5, y: 8)];
      final kept = updateMl3Centroids(points, withEmpty, [0, 0, 1, 1]);
      expect(kept[2], withEmpty[2]);
      expect(
        assignMl3Points(
          const [Ml3Point(id: 4, x: 5, y: 0)],
          const [Ml3Centroid(x: 0, y: 0), Ml3Centroid(x: 10, y: 0)],
        ),
        [0],
      );
    });

    test(
      'initialization and Lloyd iterations are deterministic and bounded',
      () {
        final points = makeMl3Points();
        for (final initialization in Ml3Initialization.values) {
          final first = runMl3KMeans(points, 3, initialization);
          final second = runMl3KMeans(points, 3, initialization);
          expect(first, hasLength(greaterThanOrEqualTo(2)));
          expect(first, hasLength(lessThanOrEqualTo(26)));
          expect(
            first.map((snapshot) => snapshot.inertia),
            second.map((snapshot) => snapshot.inertia),
          );
          for (var index = 1; index < first.length; index++) {
            expect(
              first[index].inertia,
              lessThanOrEqualTo(first[index - 1].inertia + 1e-10),
            );
          }
          expect(
            first.last.assignments,
            assignMl3Points(points, first.last.centroids),
          );
        }

        expect(
          runMl3KMeans(
            points,
            3,
            Ml3Initialization.random,
            maximumIterations: 0,
          ),
          hasLength(1),
        );
        expect(
          () => runMl3KMeans(const [], 1, Ml3Initialization.random),
          throwsArgumentError,
        );
        expect(
          () => initializeMl3Centroids(
            points,
            points.length + 1,
            Ml3Initialization.random,
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'silhouette and elbow diagnostics cover degenerate and normal cases',
      () {
        const points = [
          Ml3Point(id: 0, x: 0, y: 0),
          Ml3Point(id: 1, x: 0, y: 1),
          Ml3Point(id: 2, x: 10, y: 0),
          Ml3Point(id: 3, x: 10, y: 1),
        ];
        const centroids = [
          Ml3Centroid(x: 0, y: 0.5),
          Ml3Centroid(x: 10, y: 0.5),
        ];
        const snapshot = Ml3Snapshot(
          centroids: centroids,
          assignments: [0, 0, 1, 1],
          inertia: 2,
        );
        final between = (10 + math.sqrt(101)) / 2;
        final expected = (between - 1) / between;
        expect(
          calculateMl3Silhouette(points, snapshot),
          closeTo(expected, 1e-10),
        );

        const oneCluster = Ml3Snapshot(
          centroids: [Ml3Centroid(x: 5, y: 0.5)],
          assignments: [0, 0, 0, 0],
          inertia: 102,
        );
        expect(calculateMl3Silhouette(points, oneCluster), 0);

        final elbow = calculateMl3ElbowInertias(
          makeMl3Points(),
          Ml3Initialization.kMeansPlusPlus,
        );
        expect(elbow, hasLength(8));
        expect(elbow.every((value) => value.isFinite && value >= 0), isTrue);
      },
    );
  });

  group('ML-3 experiment curriculum and wiring', () {
    test('has live K-Means simulation and complete lab content', () {
      expect(ml3Experiment.id, 24);
      expect(ml3Experiment.code, 'ML-3');
      expect(ml3Experiment.stage, StageId.ml);
      expect(ml3Experiment.slug, 'ml-3-k-means-clustering');
      expect(ml3Experiment.title, 'K-Means Clustering');
      expect(ml3Experiment.simStatus, SimStatus.live);
      expect(ml3Experiment.simulationBuilder, isNotNull);
      expect(ml3Experiment.theory, hasLength(4));
      expect(ml3Experiment.procedure, hasLength(5));
      expect(ml3Experiment.preTest, hasLength(5));
      expect(ml3Experiment.postTest, hasLength(10));
      expect(ml3Experiment.references, hasLength(3));
      expect(ml3Experiment.glossary.map((term) => term.term), [
        'Principal Component',
        'Explained Variance Ratio',
        'Scree Plot',
        'Orthogonal Projection',
      ]);
      for (final question in [
        ...ml3Experiment.preTest,
        ...ml3Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-3 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and interacts at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(child: Ml3Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('K-Means Clustering'), findsOneWidget);
          expect(find.text('Assignments and centroids'), findsOneWidget);
          expect(find.text('Inertia over iterations'), findsOneWidget);
          expect(find.text('Elbow analysis'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final step = find.text('Step algorithm');
          await tester.ensureVisible(step);
          await tester.tap(step);
          await tester.pumpAndSettle();
          expect(find.textContaining('Iteration 1 /'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final run = find.text('Run to convergence');
          await tester.ensureVisible(run);
          await tester.tap(run);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final reset = find.text('Reset initialization');
          await tester.ensureVisible(reset);
          await tester.tap(reset);
          await tester.pumpAndSettle();
          expect(find.textContaining('Iteration 0 /'), findsOneWidget);

          final kSlider = find.descendant(
            of: find.byType(SimSlider).first,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(kSlider);
          final sliderRect = tester.getRect(kSlider);
          await tester.tapAt(
            Offset(sliderRect.right - 8, sliderRect.center.dy),
          );
          await tester.pumpAndSettle();
          expect(find.text('Number of clusters: 6'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final randomInit = find.text('Random data points');
          await tester.ensureVisible(randomInit);
          await tester.tap(randomInit);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
