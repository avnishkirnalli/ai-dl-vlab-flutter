import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/sc/sc_6_math.dart';
import 'package:aidl_vlab/experiments/sc/sc_6_sim.dart';
import 'package:aidl_vlab/experiments/sc/sc_6_swarm_intelligence_and_neuro_fuzzy_hybrid_systems.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SC-6 Hopfield (DHN) & BAM math parity', () {
    test('Hebbian weight matrix is symmetric with zero diagonal', () {
      final w = sc6ComputeWeightMatrix(sc6DefaultPattern1, sc6DefaultPattern2);
      for (var i = 0; i < 4; i++) {
        expect(w[i][i], 0);
        for (var j = 0; j < 4; j++) {
          expect(w[i][j], w[j][i]);
        }
      }
      expect(w[0][1], -2);
      expect(w[0][2], 2);
    });

    test('DHN recalls clean Pattern 1 from noisy input and lowers energy', () {
      final res = sc6TrainAndRecall(
        type: Sc6NetworkType.dhn,
        pattern1: sc6DefaultPattern1,
        pattern2: sc6DefaultPattern2,
        testPattern: sc6DefaultTestPattern,
      );
      expect(res.converged, isTrue);
      expect(sc6PatternsEqual(res.recalled, sc6DefaultPattern1), isTrue);
      expect(res.energies.last, lessThan(res.energies.first));
    });

    test('BAM recalls closest stored pattern by bipolar overlap', () {
      final res = sc6TrainAndRecall(
        type: Sc6NetworkType.bam,
        pattern1: sc6DefaultPattern1,
        pattern2: sc6DefaultPattern2,
        testPattern: const [-1, 1, -1, -1],
      );
      expect(sc6PatternsEqual(res.recalled, sc6DefaultPattern2), isTrue);
      expect(res.iterations, 1);
    });
  });

  group('SC-6 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(sc6Experiment.code, 'SC-6');
      expect(sc6Experiment.simStatus, SimStatus.live);
      expect(sc6Experiment.simulationBuilder, isNotNull);
      expect(sc6Experiment.theory.length, 4);
      expect(sc6Experiment.procedure.length, 5);
      expect(sc6Experiment.preTest.length, 5);
      expect(sc6Experiment.postTest.length, 10);
      expect(sc6Experiment.references.length, 3);
    });
  });

  group('SC-6 simulation widget & mobile layout', () {
    Future<void> pumpSc6(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Sc6Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSc6(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('Discrete Hopfield Network (DHN)'), findsOneWidget);

      await tester.ensureVisible(find.text('Train & Recall'));
      await tester.tap(find.text('Train & Recall'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Pattern 1'), findsWidgets);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSc6(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('BAM (Associative)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Bidirectional Associative Memory'), findsOneWidget);
    });
  });
}
