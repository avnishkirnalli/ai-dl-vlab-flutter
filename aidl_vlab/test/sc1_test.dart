import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/sc/sc_1_math.dart';
import 'package:aidl_vlab/experiments/sc/sc_1_mcculloch_pitts_neuron_and_perceptron_learning.dart';
import 'package:aidl_vlab/experiments/sc/sc_1_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SC-1 McCulloch-Pitts math parity', () {
    test('AND and OR presets match 100% of truth table rows', () {
      final andCfg = sc1GateConfigs[Sc1LogicGate.and]!;
      final andRows = sc1GenerateTruthTable(
        weights: andCfg.weights,
        threshold: andCfg.threshold,
        targetGate: Sc1LogicGate.and,
      );
      expect(andRows.length, 4);
      expect(andRows.every((r) => r.correct == true), isTrue);

      final orCfg = sc1GateConfigs[Sc1LogicGate.or]!;
      final orRows = sc1GenerateTruthTable(
        weights: orCfg.weights,
        threshold: orCfg.threshold,
        targetGate: Sc1LogicGate.or,
      );
      expect(orRows.every((r) => r.correct == true), isTrue);
    });

    test('NOT, NAND, and NOR achieve exact truth tables with tuned negative thresholds', () {
      final notRows = sc1GenerateTruthTable(
        weights: const [-1.0],
        threshold: 0.0,
        targetGate: Sc1LogicGate.not,
      );
      expect(notRows.every((r) => r.correct == true), isTrue);

      final nandRows = sc1GenerateTruthTable(
        weights: const [-1.0, -1.0],
        threshold: -1.5,
        targetGate: Sc1LogicGate.nand,
      );
      expect(nandRows.every((r) => r.correct == true), isTrue);

      final norRows = sc1GenerateTruthTable(
        weights: const [-1.0, -1.0],
        threshold: -0.5,
        targetGate: Sc1LogicGate.nor,
      );
      expect(norRows.every((r) => r.correct == true), isTrue);
    });

    test('XOR preset is not linearly separable (matches fewer than 4 rows)', () {
      final xorCfg = sc1GateConfigs[Sc1LogicGate.xor]!;
      final xorRows = sc1GenerateTruthTable(
        weights: xorCfg.weights,
        threshold: xorCfg.threshold,
        targetGate: Sc1LogicGate.xor,
      );
      expect(xorRows.where((r) => r.correct == true).length, lessThan(4));
    });

    test('4-input manual truth table generates 16 rows', () {
      final rows = sc1GenerateTruthTable(
        weights: const [1.0, 0.5, -1.0, 1.0],
        threshold: 1.5,
      );
      expect(rows.length, 16);
      expect(sc1WeightedSum(const [1, 1, 0, 1], const [1, 0.5, -1, 1]), closeTo(2.5, 1e-9));
    });
  });

  group('SC-1 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(sc1Experiment.code, 'SC-1');
      expect(sc1Experiment.simStatus, SimStatus.live);
      expect(sc1Experiment.simulationBuilder, isNotNull);
      expect(sc1Experiment.theory.length, 4);
      expect(sc1Experiment.procedure.length, 5);
      expect(sc1Experiment.preTest.length, 5);
      expect(sc1Experiment.postTest.length, 10);
      expect(sc1Experiment.references.length, 3);
    });
  });

  group('SC-1 simulation widget & mobile layout', () {
    Future<void> pumpSc1(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Sc1Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSc1(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('MP-Neuron Network'), findsOneWidget);
      expect(find.text('Truth Table'), findsOneWidget);

      await tester.tap(find.text('XOR'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Step'));
      await tester.tap(find.text('Step'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSc1(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Manual Mode'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
