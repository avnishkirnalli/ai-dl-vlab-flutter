import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// Output tensor returned by [TfliteService.run].
class TfliteTensorOutput {
  final String name;
  final List<int> shape;
  final List<double> data;

  const TfliteTensorOutput({
    required this.name,
    required this.shape,
    required this.data,
  });

  /// Returns true when [shape] matches [expected] element-for-element.
  bool hasShape(List<int> expected) {
    if (shape.length != expected.length) return false;
    for (var i = 0; i < shape.length; i++) {
      if (shape[i] != expected[i]) return false;
    }
    return true;
  }

  /// True for non-empty 4D NHWC feature-map tensors `[N, H, W, C]`.
  bool get is4DFeatureMap =>
      shape.length == 4 &&
      shape[0] > 0 &&
      shape[1] > 0 &&
      shape[2] > 0 &&
      shape[3] > 0;
}

/// Abstract inference service so widget tests can inject a deterministic stub
/// while production builds execute real `.tflite` models via [LiveTfliteService].
abstract class TfliteService {
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input);
  void release(String assetPath);
  void dispose();
}

/// Inherited dependency scope providing a [TfliteService] down the widget tree.
class TfliteServiceScope extends InheritedWidget {
  final TfliteService service;

  const TfliteServiceScope({
    super.key,
    required this.service,
    required super.child,
  });

  static TfliteService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TfliteServiceScope>()?.service;

  static TfliteService of(BuildContext context) {
    final service = maybeOf(context);
    if (service == null) {
      throw StateError('No TfliteServiceScope found in BuildContext.');
    }
    return service;
  }

  static TfliteService read(BuildContext context) {
    final service =
        context.getInheritedWidgetOfExactType<TfliteServiceScope>()?.service;
    if (service == null) {
      throw StateError('No TfliteServiceScope found in BuildContext.');
    }
    return service;
  }

  @override
  bool updateShouldNotify(TfliteServiceScope oldWidget) =>
      service != oldWidget.service;
}

/// Production [TfliteService] backed by `package:tflite_flutter`.
///
/// Defers all native FFI calls until [run] is invoked so constructing an
/// instance on host platforms without `libtensorflowlite_c` is safe.
class LiveTfliteService implements TfliteService {
  final int threads;
  final Map<String, Interpreter> _interpreters = {};
  final Map<String, Future<Interpreter>> _loading = {};
  final Map<String, Future<void>> _queues = {};
  final Map<String, int> _epochs = {};
  bool _disposed = false;

  LiveTfliteService({this.threads = 2});

  @override
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input) {
    if (_disposed) {
      return Future.error(
        StateError('LiveTfliteService has already been disposed.'),
      );
    }
    return _enqueue(assetPath, () async {
      if (_disposed) {
        throw StateError('LiveTfliteService has already been disposed.');
      }
      final interpreter = await _getOrLoadInterpreter(assetPath);
      final inputTensor = interpreter.getInputTensor(0);
      final packedBytes = packInputBytes(
        input,
        inputTensor.type,
        inputTensor.shape,
      );
      interpreter.runInference([packedBytes]);

      final outputTensors = interpreter.getOutputTensors();
      final outputs = <TfliteTensorOutput>[];
      for (final tensor in outputTensors) {
        final rawBytes = Uint8List.fromList(tensor.data);
        outputs.add(
          decodeOutputTensor(
            name: tensor.name,
            shape: List<int>.unmodifiable(tensor.shape),
            type: tensor.type,
            rawBytes: rawBytes,
          ),
        );
      }
      return outputs;
    });
  }

  Future<T> _enqueue<T>(String assetPath, Future<T> Function() action) {
    final prev = _queues[assetPath] ?? Future<void>.value();
    final completer = Completer<T>();
    final next = prev
        .catchError((Object _) {})
        .then((_) async {
          try {
            completer.complete(await action());
          } catch (e, st) {
            completer.completeError(e, st);
          }
        });
    _queues[assetPath] = next;
    next.whenComplete(() {
      if (identical(_queues[assetPath], next)) {
        _queues.remove(assetPath);
      }
    });
    return completer.future;
  }

  Future<Interpreter> _getOrLoadInterpreter(String assetPath) {
    final existing = _interpreters[assetPath];
    if (existing != null) return Future.value(existing);

    final inflight = _loading[assetPath];
    if (inflight != null) return inflight;

    final epoch = _epochs[assetPath] ?? 0;
    final options = InterpreterOptions()..threads = threads;
    final future = Interpreter.fromAsset(assetPath, options: options)
        .then((interpreter) {
          if (_disposed || (_epochs[assetPath] ?? 0) != epoch) {
            interpreter.close();
            throw StateError(
              'Model $assetPath was released or service disposed while loading.',
            );
          }
          _interpreters[assetPath] = interpreter;
          return interpreter;
        })
        .whenComplete(() {
          _loading.remove(assetPath);
        });

    _loading[assetPath] = future;
    return future;
  }

  @override
  void release(String assetPath) {
    _epochs[assetPath] = (_epochs[assetPath] ?? 0) + 1;
    _loading.remove(assetPath);
    final interpreter = _interpreters.remove(assetPath);
    interpreter?.close();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final key in _interpreters.keys.toList()) {
      _epochs[key] = (_epochs[key] ?? 0) + 1;
    }
    for (final interpreter in _interpreters.values) {
      interpreter.close();
    }
    _interpreters.clear();
    _loading.clear();
    _queues.clear();
  }

  /// Packs a Dart tensor input ([Float32List], [Int32List], [Uint8List],
  /// [ByteBuffer], or flat/nested `List`/`Iterable` of `num`) into raw
  /// little-endian bytes matching [type] and [expectedShape].
  @visibleForTesting
  static Uint8List packInputBytes(
    Object input,
    TensorType type,
    List<int> expectedShape,
  ) {
    final expectedCount = _elementCount(expectedShape);
    final elemBytes = _bytesPerElement(type);

    if (input is Uint8List) {
      final expectedBytes = expectedCount * elemBytes;
      if (input.lengthInBytes != expectedBytes) {
        throw ArgumentError(
          'Expected $expectedBytes bytes for shape $expectedShape ($type), '
          'got ${input.lengthInBytes}.',
        );
      }
      return input;
    }

    if (input is ByteBuffer) {
      final expectedBytes = expectedCount * elemBytes;
      if (input.lengthInBytes != expectedBytes) {
        throw ArgumentError(
          'Expected $expectedBytes bytes for shape $expectedShape ($type), '
          'got ${input.lengthInBytes}.',
        );
      }
      return input.asUint8List();
    }

    if (type == TensorType.float32 && input is Float32List) {
      if (input.length != expectedCount) {
        throw ArgumentError(
          'Expected $expectedCount elements for shape $expectedShape, '
          'got ${input.length}.',
        );
      }
      return input.buffer.asUint8List(input.offsetInBytes, input.lengthInBytes);
    }

    if (type == TensorType.int32 && input is Int32List) {
      if (input.length != expectedCount) {
        throw ArgumentError(
          'Expected $expectedCount elements for shape $expectedShape, '
          'got ${input.length}.',
        );
      }
      return input.buffer.asUint8List(input.offsetInBytes, input.lengthInBytes);
    }

    if (type == TensorType.int8 && input is Int8List) {
      if (input.length != expectedCount) {
        throw ArgumentError(
          'Expected $expectedCount elements for shape $expectedShape, '
          'got ${input.length}.',
        );
      }
      return input.buffer.asUint8List(input.offsetInBytes, input.lengthInBytes);
    }

    if (type == TensorType.int64 && input is Int64List) {
      if (input.length != expectedCount) {
        throw ArgumentError(
          'Expected $expectedCount elements for shape $expectedShape, '
          'got ${input.length}.',
        );
      }
      return input.buffer.asUint8List(input.offsetInBytes, input.lengthInBytes);
    }

    final flat = <num>[];
    _flattenNumbers(input, flat);
    if (flat.length != expectedCount) {
      throw ArgumentError(
        'Expected $expectedCount elements for shape $expectedShape, '
        'got ${flat.length}.',
      );
    }

    switch (type) {
      case TensorType.float32:
        final f32 = Float32List(expectedCount);
        for (var i = 0; i < expectedCount; i++) {
          f32[i] = flat[i].toDouble();
        }
        return f32.buffer.asUint8List();
      case TensorType.int32:
        final i32 = Int32List(expectedCount);
        for (var i = 0; i < expectedCount; i++) {
          i32[i] = flat[i].toInt();
        }
        return i32.buffer.asUint8List();
      case TensorType.uint8:
        final u8 = Uint8List(expectedCount);
        for (var i = 0; i < expectedCount; i++) {
          u8[i] = flat[i].toInt().clamp(0, 255);
        }
        return u8;
      case TensorType.int8:
        final i8 = Int8List(expectedCount);
        for (var i = 0; i < expectedCount; i++) {
          i8[i] = flat[i].toInt().clamp(-128, 127);
        }
        return i8.buffer.asUint8List();
      case TensorType.int64:
        final bd = ByteData(expectedCount * 8);
        for (var i = 0; i < expectedCount; i++) {
          bd.setInt64(i * 8, flat[i].toInt(), Endian.little);
        }
        return bd.buffer.asUint8List();
      case TensorType.float16:
        final bd = ByteData(expectedCount * 2);
        for (var i = 0; i < expectedCount; i++) {
          bd.setUint16(i * 2, _doubleToFloat16(flat[i].toDouble()), Endian.little);
        }
        return bd.buffer.asUint8List();
      default:
        throw ArgumentError('Unsupported TFLite input tensor type: $type');
    }
  }

  /// Decodes raw little-endian bytes from an output tensor into [TfliteTensorOutput].
  @visibleForTesting
  static TfliteTensorOutput decodeOutputTensor({
    required String name,
    required List<int> shape,
    required TensorType type,
    required Uint8List rawBytes,
  }) {
    final elemBytes = _bytesPerElement(type);
    final elemCount = shape.isEmpty
        ? rawBytes.lengthInBytes ~/ elemBytes
        : _elementCount(shape);
    final requiredBytes = elemCount * elemBytes;
    if (rawBytes.lengthInBytes < requiredBytes) {
      throw ArgumentError(
        'Output tensor $name ($type, shape $shape) expected at least '
        '$requiredBytes bytes, got ${rawBytes.lengthInBytes}.',
      );
    }

    final bd = ByteData.sublistView(rawBytes);
    switch (type) {
      case TensorType.float32:
        final out = Float32List(elemCount);
        for (var i = 0; i < elemCount; i++) {
          out[i] = bd.getFloat32(i * 4, Endian.little);
        }
        return TfliteTensorOutput(
          name: name,
          shape: List<int>.unmodifiable(shape),
          data: out,
        );
      case TensorType.float16:
        final out = Float32List(elemCount);
        for (var i = 0; i < elemCount; i++) {
          out[i] = _float16ToDouble(bd.getUint16(i * 2, Endian.little));
        }
        return TfliteTensorOutput(
          name: name,
          shape: List<int>.unmodifiable(shape),
          data: out,
        );
      case TensorType.int32:
        final out = List<double>.filled(elemCount, 0.0);
        for (var i = 0; i < elemCount; i++) {
          out[i] = bd.getInt32(i * 4, Endian.little).toDouble();
        }
        return TfliteTensorOutput(
          name: name,
          shape: List<int>.unmodifiable(shape),
          data: out,
        );
      case TensorType.uint8:
        final out = List<double>.filled(elemCount, 0.0);
        for (var i = 0; i < elemCount; i++) {
          out[i] = rawBytes[i].toDouble();
        }
        return TfliteTensorOutput(
          name: name,
          shape: List<int>.unmodifiable(shape),
          data: out,
        );
      case TensorType.int8:
        final out = List<double>.filled(elemCount, 0.0);
        for (var i = 0; i < elemCount; i++) {
          out[i] = bd.getInt8(i).toDouble();
        }
        return TfliteTensorOutput(
          name: name,
          shape: List<int>.unmodifiable(shape),
          data: out,
        );
      case TensorType.int64:
        final out = List<double>.filled(elemCount, 0.0);
        for (var i = 0; i < elemCount; i++) {
          out[i] = bd.getInt64(i * 8, Endian.little).toDouble();
        }
        return TfliteTensorOutput(
          name: name,
          shape: List<int>.unmodifiable(shape),
          data: out,
        );
      default:
        throw UnsupportedError('Unsupported TFLite output tensor type: $type');
    }
  }

  static int _elementCount(List<int> shape) {
    if (shape.isEmpty) return 1;
    var count = 1;
    for (final dim in shape) {
      if (dim < 0) {
        throw ArgumentError('Dynamic/negative tensor dimension in shape: $shape');
      }
      count *= dim;
    }
    return count;
  }

  static int _bytesPerElement(TensorType type) {
    switch (type) {
      case TensorType.float32:
      case TensorType.int32:
        return 4;
      case TensorType.float16:
        return 2;
      case TensorType.uint8:
      case TensorType.int8:
        return 1;
      case TensorType.int64:
        return 8;
      default:
        throw ArgumentError('Unsupported tensor type: $type');
    }
  }

  static void _flattenNumbers(Object? node, List<num> out) {
    if (node is num) {
      out.add(node);
      return;
    }
    if (node is Iterable) {
      for (final item in node) {
        _flattenNumbers(item, out);
      }
      return;
    }
    throw ArgumentError(
      'Unsupported TFLite input element type: ${node.runtimeType}',
    );
  }

  static double _float16ToDouble(int bits) {
    final sign = (bits & 0x8000) != 0 ? -1.0 : 1.0;
    final exp = (bits >> 10) & 0x1F;
    final frac = bits & 0x03FF;

    if (exp == 0) {
      if (frac == 0) return sign * 0.0;
      return sign * (frac / 1024.0) * math.pow(2.0, -14).toDouble();
    }
    if (exp == 0x1F) {
      return frac == 0 ? sign * double.infinity : double.nan;
    }
    return sign * (1.0 + frac / 1024.0) * math.pow(2.0, exp - 15).toDouble();
  }

  static int _doubleToFloat16(double value) {
    if (value.isNaN) return 0x7E00;
    final sign = value.isNegative ? 0x8000 : 0;
    final abs = value.abs();
    if (abs.isInfinite) return sign | 0x7C00;
    if (abs == 0.0) return sign;
    final exp = (math.log(abs) / math.ln2).floor();
    if (exp > 15) return sign | 0x7C00;
    if (exp < -14) {
      final frac = (abs / math.pow(2.0, -24)).round().clamp(0, 0x03FF);
      return sign | frac;
    }
    final mantissa = ((abs / math.pow(2.0, exp) - 1.0) * 1024.0).round();
    if (mantissa >= 1024) {
      final nextExp = exp + 1;
      if (nextExp > 15) return sign | 0x7C00;
      return sign | ((nextExp + 15) << 10);
    }
    return sign | ((exp + 15) << 10) | (mantissa & 0x03FF);
  }
}

/// Spatial channel-averaged 2D activation map derived from a 4D NHWC tensor.
class ChannelAveragedMap {
  final int height;
  final int width;
  final Float32List values;
  final double min;
  final double max;
  final double mean;

  const ChannelAveragedMap({
    required this.height,
    required this.width,
    required this.values,
    required this.min,
    required this.max,
    required this.mean,
  });
}

/// Decodes [encodedImageBytes] (JPEG/PNG), bakes EXIF orientation, center-crops
/// a square of `min(width, height)`, bilinear-resizes to `size x size`, and
/// emits a flat `[size * size * 3]` RGB [Float32List] in `[0.0, 255.0]`.
Float32List preprocessRgbForMobileNet(
  Uint8List encodedImageBytes, {
  int size = 224,
}) {
  if (size <= 0) {
    throw ArgumentError.value(size, 'size', 'Must be positive.');
  }
  final decoded = img.decodeImage(encodedImageBytes);
  if (decoded == null) {
    throw ArgumentError('Failed to decode image bytes for MobileNet preprocessing.');
  }
  final baked = img.bakeOrientation(decoded);
  final cropSize = math.min(baked.width, baked.height);
  final x0 = (baked.width - cropSize) ~/ 2;
  final y0 = (baked.height - cropSize) ~/ 2;
  final cropped = img.copyCrop(
    baked,
    x: x0,
    y: y0,
    width: cropSize,
    height: cropSize,
  );
  final resized = img.copyResize(
    cropped,
    width: size,
    height: size,
    interpolation: img.Interpolation.linear,
  );
  final rgb = resized.convert(format: img.Format.uint8, numChannels: 3);

  final out = Float32List(size * size * 3);
  var idx = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final p = rgb.getPixel(x, y);
      out[idx++] = p.r.toDouble();
      out[idx++] = p.g.toDouble();
      out[idx++] = p.b.toDouble();
    }
  }
  return out;
}

/// Converts raw RGBA bytes of size [srcWidth]×[srcHeight] into a `[targetSize²]`
/// grayscale [Float32List] normalized to `[0.0, 1.0]`.
Float32List preprocessRgbaToGray28x28(
  Uint8List rgbaBytes, {
  required int srcWidth,
  required int srcHeight,
  int targetSize = 28,
}) {
  if (srcWidth <= 0 || srcHeight <= 0 || targetSize <= 0) {
    throw ArgumentError('Image dimensions must be positive.');
  }
  final requiredBytes = srcWidth * srcHeight * 4;
  if (rgbaBytes.lengthInBytes < requiredBytes) {
    throw ArgumentError(
      'Expected at least $requiredBytes RGBA bytes for '
      '${srcWidth}x$srcHeight, got ${rgbaBytes.lengthInBytes}.',
    );
  }
  final image = img.Image.fromBytes(
    width: srcWidth,
    height: srcHeight,
    bytes: rgbaBytes.buffer,
    bytesOffset: rgbaBytes.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  final resized = img.copyResize(
    image,
    width: targetSize,
    height: targetSize,
    interpolation: img.Interpolation.linear,
  );

  final out = Float32List(targetSize * targetSize);
  var idx = 0;
  for (var y = 0; y < targetSize; y++) {
    for (var x = 0; x < targetSize; x++) {
      final p = resized.getPixel(x, y);
      out[idx++] = ((p.r + p.g + p.b) / (3.0 * 255.0)).clamp(0.0, 1.0);
    }
  }
  return out;
}

/// Computes the channel-mean 2D activation map from a 4D NHWC [tensor].
ChannelAveragedMap channelAverage4D(TfliteTensorOutput tensor) {
  if (!tensor.is4DFeatureMap) {
    throw ArgumentError(
      'Expected a 4D feature map tensor [N, H, W, C], got ${tensor.shape}.',
    );
  }
  final h = tensor.shape[1];
  final w = tensor.shape[2];
  final c = tensor.shape[3];
  final spatialCount = h * w;
  if (tensor.data.length < spatialCount * c) {
    throw ArgumentError(
      'Tensor data length ${tensor.data.length} is smaller than '
      '${spatialCount * c} for shape ${tensor.shape}.',
    );
  }

  final out = Float32List(spatialCount);
  var minVal = double.infinity;
  var maxVal = double.negativeInfinity;
  var totalSum = 0.0;

  for (var i = 0; i < spatialCount; i++) {
    final base = i * c;
    var chSum = 0.0;
    for (var ch = 0; ch < c; ch++) {
      chSum += tensor.data[base + ch];
    }
    final avg = chSum / c;
    out[i] = avg;
    if (avg < minVal) minVal = avg;
    if (avg > maxVal) maxVal = avg;
    totalSum += avg;
  }

  return ChannelAveragedMap(
    height: h,
    width: w,
    values: out,
    min: minVal,
    max: maxVal,
    mean: totalSum / spatialCount,
  );
}

/// Finds the first output tensor matching [shape] exactly, or returns `null`.
TfliteTensorOutput? findOutputByShape(
  List<TfliteTensorOutput> outputs,
  List<int> shape,
) {
  for (final output in outputs) {
    if (output.hasShape(shape)) return output;
  }
  return null;
}
