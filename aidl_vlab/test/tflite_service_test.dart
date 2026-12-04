import 'dart:typed_data';

import 'package:aidl_vlab/main.dart';
import 'package:aidl_vlab/services/tflite_service.dart';
import 'package:aidl_vlab/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class _FakeTfliteService implements TfliteService {
  bool disposed = false;

  @override
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input) async =>
      const [];

  @override
  void release(String assetPath) {}

  @override
  void dispose() {
    disposed = true;
  }
}

void main() {
  group('TfliteServiceScope', () {
    testWidgets('maybeOf returns null when absent and of/read throw StateError',
        (tester) async {
      TfliteService? maybeService;
      Object? ofError;
      Object? readError;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              maybeService = TfliteServiceScope.maybeOf(context);
              try {
                TfliteServiceScope.of(context);
              } catch (e) {
                ofError = e;
              }
              try {
                TfliteServiceScope.read(context);
              } catch (e) {
                readError = e;
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(maybeService, isNull);
      expect(ofError, isA<StateError>());
      expect(readError, isA<StateError>());
    });

    testWidgets('AidlApp does not shadow an ancestor TfliteServiceScope',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.load();
      final fake = _FakeTfliteService();

      TfliteService? resolved;
      await tester.pumpWidget(
        TfliteServiceScope(
          service: fake,
          child: AidlApp(state: state),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final scaffoldContext = tester.element(find.byType(Navigator).first);
      resolved = TfliteServiceScope.maybeOf(scaffoldContext);
      expect(identical(resolved, fake), isTrue);
    });

    testWidgets('standalone AidlApp auto-provides a LiveTfliteService',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.load();

      await tester.pumpWidget(AidlApp(state: state));
      await tester.pump(const Duration(milliseconds: 100));

      final navContext = tester.element(find.byType(Navigator).first);
      final resolved = TfliteServiceScope.maybeOf(navContext);
      expect(resolved, isA<LiveTfliteService>());
    });
  });

  group('LiveTfliteService.packInputBytes', () {
    test('packs Float32List for dl5 [1, 784] and dl6 [1, 224, 224, 3]', () {
      final dl5Input = Float32List(784);
      dl5Input[0] = 0.25;
      dl5Input[783] = 0.75;
      final dl5Bytes = LiveTfliteService.packInputBytes(
        dl5Input,
        TensorType.float32,
        const [1, 784],
      );
      expect(dl5Bytes.lengthInBytes, 784 * 4);
      final bd5 = ByteData.sublistView(dl5Bytes);
      expect(bd5.getFloat32(0, Endian.little), closeTo(0.25, 1e-6));
      expect(bd5.getFloat32(783 * 4, Endian.little), closeTo(0.75, 1e-6));

      final dl6Input = Float32List(224 * 224 * 3);
      dl6Input[10] = 199.5;
      final dl6Bytes = LiveTfliteService.packInputBytes(
        dl6Input,
        TensorType.float32,
        const [1, 224, 224, 3],
      );
      expect(dl6Bytes.lengthInBytes, 224 * 224 * 3 * 4);
      expect(
        ByteData.sublistView(dl6Bytes).getFloat32(10 * 4, Endian.little),
        closeTo(199.5, 1e-5),
      );
    });

    test('packs Int32List and nested List<List<int>> for dl9 [1, 12]', () {
      final tokens = [2, 12, 1, 5, 3, 0, 0, 0, 0, 0, 0, 0];
      final fromTyped = LiveTfliteService.packInputBytes(
        Int32List.fromList(tokens),
        TensorType.int32,
        const [1, 12],
      );
      final fromNested = LiveTfliteService.packInputBytes(
        [tokens],
        TensorType.int32,
        const [1, 12],
      );
      expect(fromTyped, equals(fromNested));
      expect(fromNested.lengthInBytes, 48);
      final bd = ByteData.sublistView(fromNested);
      expect(bd.getInt32(0, Endian.little), 2);
      expect(bd.getInt32(2 * 4, Endian.little), 1);
      expect(bd.getInt32(4 * 4, Endian.little), 3);
    });

    test('throws ArgumentError on shape/element mismatch or non-numeric input',
        () {
      expect(
        () => LiveTfliteService.packInputBytes(
          Float32List(10),
          TensorType.float32,
          const [1, 12],
        ),
        throwsArgumentError,
      );
      expect(
        () => LiveTfliteService.packInputBytes(
          Uint8List(8),
          TensorType.float32,
          const [1, 4],
        ),
        throwsArgumentError,
      );
      expect(
        () => LiveTfliteService.packInputBytes(
          ['bad', 2, 3, 4],
          TensorType.int32,
          const [1, 4],
        ),
        throwsArgumentError,
      );
    });
  });

  group('LiveTfliteService.decodeOutputTensor & shape helpers', () {
    test('decodes float32, int32, and IEEE-754 float16 tensors', () {
      // float32
      final f32 = Float32List.fromList([-1.25, 0.0, 3.5]);
      final f32Out = LiveTfliteService.decodeOutputTensor(
        name: 'f32',
        shape: const [1, 3],
        type: TensorType.float32,
        rawBytes: f32.buffer.asUint8List(),
      );
      expect(f32Out.hasShape(const [1, 3]), isTrue);
      expect(f32Out.data[0], closeTo(-1.25, 1e-6));
      expect(f32Out.data[1], 0.0);
      expect(f32Out.data[2], closeTo(3.5, 1e-6));

      // int32
      final i32 = Int32List.fromList([2, 17, -4]);
      final i32Out = LiveTfliteService.decodeOutputTensor(
        name: 'i32',
        shape: const [1, 3],
        type: TensorType.int32,
        rawBytes: i32.buffer.asUint8List(),
      );
      expect(i32Out.data, [2.0, 17.0, -4.0]);

      // float16: 1.0 (0x3C00), -2.5 (0xC100), 0.0 (0x0000), +inf (0x7C00)
      final f16Bd = ByteData(8)
        ..setUint16(0, 0x3C00, Endian.little)
        ..setUint16(2, 0xC100, Endian.little)
        ..setUint16(4, 0x0000, Endian.little)
        ..setUint16(6, 0x7C00, Endian.little);
      final f16Out = LiveTfliteService.decodeOutputTensor(
        name: 'f16',
        shape: const [1, 4],
        type: TensorType.float16,
        rawBytes: f16Bd.buffer.asUint8List(),
      );
      expect(f16Out.data[0], closeTo(1.0, 1e-6));
      expect(f16Out.data[1], closeTo(-2.5, 1e-6));
      expect(f16Out.data[2], 0.0);
      expect(f16Out.data[3], double.infinity);
    });

    test('findOutputByShape and channelAverage4D handle scrambled dl6 outputs',
        () {
      final fmapData = Float32List(1 * 2 * 2 * 3)
        ..[0] = 1.0
        ..[1] = 2.0
        ..[2] = 3.0 // mean = 2.0
        ..[3] = 4.0
        ..[4] = 5.0
        ..[5] = 6.0 // mean = 5.0
        ..[6] = 0.0
        ..[7] = 0.0
        ..[8] = 0.0 // mean = 0.0
        ..[9] = 3.0
        ..[10] = 6.0
        ..[11] = 9.0; // mean = 6.0

      final outputs = [
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:4',
          shape: const [1, 2, 2, 3],
          data: fmapData,
        ),
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:0',
          shape: const [1, 1000],
          data: Float32List(1000),
        ),
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:1',
          shape: const [1, 12, 56],
          data: Float32List(12 * 56),
        ),
      ];

      final logits = findOutputByShape(outputs, const [1, 1000]);
      expect(logits?.name, 'StatefulPartitionedCall:0');
      expect(logits?.is4DFeatureMap, isFalse);

      final fmap = findOutputByShape(outputs, const [1, 2, 2, 3])!;
      expect(fmap.is4DFeatureMap, isTrue);
      final avg = channelAverage4D(fmap);
      expect(avg.height, 2);
      expect(avg.width, 2);
      expect(avg.values[0], closeTo(2.0, 1e-5));
      expect(avg.values[1], closeTo(5.0, 1e-5));
      expect(avg.values[2], closeTo(0.0, 1e-5));
      expect(avg.values[3], closeTo(6.0, 1e-5));
      expect(avg.min, closeTo(0.0, 1e-5));
      expect(avg.max, closeTo(6.0, 1e-5));
      expect(avg.mean, closeTo(3.25, 1e-5));
    });
  });

  group('Image preprocessing helpers', () {
    test(
        'preprocessRgbForMobileNet center-crops 40x20 image and emits [0, 255] RGB',
        () {
      final image = img.Image(width: 40, height: 20);
      for (var y = 0; y < 20; y++) {
        for (var x = 0; x < 40; x++) {
          if (x >= 10 && x < 30) {
            image.setPixelRgb(x, y, 0, 255, 0); // green center 20x20 square
          } else {
            image.setPixelRgb(x, y, 255, 0, 0); // red side borders
          }
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(image));
      final tensor = preprocessRgbForMobileNet(pngBytes, size: 224);

      expect(tensor.length, 224 * 224 * 3);
      // Center pixel should be pure green in [0, 255] scale (not [0, 1])
      final midIdx = (112 * 224 + 112) * 3;
      expect(tensor[midIdx], closeTo(0.0, 1e-3));
      expect(tensor[midIdx + 1], closeTo(255.0, 1e-3));
      expect(tensor[midIdx + 2], closeTo(0.0, 1e-3));
      // Corners of cropped 224x224 should also be green (red sides cropped off)
      expect(tensor[0], closeTo(0.0, 1e-3));
      expect(tensor[1], closeTo(255.0, 1e-3));
      expect(tensor[2], closeTo(0.0, 1e-3));
    });

    test('preprocessRgbaToGray28x28 normalizes RGBA drawing buffer to [0, 1]',
        () {
      const w = 280;
      const h = 280;
      final rgba = Uint8List(w * h * 4);
      // Fill center 100..180 square with pure white RGBA (255, 255, 255, 255)
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final inside = x >= 100 && x < 180 && y >= 100 && y < 180;
          rgba[i] = inside ? 255 : 0;
          rgba[i + 1] = inside ? 255 : 0;
          rgba[i + 2] = inside ? 255 : 0;
          rgba[i + 3] = 255;
        }
      }

      final gray = preprocessRgbaToGray28x28(rgba, srcWidth: w, srcHeight: h);
      expect(gray.length, 784);
      expect(gray[0], 0.0);
      expect(gray[783], 0.0);
      expect(gray[14 * 28 + 14], greaterThan(0.95));
      for (final v in gray) {
        expect(v, inInclusiveRange(0.0, 1.0));
      }
    });

    test('preprocessing helpers reject invalid dimensions, buffers, and bytes',
        () {
      expect(
        () => preprocessRgbForMobileNet(Uint8List(10), size: 0),
        throwsArgumentError,
      );
      expect(
        () => preprocessRgbForMobileNet(Uint8List.fromList([1, 2, 3, 4])),
        throwsArgumentError,
      );
      expect(
        () => preprocessRgbaToGray28x28(
          Uint8List(16),
          srcWidth: 0,
          srcHeight: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => preprocessRgbaToGray28x28(
          Uint8List(16),
          srcWidth: 2,
          srcHeight: 2,
          targetSize: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => preprocessRgbaToGray28x28(
          Uint8List(12),
          srcWidth: 2,
          srcHeight: 2,
        ),
        throwsArgumentError,
      );
    });
  });

  group('LiveTfliteService lifecycle & dtype edge cases', () {
    test('release on unknown asset and double dispose are safe no-ops; run after dispose throws StateError',
        () async {
      final service = LiveTfliteService(threads: 1);
      service.release('assets/models/nonexistent.tflite');
      service.dispose();
      service.dispose();

      await expectLater(
        service.run('assets/models/dl5/dl5_ae_b2_linear.tflite', Float32List(784)),
        throwsStateError,
      );
    });

    test('packInputBytes supports Float32List subview, ByteBuffer, uint8, int8, int64, float16, and rejects negative dims',
        () {
      // Float32List subview (non-zero offsetInBytes)
      final backing = Float32List.fromList([99.0, 1.5, -2.25, 4.0, 88.0]);
      final subview = Float32List.sublistView(backing, 1, 4);
      final subBytes = LiveTfliteService.packInputBytes(
        subview,
        TensorType.float32,
        const [1, 3],
      );
      expect(subBytes.lengthInBytes, 12);
      final subBd = ByteData.sublistView(subBytes);
      expect(subBd.getFloat32(0, Endian.little), closeTo(1.5, 1e-6));
      expect(subBd.getFloat32(4, Endian.little), closeTo(-2.25, 1e-6));
      expect(subBd.getFloat32(8, Endian.little), closeTo(4.0, 1e-6));

      // ByteBuffer input
      final rawBuf = Int32List.fromList([7, -3]).buffer;
      final bufBytes = LiveTfliteService.packInputBytes(
        rawBuf,
        TensorType.int32,
        const [1, 2],
      );
      expect(ByteData.sublistView(bufBytes).getInt32(0, Endian.little), 7);
      expect(ByteData.sublistView(bufBytes).getInt32(4, Endian.little), -3);

      // uint8 (clamped [0, 255])
      final u8Bytes = LiveTfliteService.packInputBytes(
        [-5, 42, 300],
        TensorType.uint8,
        const [1, 3],
      );
      expect(u8Bytes, [0, 42, 255]);

      // int8 (clamped [-128, 127])
      final i8Bytes = LiveTfliteService.packInputBytes(
        [-200, -12, 200],
        TensorType.int8,
        const [1, 3],
      );
      final i8View = Int8List.sublistView(i8Bytes);
      expect(i8View, [-128, -12, 127]);

      // int64
      final i64Bytes = LiveTfliteService.packInputBytes(
        [-9000000000, 12345678901],
        TensorType.int64,
        const [1, 2],
      );
      final i64Bd = ByteData.sublistView(i64Bytes);
      expect(i64Bd.getInt64(0, Endian.little), -9000000000);
      expect(i64Bd.getInt64(8, Endian.little), 12345678901);

      // float16 roundtrip via decodeOutputTensor
      final f16Bytes = LiveTfliteService.packInputBytes(
        [1.0, -2.5, 0.0],
        TensorType.float16,
        const [1, 3],
      );
      final f16Decoded = LiveTfliteService.decodeOutputTensor(
        name: 'f16_rt',
        shape: const [1, 3],
        type: TensorType.float16,
        rawBytes: f16Bytes,
      );
      expect(f16Decoded.data[0], closeTo(1.0, 1e-3));
      expect(f16Decoded.data[1], closeTo(-2.5, 1e-3));
      expect(f16Decoded.data[2], 0.0);

      // Negative tensor dimension
      expect(
        () => LiveTfliteService.packInputBytes(
          [1.0],
          TensorType.float32,
          const [1, -1],
        ),
        throwsArgumentError,
      );
    });

    test('decodeOutputTensor handles uint8, int8, int64, and rejects truncated bytes',
        () {
      final u8Out = LiveTfliteService.decodeOutputTensor(
        name: 'u8',
        shape: const [1, 3],
        type: TensorType.uint8,
        rawBytes: Uint8List.fromList([0, 128, 255]),
      );
      expect(u8Out.data, [0.0, 128.0, 255.0]);

      final i8Bytes = Int8List.fromList([-128, 0, 127]);
      final i8Out = LiveTfliteService.decodeOutputTensor(
        name: 'i8',
        shape: const [1, 3],
        type: TensorType.int8,
        rawBytes: i8Bytes.buffer.asUint8List(),
      );
      expect(i8Out.data, [-128.0, 0.0, 127.0]);

      final i64Bd = ByteData(16)
        ..setInt64(0, -42, Endian.little)
        ..setInt64(8, 9999999999, Endian.little);
      final i64Out = LiveTfliteService.decodeOutputTensor(
        name: 'i64',
        shape: const [1, 2],
        type: TensorType.int64,
        rawBytes: i64Bd.buffer.asUint8List(),
      );
      expect(i64Out.data, [-42.0, 9999999999.0]);

      expect(
        () => LiveTfliteService.decodeOutputTensor(
          name: 'short',
          shape: const [1, 4],
          type: TensorType.float32,
          rawBytes: Uint8List(8),
        ),
        throwsArgumentError,
      );
    });

    test('findOutputByShape returns null on miss and channelAverage4D validates 4D NHWC tensors',
        () {
      const non4D = TfliteTensorOutput(
        name: 'logits',
        shape: [1, 10],
        data: [0.1, 0.9],
      );
      expect(findOutputByShape([non4D], const [1, 1000]), isNull);
      expect(() => channelAverage4D(non4D), throwsArgumentError);

      const zeroBatch = TfliteTensorOutput(
        name: 'zero_batch',
        shape: [0, 2, 2, 3],
        data: [],
      );
      expect(zeroBatch.is4DFeatureMap, isFalse);
      expect(() => channelAverage4D(zeroBatch), throwsArgumentError);

      const shortData = TfliteTensorOutput(
        name: 'short_fmap',
        shape: [1, 2, 2, 3],
        data: [1.0, 2.0],
      );
      expect(shortData.is4DFeatureMap, isTrue);
      expect(() => channelAverage4D(shortData), throwsArgumentError);
    });
  });
}
