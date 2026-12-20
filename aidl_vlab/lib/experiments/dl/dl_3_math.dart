import 'dart:convert';

import 'package:flutter/services.dart';

import '../../services/tflite_service.dart';

const dl3SamplesAsset = 'assets/data/dl5/dl5_demo_samples.json';

enum Dl3Activation { linear, relu, denoising }

extension Dl3ActivationX on Dl3Activation {
  String get label => switch (this) {
    Dl3Activation.linear => 'Linear',
    Dl3Activation.relu => 'ReLU',
    Dl3Activation.denoising => 'Denoising',
  };

  String get suffix => switch (this) {
    Dl3Activation.linear => 'linear',
    Dl3Activation.relu => 'relu',
    Dl3Activation.denoising => 'dae',
  };
}

class Dl3ModelChoice {
  final String id;
  final int latentSize;
  final Dl3Activation activation;
  final double threshold;

  const Dl3ModelChoice({
    required this.id,
    required this.latentSize,
    required this.activation,
    required this.threshold,
  });

  String get label => '${activation.label} · ${latentSize}D latent';
  String get assetPath => 'assets/models/dl5/$id.tflite';
}

const dl3ModelChoices = <Dl3ModelChoice>[
  Dl3ModelChoice(
    id: 'dl5_ae_b2_linear',
    latentSize: 2,
    activation: Dl3Activation.linear,
    threshold: 0.08662258833646774,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b2_relu',
    latentSize: 2,
    activation: Dl3Activation.relu,
    threshold: 0.0769539326429367,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b2_dae',
    latentSize: 2,
    activation: Dl3Activation.denoising,
    threshold: 0.07947501540184021,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b8_linear',
    latentSize: 8,
    activation: Dl3Activation.linear,
    threshold: 0.05945828929543495,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b8_relu',
    latentSize: 8,
    activation: Dl3Activation.relu,
    threshold: 0.04197397083044052,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b8_dae',
    latentSize: 8,
    activation: Dl3Activation.denoising,
    threshold: 0.04742009565234184,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b32_linear',
    latentSize: 32,
    activation: Dl3Activation.linear,
    threshold: 0.028710629791021347,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b32_relu',
    latentSize: 32,
    activation: Dl3Activation.relu,
    threshold: 0.018152588978409767,
  ),
  Dl3ModelChoice(
    id: 'dl5_ae_b32_dae',
    latentSize: 32,
    activation: Dl3Activation.denoising,
    threshold: 0.023858116939663887,
  ),
];

class Dl3InferenceResult {
  final List<double> reconstruction;
  final List<double> latent;
  final double error;

  const Dl3InferenceResult({
    required this.reconstruction,
    required this.latent,
    required this.error,
  });
}

class Dl3Sample {
  final String id;
  final String kind;
  final String? label;
  final List<List<double>> pixels;

  const Dl3Sample({
    required this.id,
    required this.kind,
    required this.label,
    required this.pixels,
  });

  String get displayName =>
      kind == 'unusual' ? 'Unusual · $id' : 'Digit ${label ?? 'unknown'} · $id';
}

Future<List<Dl3Sample>> loadDl3Samples() async {
  final content = await rootBundle.loadString(dl3SamplesAsset);
  final decoded = jsonDecode(content);
  final root = _asMap(decoded, 'sample data');
  final rawSamples = _asList(root['samples'], 'samples');
  if (rawSamples.isEmpty) {
    throw const FormatException('The bundled sample file contains no samples.');
  }
  final samples = rawSamples
      .map((value) {
        final sample = _asMap(value, 'sample');
        final rawRows = _asList(sample['pixels'], 'sample.pixels');
        final pixels = rawRows
            .map((row) {
              final values = _asList(row, 'sample.pixels row');
              return List<double>.unmodifiable(
                values.map((value) {
                  if (value is! num || !value.isFinite) {
                    throw const FormatException(
                      'Pixel values must be finite numbers.',
                    );
                  }
                  return value.toDouble();
                }),
              );
            })
            .toList(growable: false);
        if (pixels.length != 28 || pixels.any((row) => row.length != 28)) {
          throw const FormatException(
            'Each demo sample must be a 28 by 28 image.',
          );
        }
        return Dl3Sample(
          id: _asString(sample['id'], 'sample.id'),
          kind: _asString(sample['kind'], 'sample.kind'),
          label: sample['label']?.toString(),
          pixels: List.unmodifiable(pixels),
        );
      })
      .toList(growable: false);
  return List.unmodifiable(samples);
}

List<double> flattenDl3Pixels(List<List<double>> pixels) {
  if (pixels.length != 28 || pixels.any((row) => row.length != 28)) {
    throw ArgumentError.value(pixels, 'pixels', 'Expected a 28 by 28 image.');
  }
  return List<double>.unmodifiable(
    pixels.expand((row) {
      return row.map((value) {
        if (!value.isFinite) {
          throw ArgumentError.value(
            value,
            'pixels',
            'Pixel values must be finite.',
          );
        }
        return value.clamp(0.0, 1.0).toDouble();
      });
    }),
  );
}

Map<String, dynamic> _asMap(Object? value, String field) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $field.');
}

List<dynamic> _asList(Object? value, String field) {
  if (value is List<dynamic>) return value;
  throw FormatException('Expected a list for $field.');
}

String _asString(Object? value, String field) {
  if (value is String) return value;
  throw FormatException('Expected text for $field.');
}

Dl3InferenceResult parseDl3Outputs(
  List<TfliteTensorOutput> outputs, {
  required int latentSize,
}) {
  if (latentSize <= 0) {
    throw ArgumentError.value(latentSize, 'latentSize', 'Must be positive.');
  }
  final reconstruction = _findUniqueOutput(outputs, 784, 'reconstruction');
  final latent = _findUniqueOutput(outputs, latentSize, 'latent vector');
  final error = _findUniqueOutput(outputs, 1, 'reconstruction error');
  if (reconstruction == null || latent == null || error == null) {
    throw StateError(
      'Model outputs must include 784 reconstruction values, '
      '$latentSize latent values, and one reconstruction-error value.',
    );
  }
  for (final value in [...reconstruction.data, ...latent.data, ...error.data]) {
    if (!value.isFinite) {
      throw StateError('The model returned a non-finite output value.');
    }
  }
  return Dl3InferenceResult(
    reconstruction: List.unmodifiable(reconstruction.data),
    latent: List.unmodifiable(latent.data),
    error: error.data.single,
  );
}

bool dl3IsAnomaly(double error, double threshold) {
  if (!error.isFinite || !threshold.isFinite || threshold < 0) {
    throw ArgumentError(
      'Error and threshold must be finite; threshold must be nonnegative.',
    );
  }
  return error > threshold;
}

TfliteTensorOutput? _findUniqueOutput(
  List<TfliteTensorOutput> outputs,
  int dataLength,
  String label,
) {
  final matches = outputs.where((output) => output.data.length == dataLength);
  if (matches.length > 1) {
    throw StateError('The model returned multiple $label tensors.');
  }
  return matches.isEmpty ? null : matches.single;
}
