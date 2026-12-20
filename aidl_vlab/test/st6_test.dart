import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_6_math.dart';
import 'package:aidl_vlab/experiments/st/st_6_sim.dart';
import 'package:aidl_vlab/experiments/st/st_6_statistical_quality_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-6 Statistical Quality Control math parity', () {
    test('standardNormalCdf matches reference values', () {
      expect(st6StandardNormalCdf(0), closeTo(0.5, 1e-6));
      expect(st6StandardNormalCdf(1.96), closeTo(0.975002, 1e-5));
      expect(st6StandardNormalCdf(-1.96), closeTo(0.024998, 1e-5));
      expect(st6StandardNormalCdf(3.0), closeTo(0.998650, 1e-5));
      expect(st6StandardNormalCdf(-9), 0);
      expect(st6StandardNormalCdf(9), 1);
    });

    test('computeXbarLimits and computeRLimits match worked example (mu0=50, sigma=2, n=5)', () {
      final lims = st6ComputeXbarLimits(50, 2, 5);
      expect(lims.se, closeTo(0.894427, 1e-5));
      expect(lims.center, 50);
      expect(lims.lcl, closeTo(47.3167, 1e-3));
      expect(lims.ucl, closeTo(52.6833, 1e-3));
      expect(lims.sigma1Upper, closeTo(50.8944, 1e-3));
      expect(lims.sigma2Lower, closeTo(48.2111, 1e-3));

      final f5 = st6FactorsFor(5);
      final expR = f5.d2 * 2;
      final rLims = st6ComputeRLimits(expR, 5);
      expect(rLims.center, closeTo(4.652, 1e-3));
      expect(rLims.lcl, 0);
      expect(rLims.ucl, closeTo(2.114 * expR, 1e-3));
    });

    test('calculateTheoreticalArl matches ARL0 ≈ 370.4 and worked ARL1 ≈ 4.5', () {
      final inCtrl = st6CalculateTheoreticalArl(0, 5);
      expect(inCtrl.detectionProb, closeTo(0.0026998, 1e-5));
      expect(inCtrl.arl1, closeTo(370.4, 0.2));

      final shifted = st6CalculateTheoreticalArl(1.0, 5);
      expect(shifted.detectionProb, closeTo(0.2224, 2e-3));
      expect(shifted.arl1, closeTo(4.5, 0.1));

      final biggerN = st6CalculateTheoreticalArl(1.0, 9);
      expect(biggerN.arl1, lessThan(shifted.arl1));
    });

    test('generateSubgroups is deterministic with seed and flags shifts accurately', () {
      final lims = st6ComputeXbarLimits(50, 2, 5);
      final rLims = st6ComputeRLimits(st6FactorsFor(5).d2 * 2, 5);

      final runA = st6GenerateSubgroups(
        k: 20,
        n: 5,
        mu0: 50,
        sigma0: 2,
        delta: 1.0,
        shiftStart: 12,
        xbarLimits: lims,
        rLimits: rLims,
        rng: math.Random(123),
      );
      final runB = st6GenerateSubgroups(
        k: 20,
        n: 5,
        mu0: 50,
        sigma0: 2,
        delta: 1.0,
        shiftStart: 12,
        xbarLimits: lims,
        rLimits: rLims,
        rng: math.Random(123),
      );

      expect(runA.length, 20);
      expect(runA[10].isShifted, isFalse);
      expect(runA[11].isShifted, isTrue);
      expect(runA[5].mean, closeTo(runB[5].mean, 1e-12));
      expect(runA[5].range, closeTo(runB[5].range, 1e-12));
    });
  });

  group('ST-6 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(st6Experiment.code, 'ST-6');
      expect(st6Experiment.simStatus, SimStatus.live);
      expect(st6Experiment.simulationBuilder, isNotNull);
      expect(st6Experiment.theory.length, 4);
      expect(st6Experiment.procedure.length, 5);
      expect(st6Experiment.preTest.length, 5);
      expect(st6Experiment.postTest.length, 10);
      expect(st6Experiment.references.length, 3);
    });
  });

  group('ST-6 simulation widget & mobile layout', () {
    Future<void> pumpSt6(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: St6Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSt6(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('1. X̄ (Subgroup Mean) Chart'), findsOneWidget);
      expect(find.text('2. R (Subgroup Range) Chart'), findsOneWidget);

      await tester.tap(find.text('Severe Shift'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Generate New Run'));
      await tester.tap(find.text('Generate New Run'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSt6(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('In-Control'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
