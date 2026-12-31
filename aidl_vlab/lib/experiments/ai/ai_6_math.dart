import 'dart:math' as math;

/// Sample presets matching website `components/simulations/ai/OcrSim.tsx`.
enum Ai6Sample {
  hello('HELLO WORLD'),
  ocr('OCR LAB 2026'),
  aidl('AI VIRTUAL LAB');

  const Ai6Sample(this.text);
  final String text;
}

const Map<String, String> ai6ConfusionMap = {
  'O': '0',
  '0': 'O',
  'B': '8',
  'E': 'F',
  'I': '1',
  'L': 'I',
  'S': '5',
  'A': '4',
  'G': '6',
  'Z': '2',
  'T': '7',
};

int levenshteinDistance(String a, String b) {
  final m = a.length;
  final n = b.length;
  final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
  for (var i = 0; i <= m; i++) {
    dp[i][0] = i;
  }
  for (var j = 0; j <= n; j++) {
    dp[0][j] = j;
  }
  for (var i = 1; i <= m; i++) {
    for (var j = 1; j <= n; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      dp[i][j] = math.min(
        math.min(dp[i - 1][j] + 1, dp[i][j - 1] + 1),
        dp[i - 1][j - 1] + cost,
      );
    }
  }
  return dp[m][n];
}

double ai6SeededRand(num seed) {
  final x = math.sin(seed * 9301 + 49297) * 233280;
  return x - x.floorToDouble();
}

class Ai6OcrResult {
  const Ai6OcrResult({
    required this.output,
    required this.charEdits,
    required this.cer,
    required this.wer,
  });

  final String output;
  final int charEdits;
  final double cer;
  final double wer;
}

Ai6OcrResult simulateOcrRecognition({
  required String reference,
  required double noise,
  required double blur,
  required double skew,
  required int threshold,
}) {
  final thresholdPenalty = (threshold - 128).abs() / 120.0;
  final degradation =
      noise * 0.014 + blur * 0.13 + skew.abs() * 0.075 + thresholdPenalty * 0.45;

  final recognised = <String>[];
  for (var idx = 0; idx < reference.length; idx++) {
    final ch = reference[idx];
    if (ch == ' ') {
      recognised.add(' ');
      continue;
    }
    final r = ai6SeededRand(
      idx * 31 + (noise * 7 + blur * 13 + skew.abs() * 19 + threshold).round(),
    );
    if (threshold > 205 && r < 0.45) {
      recognised.add('#');
      continue;
    }
    if (threshold < 60 && r < 0.55) {
      continue;
    }
    if (r < degradation * 0.72) {
      if (r < degradation * 0.18 && blur > 1.2) {
        continue;
      }
      recognised.add(ai6ConfusionMap[ch] ?? (r < 0.3 ? '?' : ch));
    } else {
      recognised.add(ch);
    }
  }

  final output = recognised.join();
  final charEdits = levenshteinDistance(reference, output);
  final cer = reference.isEmpty ? 0.0 : charEdits / reference.length;

  final refWords = reference.split(' ');
  final outWords = output.trim().isEmpty
      ? <String>[]
      : output.trim().split(RegExp(r'\s+'));
  var wordErrors = 0;
  final maxLen = math.max(refWords.length, outWords.length);
  for (var i = 0; i < maxLen; i++) {
    final rw = i < refWords.length ? refWords[i] : null;
    final ow = i < outWords.length ? outWords[i] : null;
    if (rw != ow) wordErrors++;
  }
  final wer = refWords.isEmpty ? 0.0 : wordErrors / refWords.length;

  return Ai6OcrResult(
    output: output,
    charEdits: charEdits,
    cer: cer,
    wer: wer,
  );
}

/// Computes a fast deterministic vertical projection profile and ink ratio
/// for a synthetic rasterized representation of [text].
class Ai6ProjectionData {
  const Ai6ProjectionData({
    required this.bars,
    required this.inkRatio,
  });

  final List<double> bars;
  final double inkRatio;
}

Ai6ProjectionData computeSyntheticProjection({
  required String text,
  required double noise,
  required double blur,
  required double skew,
  required int threshold,
}) {
  const barCount = 76;
  final bars = List<double>.filled(barCount, 0.0);
  final len = math.max(1, text.length);
  final startX = 6.0;
  final spanX = barCount - 12.0;
  final charWidth = spanX / len;
  final skewShift = (skew.abs() / 5.0) * 1.4;
  final blurSpread = blur * 0.9;
  final threshBoost = ((threshold - 128) / 90.0);

  var inkSum = 0.0;
  for (var i = 0; i < barCount; i++) {
    final normX = (i - startX) / charWidth;
    final idx = normX.floor();
    var col = 0.0;
    if (idx >= 0 && idx < text.length && text[idx] != ' ') {
      final frac = normX - idx;
      final isEdge = frac > 0.14 && frac < 0.86;
      if (isEdge) {
        final chCode = text.codeUnitAt(idx);
        final density = 0.52 + 0.36 * (0.5 + 0.5 * math.sin(chCode * 1.7 + frac * 9.0));
        col = density * 56.0;
      }
    }

    // Skew & blur merge valleys between character peaks.
    col += (skewShift * 8.0 + blurSpread * 7.5) *
        (0.4 + 0.6 * ai6SeededRand(i * 11 + text.length));

    // Noise adds speckle energy.
    col += (noise / 40.0) * 26.0 * ai6SeededRand(i * 17 + noise.round() * 3);

    // Threshold adjusts ink thickness globally.
    if (threshBoost > 0) {
      col += threshBoost * 24.0;
    } else {
      col *= math.max(0.12, 1.0 + threshBoost * 0.85);
    }

    final clamped = col.clamp(0.0, 70.0);
    bars[i] = clamped;
    inkSum += clamped / 70.0;
  }

  return Ai6ProjectionData(
    bars: bars,
    inkRatio: (inkSum / barCount).clamp(0.0, 1.0),
  );
}
