import 'package:flutter/material.dart';

import '../../services/tflite_service.dart';
import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'dl_7_math.dart';

class Dl7Simulation extends StatefulWidget {
  final Dl7Assets? assets;

  const Dl7Simulation({super.key, this.assets});

  @override
  State<Dl7Simulation> createState() => _Dl7SimulationState();
}

class _Dl7SimulationState extends State<Dl7Simulation> {
  static const _initialSentence = 'the big foxes [MASK] the apple by the door';

  late final Future<Dl7Assets> _assetsFuture;
  late final TextEditingController _sentenceController;
  String _sentence = _initialSentence;
  Dl7ModelOutput? _output;
  Dl7EncodedSentence? _lastEncoded;
  int _selectedHead = 0;
  double _temperature = 1;
  int _topCount = 5;
  bool _running = false;
  bool _modelReady = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _assetsFuture = widget.assets == null
        ? loadDl7Assets()
        : Future.value(widget.assets);
    _sentenceController = TextEditingController(text: _initialSentence);
  }

  @override
  void dispose() {
    _sentenceController.dispose();
    super.dispose();
  }

  Future<void> _runModel(Dl7Assets assets) async {
    if (_running) return;
    final encoded = encodeDl7Sentence(_sentence, assets.vocabulary);
    if (encoded.maskedPosition < 0) {
      setState(() {
        _errorMessage = 'Add [MASK] to the sentence before running the model.';
      });
      return;
    }

    final service = TfliteServiceScope.of(context);
    setState(() {
      _running = true;
      _output = null;
      _lastEncoded = null;
      _errorMessage = null;
    });
    try {
      final outputs = await service.run(dl7ModelPath, encoded.inputIds);
      final result = parseDl7Outputs(outputs);
      if (!mounted) return;
      setState(() {
        _output = result;
        _lastEncoded = encoded;
        _modelReady = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Transformer inference failed: $error';
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _updateSentence(String value) {
    setState(() {
      _sentence = value;
      _output = null;
      _lastEncoded = null;
      _errorMessage = null;
    });
  }

  void _loadExample(Dl7Example example) {
    _sentenceController.value = TextEditingValue(
      text: example.text,
      selection: TextSelection.collapsed(offset: example.text.length),
    );
    _updateSentence(example.text);
  }

  void _usePrediction(String token) {
    final encoded = _lastEncoded;
    if (encoded == null || encoded.maskedPosition < 0) return;
    final sentence = substituteDl7Prediction(
      sentence: _sentence,
      maskedPosition: encoded.maskedPosition,
      token: token,
    );
    _sentenceController.value = TextEditingValue(
      text: sentence,
      selection: TextSelection.collapsed(offset: sentence.length),
    );
    _updateSentence(sentence);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FutureBuilder<Dl7Assets>(
        future: _assetsFuture,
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
                      'Loading vocabulary and examples…',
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
                'Could not load Transformer data: ${snapshot.error}',
                style: const TextStyle(color: AppColors.wrong, height: 1.5),
              ),
            );
          }
          return _buildLab(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildLab(Dl7Assets assets) {
    final vocabulary = assets.vocabulary;
    final encoded = encodeDl7Sentence(_sentence, vocabulary);
    final predictions = _output == null || _lastEncoded == null
        ? const <Dl7Prediction>[]
        : predictDl7MaskedToken(
            logits: _output!.logits,
            vocabulary: vocabulary,
            maskedPosition: _lastEncoded!.maskedPosition,
            topCount: _topCount,
          );
    final attention = _output == null
        ? const <List<double>>[]
        : dl7AttentionMatrix(
            attention: _output!.attention,
            head: _selectedHead,
            temperature: _temperature,
          );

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
                    'DEEP LEARNING · DL-9',
                    style: TextStyle(
                      color: AppColors.maroon,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  _pill(
                    _modelReady
                        ? 'TFLite model ready'
                        : 'Tiny Transformer · FP16',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Tiny Transformer Explorer',
                style: TextStyle(
                  color: AppColors.maroonDark,
                  fontSize: 21,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Explore masked language modelling, token prediction, and self-attention using the bundled Tiny Transformer.',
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading('Sentence input', 'Use [MASK] to hide one word.'),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('dl9-sentence-input'),
                controller: _sentenceController,
                minLines: 2,
                maxLines: 3,
                spellCheckConfiguration:
                    const SpellCheckConfiguration.disabled(),
                decoration: const InputDecoration(
                  hintText: 'Type a sentence and include [MASK]…',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: AppColors.cream,
                ),
                onChanged: _updateSentence,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (var index = 0; index < encoded.tokens.length; index++)
                    _tokenChip(
                      encoded.tokens[index],
                      encoded.ids[index],
                      index,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('dl9-run'),
                    onPressed: _running ? null : () => _runModel(assets),
                    icon: _running
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      _running ? 'Running model…' : 'Run Transformer',
                    ),
                  ),
                  Text(
                    _output != null
                        ? 'Inference complete'
                        : _modelReady
                        ? 'Model ready'
                        : 'Model loads on first run',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                _error(_errorMessage!),
              ],
              const SizedBox(height: 12),
              const Text(
                'Try an example',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var index = 0; index < assets.examples.length; index++)
                    OutlinedButton(
                      key: ValueKey('dl9-example-$index'),
                      onPressed: () => _loadExample(assets.examples[index]),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: Text('Example ${index + 1}'),
                    ),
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
              _sectionHeading(
                'Masked word prediction',
                'Scores over the ${vocabulary.size}-token vocabulary.',
              ),
              const SizedBox(height: 10),
              if (predictions.isEmpty)
                _empty(
                  'Run the model with a sentence containing [MASK] to see its predictions.',
                )
              else
                for (var index = 0; index < predictions.length; index++)
                  _predictionButton(index, predictions[index]),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Show top predictions',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                  DropdownButton<int>(
                    key: const ValueKey('dl9-top-count'),
                    value: _topCount,
                    items: const [
                      DropdownMenuItem(
                        key: ValueKey('dl9-count-3'),
                        value: 3,
                        child: Text('3'),
                      ),
                      DropdownMenuItem(
                        key: ValueKey('dl9-count-5'),
                        value: 5,
                        child: Text('5'),
                      ),
                      DropdownMenuItem(
                        key: ValueKey('dl9-count-10'),
                        value: 10,
                        child: Text('10'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _topCount = value);
                    },
                  ),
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
              _sectionHeading(
                'Attention explorer',
                'Two layers · two heads per layer',
              ),
              const SizedBox(height: 10),
              const Text(
                'Attention head',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SegmentPicker<int>(
                value: _selectedHead,
                items: const [
                  (0, 'Layer 0 · Head 0', null),
                  (1, 'Layer 0 · Head 1', null),
                  (2, 'Layer 1 · Head 0', null),
                  (3, 'Layer 1 · Head 1', null),
                ],
                onChanged: (head) => setState(() => _selectedHead = head),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text(
                    'Temperature',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Slider(
                      key: const ValueKey('dl9-temperature'),
                      value: _temperature,
                      min: 0.2,
                      max: 2,
                      divisions: 18,
                      onChanged: (value) =>
                          setState(() => _temperature = value),
                    ),
                  ),
                  SizedBox(
                    width: 32,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _temperature.toStringAsFixed(1),
                        style: const TextStyle(
                          color: AppColors.maroon,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_output == null)
                _empty('Run the model to reveal its attention matrix.')
              else
                _attentionGrid(
                  attention,
                  _lastEncoded?.tokens ?? encoded.tokens,
                ),
              if (_output != null) ...[
                const SizedBox(height: 10),
                const Text(
                  'Each row shows how strongly a query token attends to every key token. Values are softmax-normalized percentages; padding positions are included in the 12-token input.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masked language modelling',
                style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'The model receives a sentence with one word replaced by [MASK] and predicts a distribution over the vocabulary from bidirectional context.',
                style: TextStyle(color: AppColors.muted, height: 1.5),
              ),
              SizedBox(height: 12),
              Text(
                'Self-attention',
                style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Attention lets each token assign different weights to other token positions. The matrix shows the selected head’s weights.',
                style: TextStyle(color: AppColors.muted, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _attentionGrid(List<List<double>> matrix, List<String> tokens) {
    const sideWidth = 72.0;
    const cellWidth = 38.0;
    const gap = 3.0;
    final gridWidth =
        sideWidth + dl7AttentionSequenceLength * (cellWidth + gap);
    return SingleChildScrollView(
      key: const ValueKey('dl9-attention-scroll'),
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: gridWidth,
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: sideWidth,
                  child: const Text(
                    'Query ↓ / Key →',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (var index = 0; index < dl7AttentionSequenceLength; index++)
                  _matrixToken(tokens[index], cellWidth, index),
              ],
            ),
            const SizedBox(height: gap),
            for (var row = 0; row < dl7AttentionSequenceLength; row++) ...[
              Row(
                children: [
                  SizedBox(
                    width: sideWidth,
                    child: Text(
                      tokens[row],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (
                    var column = 0;
                    column < dl7AttentionSequenceLength;
                    column++
                  )
                    _attentionCell(matrix[row][column], row, column),
                ],
              ),
              const SizedBox(height: gap),
            ],
          ],
        ),
      ),
    );
  }

  Widget _matrixToken(String token, double width, int index) => Container(
    key: ValueKey('dl9-token-label-$index'),
    width: width,
    height: 32,
    margin: const EdgeInsets.only(right: 3),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: token == '[MASK]' ? AppColors.blush : AppColors.cream,
      borderRadius: BorderRadius.circular(5),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          token,
          style: const TextStyle(
            color: AppColors.maroonDark,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );

  Widget _attentionCell(double value, int row, int column) {
    final intensity = value.clamp(0, 1).toDouble();
    final alpha = (0.08 + intensity * 0.92).clamp(0, 1).toDouble();
    return Tooltip(
      message: 'Attention: ${(intensity * 100).toStringAsFixed(1)}%',
      child: Container(
        key: ValueKey('dl9-attention-cell-$row-$column'),
        width: 38,
        height: 32,
        margin: const EdgeInsets.only(right: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Color.fromARGB((alpha * 255).round(), 112, 31, 59),
          borderRadius: BorderRadius.circular(5),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            (value * 100).toStringAsFixed(0),
            style: TextStyle(
              color: intensity > 0.45 ? Colors.white : AppColors.maroonDark,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _predictionButton(int rank, Dl7Prediction prediction) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: OutlinedButton(
      key: ValueKey('dl9-prediction-${prediction.token}'),
      onPressed: () => _usePrediction(prediction.token),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        alignment: Alignment.centerLeft,
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              '${rank + 1}',
              style: const TextStyle(
                color: AppColors.maroon,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Text(
              prediction.token,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: prediction.probability.clamp(0, 1).toDouble(),
                minHeight: 8,
                backgroundColor: AppColors.blush,
                color: AppColors.maroon,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 46,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${(prediction.probability * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _tokenChip(String token, int id, int index) {
    final isMask = token == '[MASK]';
    final isPad = token == '[PAD]';
    final background = isMask
        ? AppColors.maroon
        : isPad
        ? AppColors.cream
        : AppColors.blush;
    final foreground = isMask
        ? Colors.white
        : isPad
        ? AppColors.muted
        : AppColors.maroonDark;
    return Container(
      key: ValueKey('dl9-token-$index'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: isMask ? AppColors.maroon : AppColors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            token,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$id',
            style: TextStyle(
              color: foreground.withValues(alpha: 0.72),
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          height: 1.4,
        ),
      ),
    ],
  );

  Widget _empty(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      style: const TextStyle(color: AppColors.muted, height: 1.45),
    ),
  );

  Widget _error(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.wrongBg,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      message,
      style: const TextStyle(color: AppColors.wrong, height: 1.45),
    ),
  );

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.maroon,
        fontSize: 11,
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
}
