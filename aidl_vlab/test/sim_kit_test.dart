import 'dart:io';
import 'dart:math' as math;

import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFonts() async {
  final root =
      '${Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/flutter'}/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Italic']) {
    final f = File('$root/Roboto-$w.ttf');
    if (f.existsSync()) {
      roboto.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    }
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons');
  final f = File('$root/MaterialIcons-Regular.otf');
  if (f.existsSync()) {
    icons.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await icons.load();
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _withOverflowGuard(
  WidgetTester tester,
  Future<void> Function() body,
) async {
  final captured = <FlutterErrorDetails>[];
  final prev = FlutterError.onError;
  FlutterError.onError = captured.add;
  try {
    await body();
  } finally {
    FlutterError.onError = prev;
  }
  expect(
    captured.where((d) => d.exceptionAsString().contains('overflowed')),
    isEmpty,
    reason:
        'RenderFlex overflow detected:\n${captured.map((e) => e.exceptionAsString()).join('\n')}',
  );
  expect(
    captured,
    isEmpty,
    reason: captured.map((e) => e.exceptionAsString()).join('\n'),
  );
  expect(tester.takeException(), isNull);
}

Widget _wrapBody(Widget child) {
  return MaterialApp(
    theme: buildTheme(),
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: child,
      ),
    ),
  );
}

void main() {
  setUpAll(_loadFonts);

  group('Pure Dart SimKit math & rasterizers', () {
    test('PlotViewport roundtrips coordinates and handles degenerate bounds',
        () {
      final vp = PlotViewport(
        const Size(300, 200),
        xMin: -5,
        xMax: 5,
        yMin: 0,
        yMax: 10,
      );
      final px = vp.toPx(2.5, 7.0);
      final back = vp.toData(px);
      expect(back.dx, closeTo(2.5, 1e-6));
      expect(back.dy, closeTo(7.0, 1e-6));

      final degen = PlotViewport(
        const Size(100, 100),
        xMin: 3,
        xMax: 3,
        yMin: double.nan,
        yMax: double.infinity,
      );
      final p = degen.toPx(3, 0);
      expect(p.dx.isFinite, isTrue);
      expect(p.dy.isFinite, isTrue);

      expect(PlotViewport.niceTicks(4, 4), [4.0]);
      expect(PlotViewport.niceTicks(-1, 1), isNotEmpty);
      expect(PlotViewport.formatTick(0.0001), '1e-4');
      expect(PlotViewport.formatTick(-0.0), '0');
    });

    test('extractContourSegments returns finite segments on quadratic saddle',
        () {
      const nx = 12;
      const ny = 12;
      final grid = List.generate(ny + 1, (j) {
        final y = -2.0 + 4.0 * j / ny;
        return List.generate(nx + 1, (i) {
          final x = -2.0 + 4.0 * i / nx;
          return x * x + y * y;
        });
      });

      final segs = extractContourSegments(grid, -2, 2, -2, 2, 1.0);
      expect(segs, isNotEmpty);
      for (final (a, b) in segs) {
        expect(a.dx.isFinite && a.dy.isFinite, isTrue);
        expect(b.dx.isFinite && b.dy.isFinite, isTrue);
      }
    });

    test('rasterizeStrokesTo28x28 produces 784 normalized pixels', () {
      final empty = rasterizeStrokesTo28x28(
        const [],
        canvasSize: const Size(280, 280),
      );
      expect(empty.length, 784);
      expect(empty.every((v) => v == 0.0), isTrue);

      final cross = rasterizeStrokesTo28x28(
        const [
          [Offset(80, 140), Offset(200, 140)],
        ],
        canvasSize: const Size(280, 280),
      );
      expect(cross.length, 784);
      expect(cross[0], 0.0);
      expect(cross[14 * 28 + 14], greaterThan(0.8));
      for (final v in cross) {
        expect(v, inInclusiveRange(0.0, 1.0));
      }
    });
  });

  for (final viewport in const [Size(320, 568), Size(360, 780)]) {
    group('SimKit widgets & plotters at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        () {
      testWidgets('existing SimKit primitives compile and render cleanly',
          (tester) async {
        _setViewport(tester, viewport);
        await _withOverflowGuard(tester, () async {
          await tester.pumpWidget(
            _wrapBody(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SimPanel(
                    aspectRatio: 1.5,
                    caption: 'Preview',
                    child: SizedBox.expand(),
                  ),
                  const SizedBox(height: 8),
                  SimControls(
                    running: false,
                    onPlay: () {},
                    onStep: () {},
                    onReset: () {},
                  ),
                  const SizedBox(height: 8),
                  SimSlider(
                    label: 'Learning rate',
                    value: 0.05,
                    min: 0.01,
                    max: 0.5,
                    format: (v) => v.toStringAsFixed(2),
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 8),
                  SegmentPicker<String>(
                    items: const [
                      ('sgd', 'SGD', AppColors.maroon),
                      ('adam', 'Adam', AppColors.tip),
                    ],
                    value: 'sgd',
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 8),
                  const MetricRow([
                    Metric('Loss', '0.012'),
                    Metric('Epoch', '42'),
                  ]),
                  const SizedBox(height: 8),
                  const Sparkline(values: [1.0, 0.6, 0.3, 0.15]),
                  const SizedBox(height: 8),
                  const HintBanner('Drag vector tip or tap canvas.'),
                ],
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));
        });
      });

      testWidgets('SimCoordinatePlane & SimLinePlot render & handle taps',
          (tester) async {
        _setViewport(tester, viewport);
        Offset? planeTap;
        Offset? lineTap;

        await _withOverflowGuard(tester, () async {
          await tester.pumpWidget(
            _wrapBody(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SimCoordinatePlane(
                    xMin: -4,
                    xMax: 4,
                    yMin: -4,
                    yMax: 4,
                    interactivePanZoom: true,
                    gridTransform: (p) => [
                      Offset(p.dx - 2, p.dy - 2),
                      Offset(p.dx + 2, p.dy + 2),
                    ],
                    parallelogram: const [
                      Offset.zero,
                      Offset(2, 0.5),
                      Offset(2.5, 2.5),
                      Offset(0.5, 2),
                    ],
                    guideLines: const [
                      SimLineGuideSpec(
                        p1: Offset(-3, -3),
                        p2: Offset(3, 3),
                        color: Color(0xFF3DD6D0),
                        label: 'λ=2',
                      ),
                    ],
                    vectors: const [
                      SimVectorSpec(
                        to: Offset(2, 1),
                        color: Color(0xFFFF5D73),
                        label: 'v',
                        glow: true,
                      ),
                    ],
                    trajectories: const [
                      SimTrajectorySpec(
                        points: [Offset(-2, 2), Offset(-1, 1), Offset(0, 0)],
                        color: Color(0xFFFFC145),
                      ),
                    ],
                    markers: const [
                      SimPointMarker(
                        point: Offset(0, 0),
                        color: Colors.white,
                        glow: true,
                      ),
                    ],
                    onTapData: (pt) => planeTap = pt,
                  ),
                  const SizedBox(height: 12),
                  SimLinePlot(
                    xMin: -3,
                    xMax: 3,
                    series: [
                      SimSeriesSpec(
                        fn: (x) => math.exp(-0.5 * x * x),
                        color: AppColors.maroon,
                        fillOpacity: 0.12,
                      ),
                      const SimSeriesSpec(
                        points: [
                          Offset(-2, 0.2),
                          Offset(-1, 0.6),
                          null,
                          Offset(1, 0.6),
                          Offset(2, 0.2),
                        ],
                        color: AppColors.tip,
                        dashed: true,
                      ),
                    ],
                    bands: const [
                      SimShadedBandSpec.xRange(
                        from: -1,
                        to: 1,
                        color: Color(0x22990000),
                        fillUnderSeriesIndex: 0,
                      ),
                      SimShadedBandSpec.yRange(
                        from: 0.2,
                        to: 0.8,
                        color: Color(0x111A73E8),
                      ),
                    ],
                    refLines: const [
                      SimReferenceLineSpec.vertical(
                        value: 0,
                        color: AppColors.maroon,
                        label: 'μ=0',
                      ),
                    ],
                    scatters: const [
                      SimScatterSpec(
                        points: [Offset(0, 1.0)],
                        color: AppColors.gold,
                      ),
                    ],
                    onTapData: (pt) => lineTap = pt,
                  ),
                  const SizedBox(height: 12),
                  SimLinePlot(
                    xMin: 1,
                    xMax: 10,
                    logY: true,
                    series: const [
                      SimSeriesSpec(
                        points: [
                          Offset(1, 1.0),
                          Offset(3, 1e-3),
                          Offset(6, 1e-8),
                          Offset(10, 1e-14),
                        ],
                        color: AppColors.maroon,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));

          await tester.tap(find.byType(SimCoordinatePlane));
          await tester.pump();
          await tester.tap(find.byType(SimLinePlot).first);
          await tester.pump();
          expect(planeTap, isNotNull);
          expect(lineTap, isNotNull);
        });
      });

      testWidgets(
          'SimBarPlot, SimRankedBarList, SimContourPlot, grids & helpers render without overflow',
          (tester) async {
        _setViewport(tester, viewport);
        var rankedTapped = -1;
        var dotTapped = -1;
        var attnTapped = (-1, -1);
        var hiddenTapped = -1;

        final drawingController = SimDrawingController();
        addTearDown(drawingController.dispose);

        await _withOverflowGuard(tester, () async {
          await tester.pumpWidget(
            _wrapBody(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SimPlotCard(
                    title: 'Distribution & Metrics',
                    subtitle: 'Mobile responsive card',
                    badge: const Chip(label: Text('Live')),
                    legend: const SimLegend(
                      items: [
                        SimLegendItem('Histogram', AppColors.maroon),
                        SimLegendItem('Normal fit', AppColors.tip, dashed: true),
                      ],
                    ),
                    footer: const SimMetricWrap(
                      metrics: [
                        SimMetricWrapItem('Mean', '0.00'),
                        SimMetricWrapItem('Std Dev', '1.00'),
                        SimMetricWrapItem('Samples', '400'),
                        SimMetricWrapItem('Power', '84%'),
                      ],
                    ),
                    child: SimBarPlot(
                      barStyle: SimBarStyle.histogram,
                      bars: const [
                        SimBarItem(
                          xStart: -2,
                          xEnd: -1,
                          y: 0.15,
                          color: Color(0xFF990000),
                        ),
                        SimBarItem(
                          xStart: -1,
                          xEnd: 0,
                          y: 0.38,
                          color: Color(0xFF990000),
                        ),
                        SimBarItem(
                          xStart: 0,
                          xEnd: 1,
                          y: 0.36,
                          color: Color(0xFF990000),
                          highlighted: true,
                          highlightColor: AppColors.gold,
                        ),
                        SimBarItem(
                          xStart: 1,
                          xEnd: 2,
                          y: 0.11,
                          color: Color(0xFF990000),
                        ),
                      ],
                      overlays: [
                        SimSeriesSpec(
                          fn: (x) => 0.4 * math.exp(-0.5 * x * x),
                          color: AppColors.tip,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SimRankedBarList(
                    onTapItem: (idx) => rankedTapped = idx,
                    items: const [
                      SimRankedBarItem(
                        rank: 1,
                        label: 'Labrador_retriever_very_long_imagenet_label_name',
                        valueText: '62.4%',
                        fraction: 0.624,
                        color: AppColors.maroon,
                        selected: true,
                      ),
                      SimRankedBarItem(
                        rank: 2,
                        label: 'golden_retriever',
                        valueText: '24.1%',
                        fraction: 0.241,
                        color: AppColors.tip,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SimContourPlot(
                    xMin: -2,
                    xMax: 2,
                    yMin: -2,
                    yMax: 2,
                    nx: 20,
                    ny: 18,
                    field: (x, y) => x * x + 2 * y * y,
                    contourLevels: const [0.5, 1.5, 3.0],
                    startPoint: const Offset(-1.5, 1.2),
                    targetPoint: const Offset(0, 0),
                  ),
                  const SizedBox(height: 12),
                  SimHeatmapGrid(
                    rows: 15,
                    cols: 15,
                    values: List.generate(225, (i) => i / 224.0),
                    ramp: SimColorRamp.magma,
                  ),
                  const SizedBox(height: 12),
                  SimDotGrid(
                    rows: 20,
                    cols: 20,
                    onTapCell: (idx) => dotTapped = idx,
                    cells: List.generate(
                      400,
                      (i) => SimDotCell(
                        color: i.isEven ? AppColors.maroon : AppColors.tip,
                        ringColor: i == 0 ? AppColors.gold : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SimAttentionMatrix(
                    tokens: const [
                      '[CLS]',
                      'the',
                      'quick',
                      'fox',
                      '[MASK]',
                      'over',
                      'the',
                      'lazy',
                      'dog',
                      '[SEP]',
                      '[PAD]',
                      '[PAD]',
                    ],
                    matrix: List.generate(
                      12,
                      (r) => List.generate(12, (c) => r == c ? 0.8 : 0.05),
                    ),
                    onTapCell: (r, c) => attnTapped = (r, c),
                  ),
                  const SizedBox(height: 12),
                  SimNetworkGraph(
                    layers: const [
                      SimNetworkLayer(
                        title: 'Input',
                        nodes: [
                          SimNetworkNode(label: 'x1'),
                          SimNetworkNode(label: 'x2'),
                        ],
                      ),
                      SimNetworkLayer(
                        title: 'Hidden',
                        nodes: [
                          SimNetworkNode(label: 'h1', selected: true),
                          SimNetworkNode(label: 'h2'),
                          SimNetworkNode(label: 'h3'),
                          SimNetworkNode(label: 'h4'),
                        ],
                      ),
                      SimNetworkLayer(
                        title: 'Output',
                        nodes: [SimNetworkNode(label: 'ŷ')],
                      ),
                    ],
                    edges: const [
                      SimNetworkEdge(
                        fromLayer: 0,
                        fromIndex: 0,
                        toLayer: 1,
                        toIndex: 0,
                        weight: 1.8,
                      ),
                      SimNetworkEdge(
                        fromLayer: 0,
                        fromIndex: 1,
                        toLayer: 1,
                        toIndex: 1,
                        weight: -1.2,
                      ),
                      SimNetworkEdge(
                        fromLayer: 1,
                        fromIndex: 0,
                        toLayer: 2,
                        toIndex: 0,
                        weight: 2.1,
                      ),
                    ],
                    onTapNode: (l, n) {
                      if (l == 1) hiddenTapped = n;
                    },
                  ),
                  const SizedBox(height: 12),
                  SimDrawingPad(controller: drawingController),
                ],
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));

          await tester.tap(find.textContaining('Labrador_retriever'));
          await tester.pump();
          expect(rankedTapped, 0);

          await tester.ensureVisible(find.byType(SimDotGrid));
          await tester.tap(find.byType(SimDotGrid));
          await tester.pump();
          expect(dotTapped, greaterThanOrEqualTo(0));

          await tester.ensureVisible(find.byType(SimAttentionMatrix));
          await tester.tap(find.byType(SimAttentionMatrix));
          await tester.pump();
          expect(attnTapped.$1, greaterThanOrEqualTo(0));

          await tester.ensureVisible(find.text('h1'));
          await tester.tap(find.text('h1'));
          await tester.pump();
          expect(hiddenTapped, 0);

          await tester.ensureVisible(find.byType(SimDrawingPad));
          final box = tester.getRect(find.byType(SimDrawingPad));
          await tester.dragFrom(box.center - const Offset(30, 0), const Offset(60, 0));
          await tester.pump();
          expect(drawingController.hasDrawing, isTrue);
          final raster = drawingController.toGrayscale28x28();
          expect(raster.length, 784);
          expect(raster.any((v) => v > 0.5), isTrue);
          drawingController.clear();
          expect(drawingController.hasDrawing, isFalse);
        });
      });
    });
  }

  group('SimPlotters edge-case & hardening tests', () {
    testWidgets('empty data lists render safely without exceptions or overflows',
        (tester) async {
      _setViewport(tester, const Size(320, 568));
      await _withOverflowGuard(tester, () async {
        await tester.pumpWidget(
          _wrapBody(
            const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SimLinePlot(xMin: 0, xMax: 1, series: []),
                SizedBox(height: 8),
                SimBarPlot(bars: []),
                SizedBox(height: 8),
                SimHeatmapGrid(rows: 0, cols: 0, values: []),
                SizedBox(height: 8),
                SimAttentionMatrix(tokens: [], matrix: []),
                SizedBox(height: 8),
                SimNetworkGraph(layers: [], edges: []),
                SizedBox(height: 8),
                SimMetricWrap(metrics: []),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
      });
    });

    testWidgets(
        'SimLinePlot handles logY with non-positive/NaN values, envelope band, and non-finite refLines',
        (tester) async {
      _setViewport(tester, const Size(320, 568));
      await _withOverflowGuard(tester, () async {
        await tester.pumpWidget(
          _wrapBody(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SimLinePlot(
                  xMin: 0,
                  xMax: 5,
                  logY: true,
                  series: const [
                    SimSeriesSpec(
                      points: [
                        Offset(0, 1.0),
                        Offset(1, 0.0),
                        Offset(2, -1.0),
                        Offset(3, double.nan),
                        Offset(4, 1e-4),
                        Offset(5, 1e-8),
                      ],
                      color: AppColors.maroon,
                      fillOpacity: 0.2,
                    ),
                  ],
                  bands: const [
                    SimShadedBandSpec.xRange(
                      from: 0,
                      to: 2,
                      color: Color(0x22990000),
                      fillUnderSeriesIndex: 0,
                    ),
                    SimShadedBandSpec.envelope(
                      points: [
                        (0, 1e-2, 1.0),
                        (2, double.nan, 0.5),
                        (4, 1e-6, 1e-2),
                        (5, 1e-9, 1e-3),
                      ],
                      color: Color(0x221A73E8),
                    ),
                  ],
                  refLines: const [
                    SimReferenceLineSpec.horizontal(
                      value: double.nan,
                      color: AppColors.maroon,
                      label: 'bad',
                    ),
                    SimReferenceLineSpec.vertical(
                      value: double.infinity,
                      color: AppColors.tip,
                    ),
                    SimReferenceLineSpec.horizontal(
                      value: 1e-3,
                      color: AppColors.tip,
                      label: '1e-3',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SimLinePlot(
                  xMin: double.nan,
                  xMax: double.infinity,
                  series: [
                    SimSeriesSpec(
                      fn: (x) => x * x,
                      color: AppColors.maroon,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
      });
    });

    testWidgets('SimBarPlot bars and stems styles tolerate NaN bar values',
        (tester) async {
      _setViewport(tester, const Size(320, 568));
      await _withOverflowGuard(tester, () async {
        await tester.pumpWidget(
          _wrapBody(
            const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SimBarPlot(
                  barStyle: SimBarStyle.bars,
                  bars: [
                    SimBarItem(
                      xStart: 0,
                      xEnd: 1,
                      y: 2.5,
                      color: AppColors.maroon,
                    ),
                    SimBarItem(
                      xStart: double.nan,
                      xEnd: 2,
                      y: 1.5,
                      color: AppColors.maroon,
                    ),
                    SimBarItem(
                      xStart: 2,
                      xEnd: 3,
                      y: double.nan,
                      color: AppColors.tip,
                    ),
                  ],
                ),
                SizedBox(height: 8),
                SimBarPlot(
                  barStyle: SimBarStyle.stems,
                  bars: [
                    SimBarItem(
                      xStart: 0,
                      xEnd: 1,
                      y: 0.4,
                      color: AppColors.tip,
                    ),
                    SimBarItem(
                      xStart: 1,
                      xEnd: 2,
                      y: double.infinity,
                      color: AppColors.tip,
                    ),
                    SimBarItem(
                      xStart: 2,
                      xEnd: 3,
                      y: 0.8,
                      color: AppColors.maroon,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
      });
    });

    testWidgets(
        'SimDotGrid tap accuracy near edges respects inner padded box',
        (tester) async {
      _setViewport(tester, const Size(360, 780));
      final tapped = <int>[];
      await _withOverflowGuard(tester, () async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 214,
                  height: 214,
                  child: SimDotGrid(
                    rows: 4,
                    cols: 4,
                    onTapCell: tapped.add,
                    cells: List.generate(
                      16,
                      (_) => const SimDotCell(color: AppColors.maroon),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final paintRect = tester.getRect(
          find.descendant(
            of: find.byType(SimDotGrid),
            matching: find.byType(CustomPaint),
          ),
        );
        // Tap inside top-left cell (cell 0) and bottom-right cell (cell 15)
        await tester.tapAt(paintRect.topLeft + const Offset(4, 4));
        await tester.pump();
        await tester.tapAt(paintRect.bottomRight - const Offset(4, 4));
        await tester.pump();
        expect(tapped, [0, 15]);
      });
    });

    testWidgets(
        'Compact Size(80, 60) render of SimLinePlot & SimCoordinatePlane and long SimLegend / wide SimAttentionMatrix do not throw or overflow',
        (tester) async {
      _setViewport(tester, const Size(320, 568));
      await _withOverflowGuard(tester, () async {
        await tester.pumpWidget(
          _wrapBody(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(
                  width: 80,
                  height: 60,
                  child: SimLinePlot(
                    xMin: 0,
                    xMax: 10,
                    aspectRatio: 80 / 60,
                    series: [
                      SimSeriesSpec(
                        points: [Offset(0, 0), Offset(10, 1)],
                        color: AppColors.maroon,
                      ),
                    ],
                    refLines: [
                      SimReferenceLineSpec.vertical(
                        value: 5,
                        color: AppColors.maroon,
                        label: 'mid',
                      ),
                      SimReferenceLineSpec.horizontal(
                        value: 0.5,
                        color: AppColors.tip,
                        label: 'half',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: 80,
                  height: 60,
                  child: SimCoordinatePlane(
                    xMin: -1000,
                    xMax: 1000,
                    yMin: -1000,
                    yMax: 1000,
                    aspectRatio: 80 / 60,
                    gridTransform: (p) => [
                      Offset(p.dx - 10, p.dy - 10),
                      Offset(p.dx + 10, p.dy + 10),
                    ],
                    vectors: const [
                      SimVectorSpec(
                        to: Offset(500, 500),
                        color: AppColors.maroon,
                        label: 'v1',
                      ),
                      SimVectorSpec(
                        to: Offset(double.nan, 0),
                        color: AppColors.tip,
                        label: 'nan',
                      ),
                    ],
                    markers: const [
                      SimPointMarker(
                        point: Offset(0, 0),
                        color: Colors.white,
                        label: 'origin',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const SimLegend(
                  items: [
                    SimLegendItem(
                      'Extremely long legend item label that must ellipsize cleanly inside a 280px mobile card width without RenderFlex overflow',
                      AppColors.maroon,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SimAttentionMatrix(
                  tokens: List.generate(20, (i) => 't$i'),
                  matrix: List.generate(
                    20,
                    (r) => List.generate(20, (c) => r == c ? 0.9 : 0.02),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
      });
    });
  });
}
