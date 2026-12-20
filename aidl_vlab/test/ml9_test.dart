import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_9_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_9_sim.dart';
import 'package:aidl_vlab/experiments/ml/ml_9_support_vector_machines_and_kernel_methods.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-9 SVM math parity', () {
    test(
      'generates stable datasets and class-stratified train/test splits',
      () {
        for (final dataset in Ml9Dataset.values) {
          final points = makeMl9Dataset(kind: dataset);
          expect(points, hasLength(90));
          expect(points.where((point) => point.label == 0), hasLength(45));
          expect(points.where((point) => point.label == 1), hasLength(45));
          expect(
            points.map((point) => point.x),
            makeMl9Dataset(kind: dataset).map((point) => point.x),
          );
          final split = splitMl9Data(points);
          expect(split.train, hasLength(68));
          expect(split.test, hasLength(22));
          expect(split.train.where((point) => point.label == 0), hasLength(34));
          expect(split.train.where((point) => point.label == 1), hasLength(34));
          expect(split.test.where((point) => point.label == 0), hasLength(11));
          expect(split.test.where((point) => point.label == 1), hasLength(11));
        }
        expect(
          makeMl9Dataset(seed: 121).first.x,
          isNot(makeMl9Dataset().first.x),
        );
        expect(() => makeMl9Dataset(samplesPerClass: 0), throwsArgumentError);
      },
    );

    test('calculates linear, polynomial, and RBF kernels', () {
      const first = Ml9Point(id: 0, x: 1, y: 2, label: 0);
      const second = Ml9Point(id: 1, x: 3, y: 4, label: 1);
      expect(calculateMl9Kernel(first, second, Ml9Kernel.linear, 0.7), 11);
      expect(
        calculateMl9Kernel(first, second, Ml9Kernel.polynomial, 0.5),
        42.25,
      );
      expect(calculateMl9Kernel(first, first, Ml9Kernel.rbf, 0.7), 1);
      expect(
        calculateMl9Kernel(first, second, Ml9Kernel.rbf, 0.7),
        closeTo(math.exp(-5.6), 1e-12),
      );
    });

    test(
      'fits a bounded soft-margin model with support-vector predictions',
      () {
        const training = [
          Ml9Point(id: 0, x: -2, y: 0, label: 0),
          Ml9Point(id: 1, x: -1, y: -1, label: 0),
          Ml9Point(id: 2, x: -1, y: 1, label: 0),
          Ml9Point(id: 3, x: 1, y: 0, label: 1),
          Ml9Point(id: 4, x: 2, y: -1, label: 1),
          Ml9Point(id: 5, x: 2, y: 1, label: 1),
        ];
        for (final kernel in Ml9Kernel.values) {
          final model = trainMl9Svm(
            training: training,
            kernel: kernel,
            penalty: 2,
            gamma: 0.7,
            maximumSweeps: 20,
          );
          expect(model.alphas, hasLength(training.length));
          expect(
            model.alphas.every(
              (alpha) => alpha >= -1e-10 && alpha <= 2 + 1e-10,
            ),
            isTrue,
          );
          expect(model.bias.isFinite, isTrue);
          expect(supportMl9Ids(model), isNotEmpty);
          expect(
            accuracyMl9(model, training, kernel, 0.7),
            inInclusiveRange(0, 1),
          );
        }
        expect(
          () => trainMl9Svm(
            training: training,
            kernel: Ml9Kernel.linear,
            penalty: 0,
            gamma: 0.7,
          ),
          throwsArgumentError,
        );
        final emptyModel = trainMl9Svm(
          training: const [],
          kernel: Ml9Kernel.linear,
          penalty: 1,
          gamma: 0.7,
          maximumSweeps: 1,
          requiredStablePasses: 1,
        );
        expect(emptyModel.alphas, isEmpty);
      },
    );

    test('builds decision grids, margins, and draggable point updates', () {
      const model = Ml9Model(
        alphas: [0.5, 0.5],
        bias: 0,
        training: [
          Ml9Point(id: 0, x: -1, y: 0, label: 0),
          Ml9Point(id: 1, x: 1, y: 0, label: 1),
        ],
      );
      final surface = calculateMl9DecisionSurface(
        model: model,
        kernel: Ml9Kernel.linear,
        gamma: 0.7,
        columns: 8,
        rows: 6,
      );
      expect(surface.cells, hasLength(48));
      expect(surface.contours, isNotEmpty);
      expect(
        () => calculateMl9DecisionSurface(
          model: model,
          kernel: Ml9Kernel.linear,
          gamma: 0.7,
          rows: 0,
        ),
        throwsArgumentError,
      );

      final point = mapMl9PlotPosition(
        dx: 290,
        dy: 187,
        width: 560,
        height: 390,
        id: 20,
        label: 1,
      );
      expect(point.id, 20);
      expect(point.label, 1);
      expect(point.x, closeTo(0, 1e-12));
      expect(point.y, closeTo(0, 1e-12));
      expect(moveMl9Point(model.training, 0, 3, -2).first, isA<Ml9Point>());
      expect(moveMl9Point(model.training, 0, 3, -2).first.x, 3);
      expect(() => moveMl9Point(model.training, 99, 0, 0), throwsArgumentError);
      expect(labelMl9Dataset(Ml9Dataset.circles), 'Concentric circles');
      expect(labelMl9Kernel(Ml9Kernel.rbf), 'RBF');
      expect(formatMl9Percent(0.625), '62.5%');
    });
  });

  group('ML-9 experiment curriculum and wiring', () {
    test('has live SVM simulation and complete lab content', () {
      expect(ml9Experiment.id, 30);
      expect(ml9Experiment.code, 'ML-9');
      expect(ml9Experiment.stage, StageId.ml);
      expect(ml9Experiment.slug, 'ml-9-support-vector-machine');
      expect(ml9Experiment.title, 'Support Vector Machine');
      expect(ml9Experiment.simStatus, SimStatus.live);
      expect(ml9Experiment.simulationBuilder, isNotNull);
      expect(ml9Experiment.theory, hasLength(4));
      expect(ml9Experiment.procedure, hasLength(5));
      expect(ml9Experiment.preTest, hasLength(5));
      expect(ml9Experiment.postTest, hasLength(10));
      expect(ml9Experiment.references, hasLength(3));
      expect(ml9Experiment.glossary.map((term) => term.term), [
        'Support Vector',
        'Margin',
        'Hinge Loss',
        'RBF Kernel',
      ]);
      for (final question in [
        ...ml9Experiment.preTest,
        ...ml9Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-9 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to SVM controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml9Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Support Vector Machine'), findsOneWidget);
          expect(find.text('Decision boundary and margin'), findsOneWidget);
          expect(find.text('SVM controls'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final circles = find.text('Concentric circles');
          await tester.ensureVisible(circles);
          await tester.tap(circles);
          await tester.pumpAndSettle();
          expect(find.text('Concentric circles'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final rbf = find.text('RBF');
          await tester.ensureVisible(rbf);
          await tester.tap(rbf);
          await tester.pumpAndSettle();
          expect(find.textContaining('RBF kernel'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final gammaSlider = find.descendant(
            of: find.byType(SimSlider).at(1),
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(gammaSlider);
          await tester.drag(gammaSlider, const Offset(80, 0));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
