import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_9_math.dart';
import 'package:aidl_vlab/experiments/st/st_9_multivariate_covariance_and_maximum_likelihood_estimation.dart';
import 'package:aidl_vlab/experiments/st/st_9_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-9 math parity', () {
    test('worked example simple OLS matches exact slope, intercept, SSE, and R²', () {
      final res = computeSimpleRegression(const [
        St9Point(1, 3),
        St9Point(2, 5),
        St9Point(3, 6),
        St9Point(4, 10),
      ]);
      expect(res.olsB1, closeTo(2.2, 1e-9));
      expect(res.olsB0, closeTo(0.5, 1e-9));
      expect(res.sse, closeTo(1.8, 1e-9));
      expect(res.sst, closeTo(26.0, 1e-9));
      expect(res.r2, closeTo(1 - 1.8 / 26.0, 1e-9));
    });

    test('manual line has higher SSE than optimal OLS on linear preset', () {
      final ols = computeSimpleRegression(St9Preset.linear.points);
      final manual = computeSimpleRegression(
        St9Preset.linear.points,
        useManualLine: true,
        manualB0: ols.olsB0 + 1.2,
        manualB1: ols.olsB1 - 0.5,
      );
      expect(manual.sse, greaterThan(ols.sse));
      expect(manual.r2, lessThan(ols.r2));
    });

    test('multiple regression normal equations recover noiseless parameters', () {
      final res = computeMultipleRegression(
        trueB2: 2.0,
        noiseStd: 0.0,
        collinearity: 0.1,
      );
      expect(res.b0, closeTo(2.0, 1e-6));
      expect(res.b1, closeTo(1.5, 1e-6));
      expect(res.b2, closeTo(2.0, 1e-6));
      expect(res.r2, closeTo(1.0, 1e-6));
      expect(res.vif, closeTo(1 / 0.99, 1e-6));
    });

    test('collinearity rho=0.90 yields VIF ≈ 5.26', () {
      final res = computeMultipleRegression(
        trueB2: 2.0,
        noiseStd: 0.6,
        collinearity: 0.9,
      );
      expect(res.vif, closeTo(1 / (1 - 0.81), 1e-6));
    });
  });

  group('ST-9 curriculum', () {
    test('experiment metadata and assessments match website parity', () {
      expect(st9Experiment.code, 'ST-9');
      expect(st9Experiment.simStatus, SimStatus.live);
      expect(st9Experiment.title, 'Linear and Multiple Linear Regression');
      expect(st9Experiment.theory.length, 7);
      expect(st9Experiment.procedure.length, 5);
      expect(st9Experiment.preTest.length, 5);
      expect(st9Experiment.postTest.length, 10);
      expect(st9Experiment.references.length, 4);
      expect(st9Experiment.simulationBuilder, isNotNull);
    });
  });

  group('ST-9 widget responsive layout', () {
    for (final size in const [Size(320, 568), Size(412, 915)]) {
      testWidgets('renders without overflow at ${size.width}x${size.height}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(12),
                child: St9Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Simple (1 Predictor)'), findsOneWidget);
        expect(find.text('Multiple (2 Predictors)'), findsOneWidget);

        await tester.tap(find.text('Multiple (2 Predictors)'));
        await tester.pumpAndSettle();
        expect(find.textContaining('VIF'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
