import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/sim_kit.dart';
import 'ai_6_math.dart';

/// Interactive Flutter simulation for AI-6: Optical Character Recognition (OCR).
class Ai6Simulation extends StatefulWidget {
  const Ai6Simulation({super.key});

  @override
  State<Ai6Simulation> createState() => _Ai6SimulationState();
}

class _Ai6SimulationState extends State<Ai6Simulation> {
  Ai6Sample _sample = Ai6Sample.hello;
  double _noise = 0.0;
  double _blur = 0.0;
  double _skew = 0.0;
  int _threshold = 128;

  @override
  Widget build(BuildContext context) {
    final ocrResult = simulateOcrRecognition(
      reference: _sample.text,
      noise: _noise,
      blur: _blur,
      skew: _skew,
      threshold: _threshold,
    );
    final projection = computeSyntheticProjection(
      text: _sample.text,
      noise: _noise,
      blur: _blur,
      skew: _skew,
      threshold: _threshold,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI-6 · Live Preprocessing & OCR Pipeline',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Adjust noise, blur, skew, and binarization threshold T to see how preprocessing affects segmentation and Character Error Rate (CER).',
                style: TextStyle(
                    fontSize: 12.5, height: 1.4, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in Ai6Sample.values)
                    ChoiceChip(
                      label: Text(s.text),
                      selected: _sample == s,
                      onSelected: (_) => setState(() => _sample = s),
                      selectedColor: AppColors.maroon,
                      backgroundColor: AppColors.cream,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _sample == s ? Colors.white : AppColors.ink,
                      ),
                      side: BorderSide(
                        color: _sample == s ? AppColors.maroon : AppColors.line,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            children: [
              SimSlider(
                label: 'Noise level',
                value: _noise,
                min: 0,
                max: 40,
                divisions: 20,
                format: (v) => '${v.round()}%',
                onChanged: (v) => setState(() => _noise = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Blur radius',
                value: _blur,
                min: 0,
                max: 3.0,
                divisions: 10,
                format: (v) => '${v.toStringAsFixed(1)} px',
                onChanged: (v) => setState(() => _blur = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Skew angle',
                value: _skew,
                min: -5.0,
                max: 5.0,
                divisions: 20,
                format: (v) => '${v.toStringAsFixed(1)}°',
                onChanged: (v) => setState(() => _skew = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Threshold (T)',
                value: _threshold.toDouble(),
                min: 40,
                max: 220,
                divisions: 45,
                format: (v) => '${v.round()}',
                onChanged: (v) => setState(() => _threshold = v.round()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1. GRAYSCALE INPUT (NOISE + BLUR + SKEW)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              _OcrTextPreview(
                text: _sample.text,
                noise: _noise,
                blur: _blur,
                skew: _skew,
                threshold: _threshold,
                binarized: false,
              ),
              const SizedBox(height: 14),
              Text(
                '2. BINARIZED IMAGE (PIXEL ≤ $_threshold → INK)',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              _OcrTextPreview(
                text: _sample.text,
                noise: _noise,
                blur: _blur,
                skew: _skew,
                threshold: _threshold,
                binarized: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '3. VERTICAL PROJECTION PROFILE (COLUMN INK COUNTS)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              AspectRatio(
                aspectRatio: 380 / 90,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: CustomPaint(
                    painter: _ProjectionPainter(bars: projection.bars),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Clear valleys between peaks indicate clean character segmentation. Skew or heavy blur merges peaks.',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7F2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEADBD4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '4. RECOGNISED TEXT VS REFERENCE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
                  children: [
                    const TextSpan(
                      text: 'Reference: ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    TextSpan(
                      text: _sample.text,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
                  children: [
                    const TextSpan(
                      text: 'Recognised: ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    TextSpan(
                      text: ocrResult.output.isEmpty
                          ? '(empty)'
                          : ocrResult.output,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                        color: ocrResult.cer == 0
                            ? const Color(0xFF047857)
                            : AppColors.maroon,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final colCount = constraints.maxWidth >= 500 ? 4 : 2;
            const gap = 8.0;
            final w = (constraints.maxWidth - gap * (colCount - 1)) / colCount;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                _StatTile(
                  width: w,
                  label: 'CER (Char Error)',
                  value: '${(ocrResult.cer * 100).toStringAsFixed(1)}%',
                  color: AppColors.maroon,
                ),
                _StatTile(
                  width: w,
                  label: 'WER (Word Error)',
                  value: '${(ocrResult.wer * 100).toStringAsFixed(1)}%',
                  color: AppColors.ink,
                ),
                _StatTile(
                  width: w,
                  label: 'Edit Distance',
                  value: '${ocrResult.charEdits} edits',
                  color: AppColors.ink,
                ),
                _StatTile(
                  width: w,
                  label: 'Ink Coverage',
                  value: '${(projection.inkRatio * 100).toStringAsFixed(1)}%',
                  color: AppColors.ink,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _OcrTextPreview extends StatelessWidget {
  const _OcrTextPreview({
    required this.text,
    required this.noise,
    required this.blur,
    required this.skew,
    required this.threshold,
    required this.binarized,
  });

  final String text;
  final double noise;
  final double blur;
  final double skew;
  final int threshold;
  final bool binarized;

  @override
  Widget build(BuildContext context) {
    final bgColor = binarized
        ? (threshold > 205 ? const Color(0xFFE2E8F0) : Colors.white)
        : const Color(0xFFF8FAFC);
    final inkAlpha = binarized
        ? (threshold < 60 ? 0.35 : 1.0)
        : (1.0 - (blur / 6.0)).clamp(0.45, 1.0);
    final inkColor = binarized
        ? const Color(0xFF111827).withValues(alpha: inkAlpha)
        : const Color(0xFF1E293B).withValues(alpha: inkAlpha);

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 82,
        width: double.infinity,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFD6D3D1)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: skew * math.pi / 180.0,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.8,
                      color: inkColor,
                      shadows: blur > 0
                          ? [
                              Shadow(
                                color: inkColor.withValues(alpha: 0.45),
                                blurRadius: blur * 3.0,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            if (noise > 0 || (binarized && threshold > 180))
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _NoiseOverlayPainter(
                      noise: noise,
                      threshold: threshold,
                      binarized: binarized,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoiseOverlayPainter extends CustomPainter {
  const _NoiseOverlayPainter({
    required this.noise,
    required this.threshold,
    required this.binarized,
  });

  final double noise;
  final int threshold;
  final bool binarized;

  @override
  void paint(Canvas canvas, Size size) {
    final extraThresh =
        binarized ? math.max(0, (threshold - 160) * 1.4).round() : 0;
    final count = (noise * 6).round() + extraThresh;
    final paint = Paint()
      ..color = binarized
          ? const Color(0xFF111827).withValues(alpha: 0.65)
          : const Color(0xFF64748B).withValues(alpha: 0.45);
    for (var i = 0; i < count; i++) {
      final rx = ai6SeededRand(i * 19 + noise.round()) * size.width;
      final ry = ai6SeededRand(i * 37 + threshold) * size.height;
      canvas.drawRect(Rect.fromLTWH(rx, ry, 2.0, 2.0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NoiseOverlayPainter oldDelegate) =>
      oldDelegate.noise != noise ||
      oldDelegate.threshold != threshold ||
      oldDelegate.binarized != binarized;
}

class _ProjectionPainter extends CustomPainter {
  const _ProjectionPainter({required this.bars});
  final List<double> bars;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final barW = size.width / bars.length;
    final paint = Paint()..color = AppColors.maroon.withValues(alpha: 0.78);
    for (var i = 0; i < bars.length; i++) {
      final h = (bars[i] / 70.0).clamp(0.0, 1.0) * (size.height - 10);
      canvas.drawRect(
        Rect.fromLTWH(
          i * barW + 0.5,
          size.height - 5 - h,
          math.max(1.0, barW - 1.0),
          h,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProjectionPainter oldDelegate) =>
      oldDelegate.bars != bars;
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.width,
    required this.label,
    required this.value,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}
