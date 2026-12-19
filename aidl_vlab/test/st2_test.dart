import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_2_math.dart';
import 'package:aidl_vlab/experiments/st/st_2_sampling_distribution_and_central_limit_theorem.dart';
import 'package:aidl_vlab/experiments/st/st_2_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-2 math parity & edge cases', () {
    test('populations and preset metadata match reference parameters', () {
      expect(st2SampleSizes, [2, 5, 10, 25, 30, 50, 100, 120]);
      expect(st2PresetScenarios.length, 4);
      expect(st2PresetScenarios.map((p) => p.id), [
        'worked_example_n30',
        'worked_example_n120',
        'small_n_skewed',
        'bimodal_averages',
      ]);

      final skewed = st2Populations[PopulationId.skewed]!;
      expect(skewed.mean, 1.0);
      expect(skewed.sd, 1.0);
      expect(skewed.skewness, 2.0);
      expect(skewed.domainMin, 0.0);
      expect(skewed.domainMax, 6.0);
      expect(skewed.pdf(-0.1), 0.0);
      expect(skewed.pdf(0.0), 1.0);
      expect(skewed.pdf(2.0), closeTo(math.exp(-2.0), 1e-12));

      final uniform = st2Populations[PopulationId.uniform]!;
      expect(uniform.mean, 5.0);
      expect(uniform.sd, closeTo(10.0 / math.sqrt(12.0), 1e-12));
      expect(uniform.skewness, 0.0);
      expect(uniform.pdf(-0.1), 0.0);
      expect(uniform.pdf(5.0), 0.1);
      expect(uniform.pdf(10.1), 0.0);

      final bimodal = st2Populations[PopulationId.bimodal]!;
      expect(bimodal.mean, 5.0);
      expect(bimodal.sd, closeTo(math.sqrt(0.49 + 9.0), 1e-12));
      expect(bimodal.skewness, 0.0);
      expect(bimodal.pdf(2.0), greaterThan(bimodal.pdf(5.0)));

      final normal = st2Populations[PopulationId.normal]!;
      expect(normal.mean, 5.0);
      expect(normal.sd, 1.5);
      expect(normal.skewness, 0.0);
      expect(normal.pdf(5.0), closeTo(cltNormalPdf(5.0, 5.0, 1.5), 1e-12));
    });

    test('deterministic sampling with seeded Random produces exact sample counts and means', () {
      final pop = st2Populations[PopulationId.skewed]!;
      final rngA = math.Random(42);
      final rngB = math.Random(42);

      final runA = drawSample(pop, 10, rng: rngA);
      final runB = drawSample(pop, 10, rng: rngB);
      expect(runA.points.length, 10);
      expect(runA.points, runB.points);
      expect(
        runA.mean,
        closeTo(runA.points.reduce((a, b) => a + b) / 10, 1e-12),
      );

      // Clamping n < 1 to 1
      final clampedRun = drawSample(pop, 0, rng: math.Random(7));
      expect(clampedRun.points.length, 1);

      expect(drawMultipleSampleMeans(pop, 30, 0), isEmpty);
      expect(drawMultipleSampleMeans(pop, 30, -5), isEmpty);

      final means = drawMultipleSampleMeans(pop, 30, 25, rng: math.Random(99));
      expect(means.length, 25);
    });

    test(
      'computeSummaryStats handles empty, single-element, and general data',
      () {
        final empty = computeSummaryStats([]);
        expect(empty.count, 0);
        expect(empty.mean, 0.0);
        expect(empty.sd, 0.0);
        expect(empty.skewness, 0.0);
        expect(empty.min, 0.0);
        expect(empty.max, 0.0);

        final single = computeSummaryStats([4.5]);
        expect(single.count, 1);
        expect(single.mean, 4.5);
        expect(single.sd, 0.0);
        expect(single.skewness, 0.0);
        expect(single.min, 4.5);
        expect(single.max, 4.5);

        final stats = computeSummaryStats([1.0, 2.0, 3.0, 4.0]);
        expect(stats.count, 4);
        expect(stats.mean, 2.5);
        expect(stats.sd, closeTo(math.sqrt(5.0 / 3.0), 1e-12));
        expect(stats.skewness, closeTo(0.0, 1e-12));
        expect(stats.min, 1.0);
        expect(stats.max, 4.0);
      },
    );

    test(
      'computeHistogram normalizes density integral to 1 and clamps extremes',
      () {
        final emptyHist = computeHistogram([]);
        expect(emptyHist.bins, isEmpty);
        expect(emptyHist.maxDensity, 0.0);

        final data = [-1.0, 0.5, 1.2, 2.8, 3.5, 4.9, 12.0];
        final hist = computeHistogram(data, numBins: 10, xMin: 0.0, xMax: 10.0);
        expect(hist.bins.length, 10);

        final totalCount = hist.bins.fold<int>(0, (acc, b) => acc + b.count);
        expect(totalCount, data.length);

        final integral = hist.bins.fold<double>(
          0.0,
          (acc, b) => acc + b.density * (b.x1 - b.x0),
        );
        expect(integral, closeTo(1.0, 1e-12));
      },
    );

    test('samplingWindow, cltNormalPdf, and st2Fmt match reference math', () {
      final skewed = st2Populations[PopulationId.skewed]!;
      final w30 = samplingWindow(skewed, 30, 500);
      expect(w30.theoreticalSE, closeTo(1.0 / math.sqrt(30), 1e-12));
      expect(w30.theoreticalSkew, closeTo(2.0 / math.sqrt(30), 1e-12));
      expect(w30.numBins, inInclusiveRange(18, 40));

      final w120 = samplingWindow(skewed, 120, 500);
      expect(w120.theoreticalSE, closeTo(w30.theoreticalSE / 2.0, 1e-12));

      expect(cltNormalPdf(0.0, 0.0, 0.0), 0.0);
      expect(
        cltNormalPdf(0.0, 0.0, 1.0),
        closeTo(1.0 / math.sqrt(2.0 * math.pi), 1e-12),
      );

      expect(st2Fmt(double.nan), '—');
      expect(st2Fmt(double.infinity), '—');
      expect(st2Fmt(0.182574, 4), '0.1826');
    });
  });

  group('ST-2 experiment curriculum & metadata', () {
    test('preserves identity/glossary and provides rich theory, procedure, quizzes, and references', () {
      expect(st2Experiment.id, 8);
      expect(st2Experiment.code, 'ST-2');
      expect(st2Experiment.stage, StageId.st);
      expect(st2Experiment.simStatus, SimStatus.live);
      expect(
        st2Experiment.slug,
        'st-2-sampling-distribution-and-central-limit-theorem',
      );
      expect(st2Experiment.hasSimulation, isTrue);
      expect(st2Experiment.prerequisites, ['ST-1']);
      expect(st2Experiment.unlocks, [
        'ST-3',
        'ST-4',
        'ST-6',
        'ST-8',
        'ML-1',
        'ML-3',
        'ML-7',
      ]);
      expect(st2Experiment.glossary.length, 4);

      expect(st2Experiment.theory, isNotEmpty);
      expect(
        st2Experiment.theory.any((t) => (t.equation ?? '').isNotEmpty),
        isTrue,
      );
      expect(st2Experiment.procedure, isNotEmpty);
      expect(st2Experiment.references, isNotEmpty);
      expect(st2Experiment.preTest.length, 5);
      expect(st2Experiment.postTest.length, 10);

      for (final q in [...st2Experiment.preTest, ...st2Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(4));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('ST-2 simulation widget & mobile layout', () {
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
                  child: St2Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Initial 500 samples at n = 30
          expect(find.text('500 samples (n = 30)'), findsOneWidget);
          expect(find.text('Shape: Skewed'), findsOneWidget);

          // Draw 1 Sample -> 501
          await tester.ensureVisible(find.text('Draw 1 Sample'));
          await tester.tap(find.text('Draw 1 Sample'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('501 samples (n = 30)'), findsOneWidget);

          // +100 Samples -> 601
          await tester.ensureVisible(find.text('+100 Samples'));
          await tester.tap(find.text('+100 Samples'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('601 samples (n = 30)'), findsOneWidget);

          // +1,000 Samples -> 1601
          await tester.ensureVisible(find.text('+1,000 Samples'));
          await tester.tap(find.text('+1,000 Samples'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('1601 samples (n = 30)'), findsOneWidget);

          // Tap histogram bar on sampling plot for mobile bin inspection
          final samplingPlot = find
              .descendant(
                of: find.byType(SimPlotCard),
                matching: find.byType(CustomPaint),
              )
              .last;
          await tester.ensureVisible(samplingPlot);
          await tester.tap(samplingPlot);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('Bin ['), findsWidgets);

          // Reset Data -> 0 samples
          await tester.ensureVisible(find.text('Reset Data'));
          await tester.tap(find.text('Reset Data'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('0 samples (n = 30)'), findsOneWidget);
          expect(find.text('—'), findsWidgets);

          // Apply Guided Scenario preset (Bimodal Paradox)
          await tester.ensureVisible(find.text('Bimodal Paradox (n = 25)'));
          await tester.tap(find.text('Bimodal Paradox (n = 25)'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('1000 samples (n = 25)'), findsOneWidget);
          expect(find.text('Shape: Bimodal'), findsOneWidget);

          // Switch population & sample size chip
          await tester.ensureVisible(find.text('Uniform'));
          await tester.tap(find.text('Uniform'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Shape: Uniform'), findsOneWidget);

          final n50Chip = find.byWidgetPredicate(
            (w) =>
                w is ChoiceChip &&
                (w.label is Text) &&
                (((w.label as Text).data ?? '').trim() == 'n = 50' ||
                    ((w.label as Text).data ?? '').trim() == '50'),
          );
          await tester.ensureVisible(n50Chip.first);
          await tester.tap(n50Chip.first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('500 samples (n = 50)'), findsOneWidget);

          // Toggle theoretical Normal overlay
          final overlaySwitch = find.byType(Switch).first;
          await tester.ensureVisible(overlaySwitch);
          await tester.tap(overlaySwitch);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Start and pause Stream Samples (ensure timer cleans up on dispose)
          await tester.ensureVisible(find.text('Stream Samples'));
          await tester.tap(find.text('Stream Samples'));
          await tester.pump(const Duration(milliseconds: 260));
          expect(find.text('Pause Stream'), findsOneWidget);
          await tester.tap(find.text('Pause Stream'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Stream Samples'), findsOneWidget);
        },
      );
    }

    testWidgets(
      'zero ellipsis truncation at 280px width and streaming stops cleanly at 2500 cap',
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
                child: St2Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        void expectNoSingleLineEllipsisTruncation(String contextLabel) {
          final excludedAhemLabels = <RenderParagraph>{
            ...tester
                .renderObjectList<RenderParagraph>(
                  find.descendant(
                    of: find.byType(SimMetricWrap),
                    matching: find.byType(RichText),
                  ),
                )
                .where((p) => (p.text.style?.fontSize ?? 0) < 15.0),
            ...tester.renderObjectList<RenderParagraph>(
              find.descendant(
                of: find.byType(SimLegend),
                matching: find.byType(RichText),
              ),
            ),
          };
          final paragraphs = tester.renderObjectList<RenderParagraph>(
            find.byType(RichText),
          );
          for (final p in paragraphs) {
            if (excludedAhemLabels.contains(p)) continue;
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

        // Default 500 samples (n = 30)
        expect(find.text('500 samples (n = 30)'), findsOneWidget);
        expectNoSingleLineEllipsisTruncation('Default 500 samples n=30');

        // Switch to Bimodal, n = 120, and reach 2500 samples
        await tester.ensureVisible(find.text('Bimodal'));
        await tester.tap(find.text('Bimodal'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final n120Chip = find.byWidgetPredicate(
          (w) =>
              w is ChoiceChip &&
              (w.label is Text) &&
              (((w.label as Text).data ?? '').trim() == 'n = 120' ||
                  ((w.label as Text).data ?? '').trim() == '120'),
        );
        await tester.ensureVisible(n120Chip.first);
        await tester.tap(n120Chip.first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('+1,000 Samples'));
        await tester.tap(find.text('+1,000 Samples'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('+1,000 Samples'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('2500 samples (n = 120)'), findsOneWidget);
        expectNoSingleLineEllipsisTruncation('Bimodal 2500 samples n=120');

        // Verify streaming auto-stops at 2500 cap cleanly without timer leaks
        await tester.ensureVisible(find.text('Stream Samples'));
        await tester.tap(find.text('Stream Samples'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('2500 samples (n = 120)'), findsOneWidget);
        expect(find.text('Stream Samples'), findsOneWidget);
        expect(find.text('Pause Stream'), findsNothing);
      },
    );
  });
}
