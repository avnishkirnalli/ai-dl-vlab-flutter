import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_8_math.dart';
import 'package:aidl_vlab/experiments/st/st_8_sim.dart';
import 'package:aidl_vlab/experiments/st/st_8_time_series_analysis_and_forecasting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-8 Time Series & ARIMA math parity', () {
    test('generateSeries is deterministic and additive decomposition reconstructs values', () {
      final a = st8GenerateSeries(const St8SeriesConfig(
        preset: St8SeriesPreset.combined,
        length: 72,
        seed: 2026,
      ));
      final b = st8GenerateSeries(const St8SeriesConfig(
        preset: St8SeriesPreset.combined,
        length: 72,
        seed: 2026,
      ));
      expect(a.values.length, 72);
      expect(a.values[10], closeTo(b.values[10], 1e-12));

      final decomp = st8DecomposeSeries(a.values, 12, mode: St8DecompMode.additive);
      for (var i = 0; i < a.values.length; i++) {
        if (decomp.trend[i] != null && decomp.remainder[i] != null) {
          final rebuilt =
              decomp.trend[i]! + decomp.seasonal[i % 12] + decomp.remainder[i]!;
          expect(rebuilt, closeTo(a.values[i], 1e-9));
        }
      }
      final adj = st8SeasonallyAdjust(a.values, decomp);
      expect(
        st8ReapplySeasonality(adj[15], 15, decomp),
        closeTo(a.values[15], 1e-9),
      );
    });

    test('ACF/PACF identifies AR(1) and ADF distinguishes random walk from differenced', () {
      final ar1 = st8GenerateSeries(const St8SeriesConfig(
        preset: St8SeriesPreset.ar1,
        length: 200,
        phi: 0.75,
        noiseSd: 1.0,
        seed: 42,
      ));
      final corr = st8CalculateAcfPacf(ar1.values, maxLag: 10);
      expect(corr.acf[0].value, greaterThan(0.5));
      expect(corr.pacf[0].value, greaterThan(0.5));
      expect(corr.pacf[0].significant, isTrue);

      final rw = st8GenerateSeries(const St8SeriesConfig(
        preset: St8SeriesPreset.randomWalk,
        length: 120,
        noiseSd: 1.5,
        seed: 99,
      ));
      final adfLevel = st8AugmentedDickeyFuller(rw.values, lags: 0);
      final adfDiff = st8AugmentedDickeyFuller(st8FirstDifference(rw.values, 1), lags: 0);
      expect(adfDiff.statistic, lessThan(adfLevel.statistic));
      expect(adfDiff.rejected, isTrue);
    });

    test('fitArima returns finite forecasts with widening prediction intervals', () {
      final ar1 = st8GenerateSeries(const St8SeriesConfig(
        preset: St8SeriesPreset.ar1,
        length: 96,
        phi: 0.7,
        noiseSd: 1.5,
        seed: 2026,
      ));
      final fit = st8FitArima(
        ar1.values,
        const St8ArimaConfig(p: 1, d: 1, q: 0, horizon: 10, interval: 95),
      );
      expect(fit.forecasts.length, 10);
      expect(fit.aic.isFinite, isTrue);
      expect(fit.forecasts.last.standardError, greaterThan(fit.forecasts.first.standardError));
      for (final f in fit.forecasts) {
        expect(f.lower, lessThan(f.value));
        expect(f.upper, greaterThan(f.value));
      }
    });
  });

  group('ST-8 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(st8Experiment.code, 'ST-8');
      expect(st8Experiment.simStatus, SimStatus.live);
      expect(st8Experiment.simulationBuilder, isNotNull);
      expect(st8Experiment.theory.length, 4);
      expect(st8Experiment.procedure.length, 5);
      expect(st8Experiment.preTest.length, 5);
      expect(st8Experiment.postTest.length, 10);
      expect(st8Experiment.references.length, 3);
    });
  });

  group('ST-8 simulation widget & mobile layout', () {
    Future<void> pumpSt8(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: St8Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSt8(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('Series & ARIMA Forecast'), findsOneWidget);
      expect(find.text('Forecast Table'), findsOneWidget);

      await tester.tap(find.text('AR(1)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('80% PI'));
      await tester.tap(find.text('80% PI'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSt8(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Random Walk'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
