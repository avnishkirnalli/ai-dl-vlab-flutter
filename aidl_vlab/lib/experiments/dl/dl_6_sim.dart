import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';

const _assetRoot = 'assets/data/dl8/';

enum Dl6Depth { early, middle, late }

extension Dl6DepthX on Dl6Depth {
  String get label => switch (this) {
    Dl6Depth.early => 'Early layers',
    Dl6Depth.middle => 'Middle layers',
    Dl6Depth.late => 'Late layers',
  };
}

class Dl6Prediction {
  final String label;
  final double probability;

  const Dl6Prediction({required this.label, required this.probability});
}

class Dl6FeatureMapInfo {
  final String file;
  final String layer;
  final List<int> channels;

  const Dl6FeatureMapInfo({
    required this.file,
    required this.layer,
    required this.channels,
  });
}

class Dl6Sample {
  final String id;
  final String sourceFile;
  final String image;
  final List<Dl6Prediction> top5;
  final Map<Dl6Depth, Dl6FeatureMapInfo> featureMaps;

  const Dl6Sample({
    required this.id,
    required this.sourceFile,
    required this.image,
    required this.top5,
    required this.featureMaps,
  });
}

class Dl6LayerInfo {
  final Dl6Depth depth;
  final String layer;
  final String description;
  final List<int> shape;

  const Dl6LayerInfo({
    required this.depth,
    required this.layer,
    required this.description,
    required this.shape,
  });

  String get formattedShape => shape.join(' × ');
}

class Dl6Dataset {
  final bool precomputed;
  final String note;
  final String model;
  final String featureMapDescription;
  final bool randomWeights;
  final List<Dl6LayerInfo> layers;
  final List<Dl6Sample> samples;

  const Dl6Dataset({
    required this.precomputed,
    required this.note,
    required this.model,
    required this.featureMapDescription,
    required this.randomWeights,
    required this.layers,
    required this.samples,
  });

  factory Dl6Dataset.fromJson(Map<String, dynamic> json) {
    final rawLayers = _asList(json['layers'], 'layers');
    final rawSamples = _asList(json['images'], 'images');
    final layers = rawLayers
        .map((item) => _parseLayer(_asMap(item, 'layer')))
        .toList(growable: false);
    final samples = rawSamples
        .map((item) => _parseSample(_asMap(item, 'sample')))
        .toList(growable: false);
    if (layers.isEmpty || samples.isEmpty) {
      throw const FormatException('DL-6 data must contain layers and samples.');
    }

    return Dl6Dataset(
      precomputed: _asBool(json['precomputed'], 'precomputed'),
      note: _asString(json['note'], 'note'),
      model: _asString(json['model'], 'model'),
      featureMapDescription: _asString(
        json['feature_map_picture'],
        'feature_map_picture',
      ),
      randomWeights: _asBool(json['random_weights'], 'random_weights'),
      layers: layers,
      samples: samples,
    );
  }
}

Future<Dl6Dataset> loadDl6Dataset() async {
  final jsonText = await rootBundle.loadString('${_assetRoot}dl8_samples.json');
  final decoded = jsonDecode(jsonText);
  return Dl6Dataset.fromJson(_asMap(decoded, 'dataset'));
}

class Dl6Simulation extends StatefulWidget {
  final Dl6Dataset? dataset;

  const Dl6Simulation({super.key, this.dataset});

  @override
  State<Dl6Simulation> createState() => _Dl6SimulationState();
}

class _Dl6SimulationState extends State<Dl6Simulation> {
  late final Future<Dl6Dataset> _datasetFuture;
  String? _selectedSampleId;
  Dl6Depth _selectedDepth = Dl6Depth.early;

  @override
  void initState() {
    super.initState();
    _datasetFuture = widget.dataset == null
        ? loadDl6Dataset()
        : Future.value(widget.dataset);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FutureBuilder<Dl6Dataset>(
        future: _datasetFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return _card(
              child: const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Loading precomputed feature maps…',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            );
          }
          if (snapshot.hasError) {
            return _card(
              child: Text(
                'Could not load the bundled DL-6 data: ${snapshot.error}',
                style: const TextStyle(color: AppColors.wrong, height: 1.5),
              ),
            );
          }

          final dataset = snapshot.data!;
          final selectedSample = dataset.samples.firstWhere(
            (sample) => sample.id == _selectedSampleId,
            orElse: () => dataset.samples.first,
          );
          final selectedLayer = dataset.layers.firstWhere(
            (layer) => layer.depth == _selectedDepth,
            orElse: () => dataset.layers.first,
          );
          final featureMap = selectedSample.featureMaps[_selectedDepth]!;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'DEEP LEARNING · DL-6',
                          style: TextStyle(
                            color: AppColors.maroon,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        _pill('Inception-ResNet-v2'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Inception-ResNet Feature Map Explorer',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 21,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Explore how a deep convolutional network transforms an image from low-level patterns into high-level features.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.maroon,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Precomputed model results',
                            style: TextStyle(
                              color: AppColors.maroonDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'These visualizations were generated in advance using pretrained ImageNet weights. They are saved outputs, not live inference.',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heading(
                      'Choose an input image',
                      'Select one of the ${dataset.samples.length} supplied ImageNet examples.',
                      badge: '${dataset.samples.length} samples',
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth < 360 ? 3 : 4;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: dataset.samples.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                                childAspectRatio: 0.88,
                              ),
                          itemBuilder: (context, index) {
                            final sample = dataset.samples[index];
                            final isSelected = sample.id == selectedSample.id;
                            return InkWell(
                              key: ValueKey('dl6-sample-${sample.id}'),
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  setState(() => _selectedSampleId = sample.id),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.blush
                                      : AppColors.cream,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.maroon
                                        : AppColors.line,
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(7),
                                        child: _assetImage(
                                          sample.image,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Sample ${_twoDigits(index + 1)}',
                                        style: TextStyle(
                                          color: isSelected
                                              ? AppColors.maroonDark
                                              : AppColors.muted,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heading(
                      'Selected input',
                      selectedSample.sourceFile,
                      badge: selectedSample.id,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: _assetImage(
                        selectedSample.image,
                        fit: BoxFit.contain,
                        height: 220,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'ImageNet top-5 predictions',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (
                      var index = 0;
                      index < selectedSample.top5.length;
                      index++
                    )
                      _predictionRow(selectedSample.top5[index], index),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heading(
                      'Explore network depth',
                      'Compare representations produced at three stages.',
                    ),
                    const SizedBox(height: 10),
                    SegmentPicker<Dl6Depth>(
                      value: _selectedDepth,
                      items: [
                        for (final depth in Dl6Depth.values)
                          (depth, depth.label, null),
                      ],
                      onChanged: (depth) =>
                          setState(() => _selectedDepth = depth),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_selectedDepth.name.toUpperCase()} REPRESENTATION',
                            style: const TextStyle(
                              color: AppColors.maroon,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selectedLayer.layer,
                            style: const TextStyle(
                              color: AppColors.maroonDark,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selectedLayer.description,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _featureMapInfo(
                            'Feature tensor shape',
                            selectedLayer.formattedShape,
                          ),
                          _featureMapInfo('Network layer', featureMap.layer),
                          _featureMapInfo(
                            'Total channels',
                            '${selectedLayer.shape.last}',
                          ),
                          _featureMapInfo(
                            'Channels visualized',
                            '${featureMap.channels.length}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: _assetImage(
                        featureMap.file,
                        fit: BoxFit.contain,
                        height: 240,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Channels included in this visualization',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Original channel indices selected during preprocessing. ${dataset.featureMapDescription}.',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final channel in featureMap.channels)
                          _channelChip(channel),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heading(
                      'How representations change',
                      'Select a stage to inspect its layer output.',
                    ),
                    const SizedBox(height: 10),
                    for (final layer in dataset.layers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _layerCard(layer, layer.depth == _selectedDepth),
                      ),
                    const Text(
                      'Early layers retain spatial detail and respond to edges, colours, and textures. Deeper layers have smaller spatial maps and represent increasingly complex patterns.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Model information',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dataset.model,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Precomputed: ${dataset.precomputed ? 'Yes' : 'No'} · Random weights: ${dataset.randomWeights ? 'Yes' : 'No'}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dataset.note,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _predictionRow(Dl6Prediction prediction, int index) {
    final percentage = (prediction.probability * 100).clamp(0.0, 100.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 23,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '#${index + 1}',
                  style: const TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  prediction.label.replaceAll('_', ' '),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 56,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${percentage.toStringAsFixed(2)}%',
                    style: const TextStyle(
                      color: AppColors.maroonDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 6,
              color: AppColors.maroon,
              backgroundColor: AppColors.blush,
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureMapInfo(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _layerCard(Dl6LayerInfo layer, bool selected) => Material(
    color: selected ? AppColors.blush : AppColors.card,
    borderRadius: BorderRadius.circular(13),
    child: InkWell(
      key: ValueKey('dl6-depth-${layer.depth.name}'),
      borderRadius: BorderRadius.circular(13),
      onTap: () => setState(() => _selectedDepth = layer.depth),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? AppColors.maroon : AppColors.line,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              layer.depth.name.toUpperCase(),
              style: const TextStyle(
                color: AppColors.maroon,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              layer.layer,
              style: const TextStyle(
                color: AppColors.maroonDark,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              layer.description,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              layer.formattedShape,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _channelChip(int channel) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      '$channel',
      style: const TextStyle(
        color: AppColors.maroonDark,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _heading(String title, String subtitle, {String? badge}) => Wrap(
    spacing: 8,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.maroonDark,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        subtitle,
        style: const TextStyle(color: AppColors.muted, fontSize: 11),
      ),
      if (badge != null) _pill(badge),
    ],
  );

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.maroonDark,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );

  Widget _assetImage(
    String relativePath, {
    required BoxFit fit,
    double? width,
    double? height,
  }) {
    final assetPath = '$_assetRoot$relativePath';
    return Image.asset(
      assetPath,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (context, error, stackTrace) => Container(
        width: width,
        height: height ?? 140,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(10),
        color: AppColors.wrongBg,
        child: Text(
          'Unable to load bundled image: $assetPath',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.wrong,
            fontSize: 11,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

Dl6LayerInfo _parseLayer(Map<String, dynamic> json) {
  final depthName = _asString(json['depth'], 'layer.depth');
  final depth = Dl6Depth.values.firstWhere(
    (value) => value.name == depthName,
    orElse: () => throw FormatException('Unknown DL-6 depth: $depthName'),
  );
  return Dl6LayerInfo(
    depth: depth,
    layer: _asString(json['layer'], 'layer.layer'),
    description: _asString(json['description'], 'layer.description'),
    shape: _asIntList(json['shape'], 'layer.shape'),
  );
}

Dl6Sample _parseSample(Map<String, dynamic> json) {
  final predictions = _asList(json['top5'], 'sample.top5')
      .map((value) {
        final item = _asMap(value, 'prediction');
        return Dl6Prediction(
          label: _asString(item['label'], 'prediction.label'),
          probability: _asDouble(item['p'], 'prediction.p'),
        );
      })
      .toList(growable: false);
  final rawMaps = _asMap(json['fmaps'], 'sample.fmaps');
  final maps = <Dl6Depth, Dl6FeatureMapInfo>{};
  for (final depth in Dl6Depth.values) {
    final item = _asMap(rawMaps[depth.name], 'sample.fmaps.${depth.name}');
    maps[depth] = Dl6FeatureMapInfo(
      file: _asString(item['file'], 'featureMap.file'),
      layer: _asString(item['layer'], 'featureMap.layer'),
      channels: _asIntList(item['channels_shown'], 'featureMap.channels_shown'),
    );
  }
  if (predictions.length != 5) {
    throw const FormatException('Each DL-6 sample must have five predictions.');
  }
  return Dl6Sample(
    id: _asString(json['id'], 'sample.id'),
    sourceFile: _asString(json['source_file'], 'sample.source_file'),
    image: _asString(json['image'], 'sample.image'),
    top5: predictions,
    featureMaps: Map.unmodifiable(maps),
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

bool _asBool(Object? value, String field) {
  if (value is bool) return value;
  throw FormatException('Expected a boolean for $field.');
}

double _asDouble(Object? value, String field) {
  if (value is num) return value.toDouble();
  throw FormatException('Expected a number for $field.');
}

List<int> _asIntList(Object? value, String field) {
  final list = _asList(value, field);
  return List.unmodifiable(
    list.map((item) {
      if (item is num) return item.toInt();
      throw FormatException('Expected integer values for $field.');
    }),
  );
}
