import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import '../../services/tflite_service.dart';

const dl4ModelPath = 'assets/models/dl6/dl6_mobilenetv2_fp16.tflite';
const dl4LabelsPath = 'assets/data/dl6/dl6_imagenet_labels.json';
const dl4ImageRoot = 'assets/data/dl6/dl6_samples/';
const dl4SampleCount = 20;
const dl4InputSize = 224;

class Dl4Prediction {
  final int index;
  final String label;
  final double score;

  const Dl4Prediction({
    required this.index,
    required this.label,
    required this.score,
  });
}

class Dl4FeatureMap {
  final String name;
  final List<int> shape;
  final List<double> spatialValues;
  final int width;
  final int height;
  final int channels;
  final double mean;
  final double max;

  const Dl4FeatureMap({
    required this.name,
    required this.shape,
    required this.spatialValues,
    required this.width,
    required this.height,
    required this.channels,
    required this.mean,
    required this.max,
  });
}

class Dl4InferenceResult {
  final List<Dl4Prediction> predictions;
  final List<Dl4FeatureMap> featureMaps;

  const Dl4InferenceResult({
    required this.predictions,
    required this.featureMaps,
  });
}

Future<List<String>> loadDl4Labels() async {
  final content = await rootBundle.loadString(dl4LabelsPath);
  final decoded = jsonDecode(content);
  final labels = _extractLabels(decoded);
  if (labels.length != 1000 || labels.any((label) => label.trim().isEmpty)) {
    throw FormatException(
      'Expected 1000 non-empty ImageNet labels in $dl4LabelsPath; '
      'found ${labels.length}.',
    );
  }
  return List.unmodifiable(labels);
}

List<String> _extractLabels(Object? data) {
  if (data is List<dynamic>) {
    return data
        .map((item) {
          if (item is String) return item;
          if (item is Map<String, dynamic>) {
            final label = item['label'] ?? item['name'] ?? item['class'];
            return label?.toString() ?? '';
          }
          return item.toString();
        })
        .toList(growable: false);
  }
  if (data is Map<String, dynamic>) {
    final possible =
        data['labels'] ?? data['classes'] ?? data['imagenet_labels'];
    if (possible is List<dynamic>) return _extractLabels(possible);
    final indexedEntries = data.entries.toList();
    if (indexedEntries.every((entry) => int.tryParse(entry.key) != null)) {
      indexedEntries.sort(
        (a, b) => int.parse(a.key).compareTo(int.parse(b.key)),
      );
    }
    return indexedEntries.map((entry) => entry.value.toString()).toList();
  }
  throw const FormatException(
    'ImageNet label data must be an array or object.',
  );
}

Float32List preprocessDl4Image(Uint8List encodedImage) {
  final decoded = img.decodeImage(encodedImage);
  if (decoded == null) {
    throw const FormatException('Could not decode the selected sample image.');
  }
  final cropSize = math.min(decoded.width, decoded.height);
  if (cropSize <= 0) {
    throw const FormatException('The selected sample image has no pixels.');
  }
  final cropX = (decoded.width - cropSize) ~/ 2;
  final cropY = (decoded.height - cropSize) ~/ 2;
  final cropped = img.copyCrop(
    decoded,
    x: cropX,
    y: cropY,
    width: cropSize,
    height: cropSize,
  );
  final resized = img.copyResize(
    cropped,
    width: dl4InputSize,
    height: dl4InputSize,
    interpolation: img.Interpolation.linear,
  );

  final values = Float32List(dl4InputSize * dl4InputSize * 3);
  var offset = 0;
  for (var y = 0; y < dl4InputSize; y++) {
    for (var x = 0; x < dl4InputSize; x++) {
      final pixel = resized.getPixel(x, y);
      values[offset++] = pixel.r.toDouble();
      values[offset++] = pixel.g.toDouble();
      values[offset++] = pixel.b.toDouble();
    }
  }
  return values;
}

Dl4InferenceResult parseDl4Outputs(
  List<TfliteTensorOutput> outputs,
  List<String> labels,
) {
  if (labels.length != 1000) {
    throw ArgumentError.value(labels.length, 'labels', 'Expected 1000 labels.');
  }

  final featureMaps = <Dl4FeatureMap>[];
  List<double>? classScores;
  for (final output in outputs) {
    final shape = output.shape;
    if (shape.length == 4 && shape.every((dimension) => dimension > 0)) {
      final height = shape[1];
      final width = shape[2];
      final channels = shape[3];
      final expectedValues = shape[0] * height * width * channels;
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
      var total = 0.0;
      var maximum = double.negativeInfinity;
      for (var pixel = 0; pixel < height * width; pixel++) {
        var channelSum = 0.0;
        for (var channel = 0; channel < channels; channel++) {
          final value = output.data[pixel * channels + channel];
          channelSum += value;
          total += value;
          maximum = math.max(maximum, value);
        }
        spatialValues[pixel] = channelSum / channels;
      }
      featureMaps.add(
        Dl4FeatureMap(
          name: output.name,
          shape: List.unmodifiable(shape),
          spatialValues: List.unmodifiable(spatialValues),
          width: width,
          height: height,
          channels: channels,
          mean: total / output.data.length,
          max: maximum,
        ),
      );
    } else if (shape.length == 2 && shape.last == 1000) {
      if (output.data.length != 1000) {
        throw StateError(
          'Classification tensor ${output.name} must contain 1000 values.',
        );
      }
      if (output.data.any((value) => !value.isFinite)) {
        throw StateError('Classification output contains non-finite scores.');
      }
      if (classScores != null) {
        throw StateError('The model returned multiple 1000-class outputs.');
      }
      classScores = output.data;
    }
  }

  if (classScores == null) {
    throw StateError('Could not identify the 1000-class prediction output.');
  }
  if (featureMaps.isEmpty) {
    throw StateError('The model returned no intermediate feature maps.');
  }

  final ranked = List<Dl4Prediction>.generate(
    classScores.length,
    (index) => Dl4Prediction(
      index: index,
      label: labels[index],
      score: classScores![index],
    ),
  )..sort((a, b) => b.score.compareTo(a.score));

  return Dl4InferenceResult(
    predictions: List.unmodifiable(ranked.take(5)),
    featureMaps: List.unmodifiable(featureMaps),
  );
}

String dl4SampleAsset(int index) {
  if (index < 0 || index >= dl4SampleCount) {
    throw RangeError.range(index, 0, dl4SampleCount - 1, 'index');
  }
  return '$dl4ImageRoot${(index + 1).toString().padLeft(2, '0')}.jpg';
}
