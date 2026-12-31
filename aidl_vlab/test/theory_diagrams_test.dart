import 'package:aidl_vlab/widgets/theory_diagrams.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in const [Size(320, 568), Size(412, 915)]) {
    testWidgets('all MA theory diagrams render cleanly at ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (final id in theoryDiagramSpecs.keys) ...[
                    TheoryDiagramCard(diagramId: id),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(theoryDiagramSpecs.length, 29);
      expect(tester.takeException(), isNull);
    });
  }
}
