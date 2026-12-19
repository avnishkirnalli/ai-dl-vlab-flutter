import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_1_math.dart';
import 'package:aidl_vlab/experiments/st/st_1_probability_distributions_simulator.dart';
import 'package:aidl_vlab/experiments/st/st_1_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-1 math parity & edge cases', () {
    test(
      'erf, normalPdf, and normalCdf match reference formulas and guards',
      () {
        // Exact Abramowitz & Stegun 7.1.26 parity (~1e-9 at x = 0)
        expect(erf(0), closeTo(0.0, 1e-7));
        expect(erf(1.0), closeTo(0.84270079, 1e-6));
        expect(erf(-1.0), closeTo(-0.84270079, 1e-6));

        // Standard normal PDF & CDF
        expect(
          normalPdf(0, 0, 1),
          closeTo(1.0 / math.sqrt(2.0 * math.pi), 1e-12),
        );
        expect(normalPdf(0, 0, 0), 0.0);
        expect(normalPdf(0, 0, -1), 0.0);
        expect(normalPdf(double.nan, 0, 1), 0.0);
        expect(normalPdf(0, double.infinity, 1), 0.0);

        expect(normalCdf(0, 0, 1), closeTo(0.5, 1e-7));
        final p1 = normalCdf(1, 0, 1) - normalCdf(-1, 0, 1);
        final p2 = normalCdf(2, 0, 1) - normalCdf(-2, 0, 1);
        expect(p1, closeTo(0.68268949, 1e-6));
        expect(p2, closeTo(0.95449974, 1e-6));

        // Degenerate sigma <= 0 CDF guard
        expect(normalCdf(1.0, 2.0, 0.0), 0.0);
        expect(normalCdf(2.0, 2.0, 0.0), 1.0);
        expect(normalCdf(3.0, 2.0, -0.5), 1.0);
      },
    );

    test(
      'choose computes exact binomial coefficients and guards out-of-range k',
      () {
        expect(choose(10, 5), 252);
        expect(choose(50, 25), 126410606437752);
        expect(choose(5, 0), 1);
        expect(choose(5, 5), 1);
        expect(choose(5, -1), 0);
        expect(choose(5, 6), 0);
        expect(choose(12, 4), choose(12, 8));
      },
    );

    test('binomialPmf matches exact values, boundary p, and sums to 1', () {
      expect(binomialPmf(5, 10, 0.5), closeTo(0.24609375, 1e-12));
      expect(binomialPmf(-1, 10, 0.5), 0.0);
      expect(binomialPmf(11, 10, 0.5), 0.0);

      // Edge cases p = 0 and p = 1
      expect(binomialPmf(0, 10, 0.0), 1.0);
      expect(binomialPmf(1, 10, 0.0), 0.0);
      expect(binomialPmf(10, 10, 1.0), 1.0);
      expect(binomialPmf(9, 10, 1.0), 0.0);

      // Total probability mass sums to 1.0
      final total = List.generate(
        16,
        (k) => binomialPmf(k, 15, 0.35),
      ).reduce((a, b) => a + b);
      expect(total, closeTo(1.0, 1e-12));
    });

    test(
      'poissonPmf, logFactorial, and poissonKMax match reference values',
      () {
        expect(logFactorial(0), 0.0);
        expect(logFactorial(1), 0.0);
        expect(logFactorial(5), closeTo(math.log(120), 1e-12));

        expect(poissonPmf(2, 3.0), closeTo(0.224041807655, 1e-10));
        expect(poissonPmf(-1, 3.0), 0.0);
        expect(poissonPmf(0, 0.0), 1.0);
        expect(poissonPmf(2, 0.0), 0.0);

        expect(poissonKMax(3.0), 14);
        expect(poissonKMax(15.0), 37);
        expect(poissonKMax(0.5), 10);
      },
    );

    test('exponentialPdf, exponentialCdf, and exponentialXMax match reference values', () {
      expect(exponentialPdf(-0.1, 0.5), 0.0);
      expect(exponentialCdf(-0.1, 0.5), 0.0);
      expect(exponentialPdf(1.0, 0.0), 0.0);
      expect(exponentialCdf(1.0, 0.0), 0.0);

      expect(exponentialPdf(0.0, 0.5), closeTo(0.5, 1e-12));
      expect(1.0 - exponentialCdf(2.0, 0.5), closeTo(math.exp(-1.0), 1e-12));
      expect(exponentialXMax(0.5), 12);
      expect(exponentialXMax(0.1), 60);
    });

    test(
      'number and formatting helpers handle unicode minus, -0.0, and commas',
      () {
        expect(clampDouble(5.0, 0.0, 3.0), 3.0);
        expect(decimalsOf(1), 0);
        expect(decimalsOf(0.1), 1);
        expect(decimalsOf(0.05), 2);
        expect(roundTo(1.23456, 2), 1.23);

        expect(formatNumber(-0.00001), '0');
        expect(formatNumber(-2.5000), '${st1Minus}2.5');
        expect(formatNumber(3.0), '3');

        expect(formatFixed(-0.0, 2), '0.00');
        expect(formatFixed(-1.2, 2), '${st1Minus}1.20');

        expect(formatInteger(126410606437752), '126,410,606,437,752');
        expect(formatProbability(0.682689), '0.6827 (68.27%)');
      },
    );

    test(
      'distribution configs normalize bounds and build plot specs & rows',
      () {
        expect(distributionOrder, [
          DistributionId.normal,
          DistributionId.binomial,
          DistributionId.poisson,
          DistributionId.exponential,
        ]);

        // Normal normalization and build
        final normalCfg = st1Distributions[DistributionId.normal]!;
        final normalMoveA = normalCfg.normalize({
          'mu': 0.0,
          'sigma': 1.0,
          'a': 2.5,
          'b': 1.0,
        }, 'a');
        expect(normalMoveA['b'], 2.5);
        final normalMoveB = normalCfg.normalize({
          'mu': 0.0,
          'sigma': 1.0,
          'a': 1.0,
          'b': -2.0,
        }, 'b');
        expect(normalMoveB['a'], -2.0);
        final normalClamped = normalCfg.normalize({
          'mu': 99.0,
          'sigma': 0.01,
          'a': -20.0,
          'b': 20.0,
        }, 'mu');
        expect(normalClamped['mu'], 5.0);
        expect(normalClamped['sigma'], 0.2);
        expect(normalClamped['a'], -8.0);
        expect(normalClamped['b'], 8.0);

        final normalBuild = normalCfg.build(normalCfg.defaults);
        expect(normalBuild.plot, isA<St1CurvePlotSpec>());
        expect(normalBuild.result, closeTo(0.682689, 1e-5));
        expect(normalBuild.mean, 0.0);
        expect(normalBuild.variance, 1.0);
        expect(
          normalBuild.rows.any(
            (r) => r.highlight && r.value.contains('68.27%'),
          ),
          isTrue,
        );

        // Binomial normalization and build
        final binomCfg = st1Distributions[DistributionId.binomial]!;
        final binomNorm = binomCfg.normalize({
          'n': 8.0,
          'p': 0.5,
          'k': 12.0,
        }, 'n');
        expect(binomNorm['k'], 8.0);
        final binomBuild = binomCfg.build(binomCfg.defaults);
        expect(binomBuild.plot, isA<St1BarPlotSpec>());
        final binomPlot = binomBuild.plot as St1BarPlotSpec;
        expect(binomPlot.bars.length, 11);
        expect(binomPlot.highlight, 5);
        expect(binomBuild.result, closeTo(0.24609375, 1e-9));
        expect(binomBuild.mean, 5.0);
        expect(binomBuild.variance, 2.5);

        // Poisson normalization and build
        final poissonCfg = st1Distributions[DistributionId.poisson]!;
        final poissonNorm = poissonCfg.normalize({
          'lambda': 3.0,
          'k': 99.0,
        }, 'k');
        expect(poissonNorm['k'], poissonKMax(3.0).toDouble());
        final poissonBuild = poissonCfg.build(poissonCfg.defaults);
        expect(poissonBuild.plot, isA<St1BarPlotSpec>());
        expect(poissonBuild.result, closeTo(0.2240418, 1e-6));
        expect(poissonBuild.mean, 3.0);
        expect(poissonBuild.variance, 3.0);

        // Exponential normalization and build
        final expCfg = st1Distributions[DistributionId.exponential]!;
        final expNorm = expCfg.normalize({'lambda': 0.5, 'x': 50.0}, 'x');
        expect(expNorm['x'], exponentialXMax(0.5).toDouble());
        final expBuild = expCfg.build(expCfg.defaults);
        expect(expBuild.plot, isA<St1CurvePlotSpec>());
        expect(expBuild.result, closeTo(math.exp(-1.0), 1e-9));
        expect(expBuild.mean, closeTo(2.0, 1e-12));
        expect(expBuild.variance, closeTo(4.0, 1e-12));
      },
    );
  });

  group('ST-1 experiment curriculum & metadata', () {
    test('preserves identity/glossary and provides rich theory, procedure, quizzes, and references', () {
      expect(st1Experiment.id, 7);
      expect(st1Experiment.code, 'ST-1');
      expect(st1Experiment.stage, StageId.st);
      expect(st1Experiment.simStatus, SimStatus.live);
      expect(st1Experiment.slug, 'st-1-probability-distributions-simulator');
      expect(st1Experiment.hasSimulation, isTrue);
      expect(st1Experiment.prerequisites, ['MA-3']);
      expect(st1Experiment.unlocks, [
        'ST-2',
        'ST-5',
        'ST-9',
        'ML-8',
        'AI-3',
        'AI-4',
      ]);
      expect(st1Experiment.glossary.length, 4);

      expect(st1Experiment.theory, isNotEmpty);
      expect(
        st1Experiment.theory.any((t) => (t.equation ?? '').isNotEmpty),
        isTrue,
      );
      expect(st1Experiment.procedure, isNotEmpty);
      expect(st1Experiment.references, isNotEmpty);
      expect(st1Experiment.preTest.length, 5);
      expect(st1Experiment.postTest.length, 10);

      for (final q in [...st1Experiment.preTest, ...st1Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(4));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('ST-1 simulation widget & mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and interacts cleanly at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(12),
                  child: St1Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          expect(find.text('Distribution'), findsOneWidget);
          expect(find.text('Normal distribution'), findsWidgets);
          expect(find.text('Parameters'), findsOneWidget);
          expect(find.text('Calculation'), findsOneWidget);
          expect(find.textContaining('0.6827 (68.27%)'), findsWidgets);

          // Touch curve plot for mobile inspection readout
          final plotPaint = find
              .descendant(
                of: find.byType(SimPlotCard),
                matching: find.byType(CustomPaint),
              )
              .first;
          await tester.ensureVisible(plotPaint);
          await tester.tap(plotPaint);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('F(x)'), findsWidgets);

          // Switch to Binomial and tap PMF bar + Reset defaults
          await tester.ensureVisible(find.text('Binomial'));
          await tester.tap(find.text('Binomial'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Binomial distribution'), findsWidgets);
          expect(find.textContaining('0.2461 (24.61%)'), findsWidgets);

          final barPlot = find
              .descendant(
                of: find.byType(SimPlotCard),
                matching: find.byType(CustomPaint),
              )
              .first;
          await tester.ensureVisible(barPlot);
          await tester.tapAt(tester.getTopLeft(barPlot) + const Offset(80, 80));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('P(X = k)'), findsWidgets);

          await tester.ensureVisible(find.text('Reset defaults'));
          await tester.tap(find.text('Reset defaults'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('0.2461 (24.61%)'), findsWidgets);

          // Switch to Poisson
          await tester.ensureVisible(find.text('Poisson'));
          await tester.tap(find.text('Poisson'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Poisson distribution'), findsWidgets);
          expect(find.textContaining('0.2240 (22.40%)'), findsWidgets);

          // Switch to Exponential
          await tester.ensureVisible(find.text('Exponential'));
          await tester.tap(find.text('Exponential'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Exponential distribution'), findsWidgets);
          expect(find.textContaining('0.3679 (36.79%)'), findsWidgets);
        },
      );
    }

    testWidgets(
      'zero ellipsis truncation at 280px width, drag inspection works, and exponential cross-clamp is safe',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 28),
                child: St1Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        void expectNoSingleLineEllipsisTruncation(String contextLabel) {
          final metricLabelParagraphs = tester
              .renderObjectList<RenderParagraph>(
                find.descendant(
                  of: find.byType(SimMetricWrap),
                  matching: find.byType(RichText),
                ),
              )
              .where((p) => (p.text.style?.fontSize ?? 0) < 15.0)
              .toSet();
          final paragraphs = tester.renderObjectList<RenderParagraph>(
            find.byType(RichText),
          );
          for (final p in paragraphs) {
            if (metricLabelParagraphs.contains(p)) continue;
            final truncated =
                p.overflow == TextOverflow.ellipsis &&
                p.maxLines == 1 &&
                p.didExceedMaxLines;
            expect(
              truncated,
              isFalse,
              reason:
                  '[$contextLabel] Truncated text: "${p.text.toPlainText()}"',
            );
          }
        }

        // 1. Verify zero single-line ellipsis truncation across all 4 distribution defaults
        expectNoSingleLineEllipsisTruncation('Normal');

        // Horizontal drag on Normal curve updates F(x) = readout
        final curvePlot = find
            .descendant(
              of: find.byType(SimPlotCard),
              matching: find.byType(CustomPaint),
            )
            .first;
        await tester.ensureVisible(curvePlot);
        await tester.drag(curvePlot, const Offset(48, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('F(x) ='), findsWidgets);

        for (final label in ['Binomial', 'Poisson', 'Exponential']) {
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expectNoSingleLineEllipsisTruncation(label);

          if (label == 'Binomial') {
            final barPlot = find
                .descendant(
                  of: find.byType(SimPlotCard),
                  matching: find.byType(CustomPaint),
                )
                .first;
            await tester.ensureVisible(barPlot);
            await tester.drag(barPlot, const Offset(42, 0));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(
              find.byWidgetPredicate(
                (w) =>
                    w is Text &&
                    RegExp(r'P\(X = \d+\) =').hasMatch(w.data ?? ''),
              ),
              findsWidgets,
            );
          }
        }

        // 2. Exponential extreme slider cross-clamp: set lambda=0.1, x high, then lambda=3.0
        final lambdaSlider = find.byType(Slider).at(0);
        final xSlider = find.byType(Slider).at(1);

        await tester.ensureVisible(lambdaSlider);
        await tester.drag(lambdaSlider, const Offset(-260, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(xSlider);
        await tester.drag(xSlider, const Offset(260, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(lambdaSlider);
        await tester.drag(lambdaSlider, const Offset(260, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNoSingleLineEllipsisTruncation('Exponential cross-clamped');
      },
    );
  });
}
