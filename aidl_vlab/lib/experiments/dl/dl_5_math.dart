import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../services/tflite_service.dart';

const dl5CanvasSize = 280;
const dl5InputSize = 28;
const dl5StrokeWidth = 19;

enum Dl5Task { digit, shape }

class Dl5ModelChoice {
  final String id;
  final String name;
  final String description;
  final Dl5Task task;
  final String assetPath;
  final List<String> classes;

  const Dl5ModelChoice({
    required this.id,
    required this.name,
    required this.description,
    required this.task,
    required this.assetPath,
    required this.classes,
  });
}

const dl5Models = <Dl5ModelChoice>[
  Dl5ModelChoice(
    id: 'digit-c1',
    name: 'CNN-C1',
    description: 'Basic CNN with one convolutional feature stage.',
    task: Dl5Task.digit,
    assetPath: 'assets/models/dl7/dl7_digit_c1.tflite',
    classes: ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'],
  ),
  Dl5ModelChoice(
    id: 'digit-c2',
    name: 'CNN-C2',
    description: 'Deeper CNN with additional feature extraction.',
    task: Dl5Task.digit,
    assetPath: 'assets/models/dl7/dl7_digit_c2.tflite',
    classes: ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'],
  ),
  Dl5ModelChoice(
    id: 'digit-c3',
    name: 'CNN-C3',
    description: 'Deeper CNN with multiple feature extraction stages.',
    task: Dl5Task.digit,
    assetPath: 'assets/models/dl7/dl7_digit_c3.tflite',
    classes: ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'],
  ),
  Dl5ModelChoice(
    id: 'shape-c2',
    name: 'Shape CNN-C2',
    description: 'CNN classifier trained to recognize three shapes.',
    task: Dl5Task.shape,
    assetPath: 'assets/models/dl7/dl7_shape_c2.tflite',
    classes: ['Circle', 'Square', 'Triangle'],
  ),
];

class Dl5Point {
  final double x;
  final double y;

  const Dl5Point(this.x, this.y);
}

class Dl5Prediction {
  final String label;
  final double score;

  const Dl5Prediction({required this.label, required this.score});
}

class Dl5FeatureMap {
  final String name;
  final List<int> shape;
  final List<double> spatialValues;
  final int width;
  final int height;
  final int channels;

  const Dl5FeatureMap({
    required this.name,
    required this.shape,
    required this.spatialValues,
    required this.width,
    required this.height,
    required this.channels,
  });
}

class Dl5InferenceResult {
  final List<Dl5Prediction> predictions;
  final List<Dl5FeatureMap> featureMaps;

  const Dl5InferenceResult({
    required this.predictions,
    required this.featureMaps,
  });
}

Float32List preprocessDl5Strokes(List<List<Dl5Point>> strokes) {
  final canvas = img.Image(
    width: dl5CanvasSize,
    height: dl5CanvasSize,
    numChannels: 3,
  );
  img.fill(canvas, color: img.ColorRgb8(0, 0, 0));
  final white = img.ColorRgb8(255, 255, 255);

  for (final stroke in strokes) {
    if (stroke.isEmpty) continue;
    final points = stroke.map(_toCanvasPoint).toList(growable: false);
    if (points.length == 1) {
      _drawDot(canvas, points.single.$1, points.single.$2);
      continue;
    }
    for (var index = 1; index < points.length; index++) {
      final start = points[index - 1];
      final end = points[index];
      img.drawLine(
        canvas,
        x1: start.$1,
        y1: start.$2,
        x2: end.$1,
        y2: end.$2,
        color: white,
        thickness: dl5StrokeWidth,
      );
    }
  }

  final resized = img.copyResize(
    canvas,
    width: dl5InputSize,
    height: dl5InputSize,
    interpolation: img.Interpolation.linear,
  );
  final input = Float32List(dl5InputSize * dl5InputSize);
  var index = 0;
  for (var y = 0; y < dl5InputSize; y++) {
    for (var x = 0; x < dl5InputSize; x++) {
      final pixel = resized.getPixel(x, y);
      input[index++] =
          (pixel.r.toDouble() + pixel.g.toDouble() + pixel.b.toDouble()) /
          (3 * 255);
    }
  }
  return input;
}

void _drawDot(img.Image canvas, int centerX, int centerY) {
  final radius = dl5StrokeWidth / 2;
  final radiusSquared = radius * radius;
  final minX = math.max(0, (centerX - radius).floor());
  final maxX = math.min(dl5CanvasSize - 1, (centerX + radius).ceil());
  final minY = math.max(0, (centerY - radius).floor());
  final maxY = math.min(dl5CanvasSize - 1, (centerY + radius).ceil());
  for (var y = minY; y <= maxY; y++) {
    for (var x = minX; x <= maxX; x++) {
      final dx = x - centerX;
      final dy = y - centerY;
      if (dx * dx + dy * dy <= radiusSquared) {
        canvas.setPixelRgb(x, y, 255, 255, 255);
      }
    }
  }
}

(int, int) _toCanvasPoint(Dl5Point point) {
  final x = (point.x.clamp(0, 1) * (dl5CanvasSize - 1)).round();
  final y = (point.y.clamp(0, 1) * (dl5CanvasSize - 1)).round();
  return (x, y);
}

Dl5InferenceResult parseDl5Outputs(
  List<TfliteTensorOutput> outputs,
  Dl5ModelChoice model,
) {
  List<double>? classScores;
  final featureMaps = <Dl5FeatureMap>[];
  for (final output in outputs) {
    final shape = output.shape;
    if (shape.length == 4 && shape.every((dimension) => dimension > 0)) {
      final batch = shape[0];
      final height = shape[1];
      final width = shape[2];
      final channels = shape[3];
      final expectedValues = batch * height * width * channels;
      if (output.data.length != expectedValues) {
        throw StateError(
          'Feature tensor ${output.name} shape $shape requires '
          '$expectedValues values; received ${output.data.length}.',
        );
      }
      if (output.data.any((value) => !value.isFinite)) {
        throw StateError(
          'Feature tensor ${output.name} contains non-finite values.',
        );
      }
      final spatialValues = List<double>.filled(height * width, 0);
      for (var pixel = 0; pixel < height * width; pixel++) {
        var channelSum = 0.0;
        for (var channel = 0; channel < channels; channel++) {
          channelSum += output.data[pixel * channels + channel];
        }
        spatialValues[pixel] = channelSum / channels;
      }
      featureMaps.add(
        Dl5FeatureMap(
          name: output.name,
          shape: List.unmodifiable(shape),
          spatialValues: List.unmodifiable(spatialValues),
          width: width,
          height: height,
          channels: channels,
        ),
      );
    } else if (shape.length == 2 && shape.last == model.classes.length) {
      if (shape.first != 1 || output.data.length != model.classes.length) {
        throw StateError(
          'Classification tensor ${output.name} must contain one batch '
          'of ${model.classes.length} scores.',
        );
      }
      if (output.data.any((value) => !value.isFinite)) {
        throw StateError('Classification output contains non-finite scores.');
      }
      if (classScores != null) {
        throw StateError('The model returned multiple class-score outputs.');
      }
      classScores = output.data;
    }
  }

  if (classScores == null) {
    throw StateError(
      'Could not identify the ${model.classes.length}-class prediction output.',
    );
  }
  final predictions = List<Dl5Prediction>.generate(
    model.classes.length,
    (index) =>
        Dl5Prediction(label: model.classes[index], score: classScores![index]),
  )..sort((a, b) => b.score.compareTo(a.score));

  return Dl5InferenceResult(
    predictions: List.unmodifiable(predictions),
    featureMaps: List.unmodifiable(featureMaps),
  );
}
