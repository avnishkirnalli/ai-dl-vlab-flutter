import 'dart:math' as math;

/// Exact COCO 17 keypoint names used by PoseNet.
const List<String> ai7KeypointNames = [
  'nose',
  'leftEye',
  'rightEye',
  'leftEar',
  'rightEar',
  'leftShoulder',
  'rightShoulder',
  'leftElbow',
  'rightElbow',
  'leftWrist',
  'rightWrist',
  'leftHip',
  'rightHip',
  'leftKnee',
  'rightKnee',
  'leftAnkle',
  'rightAnkle',
];

const List<String> ai7KeypointLabels = [
  'Nose',
  'L Eye',
  'R Eye',
  'L Ear',
  'R Ear',
  'L Shoulder',
  'R Shoulder',
  'L Elbow',
  'R Elbow',
  'L Wrist',
  'R Wrist',
  'L Hip',
  'R Hip',
  'L Knee',
  'R Knee',
  'L Ankle',
  'R Ankle',
];

/// COCO skeleton edges connecting pairs of keypoint indices.
const List<(int, int)> ai7SkeletonEdges = [
  (0, 1),
  (0, 2),
  (1, 3),
  (2, 4),
  (5, 6),
  (5, 7),
  (7, 9),
  (6, 8),
  (8, 10),
  (5, 11),
  (6, 12),
  (11, 12),
  (11, 13),
  (13, 15),
  (12, 14),
  (14, 16),
];

const int ai7InputSize = 257;
const int ai7Stride = 16;
const int ai7GridSize = 17; // (257 - 1) ~/ 16 + 1

class Ai7Keypoint {
  const Ai7Keypoint({
    required this.x,
    required this.y,
    required this.score,
  });

  /// Coordinate in 257×257 model space.
  final double x;
  final double y;

  /// Confidence score in [0, 1].
  final double score;

  Ai7Keypoint copyWith({double? x, double? y, double? score}) => Ai7Keypoint(
        x: x ?? this.x,
        y: y ?? this.y,
        score: score ?? this.score,
      );
}

enum Ai7PosePreset {
  standing('Standing'),
  squat('Squat'),
  waving('Waving'),
  occluded('Occluded');

  const Ai7PosePreset(this.label);
  final String label;
}

List<Ai7Keypoint> buildPosePreset(Ai7PosePreset preset) {
  switch (preset) {
    case Ai7PosePreset.standing:
      return const [
        Ai7Keypoint(x: 128, y: 40, score: 0.98), // nose
        Ai7Keypoint(x: 136, y: 34, score: 0.96), // l eye
        Ai7Keypoint(x: 120, y: 34, score: 0.95), // r eye
        Ai7Keypoint(x: 145, y: 38, score: 0.88), // l ear
        Ai7Keypoint(x: 111, y: 38, score: 0.89), // r ear
        Ai7Keypoint(x: 158, y: 74, score: 0.97), // l shoulder
        Ai7Keypoint(x: 98, y: 74, score: 0.96), // r shoulder
        Ai7Keypoint(x: 170, y: 116, score: 0.92), // l elbow
        Ai7Keypoint(x: 86, y: 116, score: 0.93), // r elbow
        Ai7Keypoint(x: 176, y: 156, score: 0.86), // l wrist
        Ai7Keypoint(x: 80, y: 156, score: 0.85), // r wrist
        Ai7Keypoint(x: 146, y: 144, score: 0.95), // l hip
        Ai7Keypoint(x: 110, y: 144, score: 0.94), // r hip
        Ai7Keypoint(x: 148, y: 192, score: 0.91), // l knee
        Ai7Keypoint(x: 108, y: 192, score: 0.92), // r knee
        Ai7Keypoint(x: 150, y: 236, score: 0.87), // l ankle
        Ai7Keypoint(x: 106, y: 236, score: 0.88), // r ankle
      ];
    case Ai7PosePreset.squat:
      return const [
        Ai7Keypoint(x: 128, y: 72, score: 0.96),
        Ai7Keypoint(x: 135, y: 66, score: 0.93),
        Ai7Keypoint(x: 121, y: 66, score: 0.92),
        Ai7Keypoint(x: 144, y: 70, score: 0.84),
        Ai7Keypoint(x: 112, y: 70, score: 0.83),
        Ai7Keypoint(x: 158, y: 106, score: 0.95),
        Ai7Keypoint(x: 98, y: 106, score: 0.94),
        Ai7Keypoint(x: 178, y: 124, score: 0.89),
        Ai7Keypoint(x: 78, y: 124, score: 0.90),
        Ai7Keypoint(x: 198, y: 104, score: 0.81),
        Ai7Keypoint(x: 58, y: 104, score: 0.82),
        Ai7Keypoint(x: 148, y: 168, score: 0.93),
        Ai7Keypoint(x: 108, y: 168, score: 0.93),
        Ai7Keypoint(x: 178, y: 192, score: 0.88),
        Ai7Keypoint(x: 78, y: 192, score: 0.87),
        Ai7Keypoint(x: 160, y: 234, score: 0.82),
        Ai7Keypoint(x: 96, y: 234, score: 0.84),
      ];
    case Ai7PosePreset.waving:
      return const [
        Ai7Keypoint(x: 128, y: 42, score: 0.98),
        Ai7Keypoint(x: 136, y: 36, score: 0.95),
        Ai7Keypoint(x: 120, y: 36, score: 0.96),
        Ai7Keypoint(x: 145, y: 40, score: 0.86),
        Ai7Keypoint(x: 111, y: 40, score: 0.89),
        Ai7Keypoint(x: 158, y: 76, score: 0.96),
        Ai7Keypoint(x: 98, y: 76, score: 0.97),
        Ai7Keypoint(x: 170, y: 118, score: 0.91),
        Ai7Keypoint(x: 68, y: 74, score: 0.95), // r elbow raised
        Ai7Keypoint(x: 174, y: 158, score: 0.84),
        Ai7Keypoint(x: 54, y: 34, score: 0.90), // r wrist waving up
        Ai7Keypoint(x: 146, y: 146, score: 0.94),
        Ai7Keypoint(x: 110, y: 146, score: 0.95),
        Ai7Keypoint(x: 148, y: 192, score: 0.90),
        Ai7Keypoint(x: 108, y: 192, score: 0.91),
        Ai7Keypoint(x: 150, y: 236, score: 0.86),
        Ai7Keypoint(x: 106, y: 236, score: 0.87),
      ];
    case Ai7PosePreset.occluded:
      return const [
        Ai7Keypoint(x: 128, y: 40, score: 0.98),
        Ai7Keypoint(x: 136, y: 34, score: 0.95),
        Ai7Keypoint(x: 120, y: 34, score: 0.94),
        Ai7Keypoint(x: 145, y: 38, score: 0.82),
        Ai7Keypoint(x: 111, y: 38, score: 0.34), // partially hidden
        Ai7Keypoint(x: 158, y: 74, score: 0.95),
        Ai7Keypoint(x: 98, y: 74, score: 0.89),
        Ai7Keypoint(x: 170, y: 116, score: 0.86),
        Ai7Keypoint(x: 84, y: 118, score: 0.44), // occluded
        Ai7Keypoint(x: 176, y: 156, score: 0.42), // low conf wrist
        Ai7Keypoint(x: 78, y: 158, score: 0.15), // hidden wrist
        Ai7Keypoint(x: 146, y: 144, score: 0.88),
        Ai7Keypoint(x: 110, y: 144, score: 0.48),
        Ai7Keypoint(x: 148, y: 192, score: 0.67),
        Ai7Keypoint(x: 108, y: 192, score: 0.28),
        Ai7Keypoint(x: 150, y: 236, score: 0.32),
        Ai7Keypoint(x: 106, y: 236, score: 0.18),
      ];
  }
}

/// Exact PoseNet heat-map size formula: (inputSize - 1) / stride + 1.
int heatMapSize(int inputSize, int stride) => ((inputSize - 1) ~/ stride) + 1;

/// Exact PoseNet keypoint decoding formula: (col * stride + dx, row * stride + dy).
(double, double) modelPoint(
  int column,
  int row,
  int stride,
  double dx,
  double dy,
) =>
    (column * stride + dx, row * stride + dy);

/// Exact joint angle formula matching `geometry.ts`: arccos((u · v) / (|u| |v|)) in degrees.
double? angleDegrees(
  (double, double) a,
  (double, double) b,
  (double, double) c,
) {
  final ux = a.$1 - b.$1;
  final uy = a.$2 - b.$2;
  final vx = c.$1 - b.$1;
  final vy = c.$2 - b.$2;
  final len = math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy);
  if (!len.isFinite || len == 0) return null;
  final cosTheta = ((ux * vx + uy * vy) / len).clamp(-1.0, 1.0);
  return math.acos(cosTheta) * 180.0 / math.pi;
}

double computePoseScore(List<Ai7Keypoint> keypoints) {
  if (keypoints.isEmpty) return 0.0;
  return keypoints.fold<double>(0.0, (s, k) => s + k.score) / keypoints.length;
}

/// Returns decoded `(col, row, dx, dy)` for a model-space keypoint.
({int col, int row, double dx, double dy}) decodeOffsetFromPoint(Ai7Keypoint kp) {
  final col = (kp.x / ai7Stride).round().clamp(0, ai7GridSize - 1);
  final row = (kp.y / ai7Stride).round().clamp(0, ai7GridSize - 1);
  final dx = kp.x - col * ai7Stride;
  final dy = kp.y - row * ai7Stride;
  return (col: col, row: row, dx: dx, dy: dy);
}

/// Generates a 17×17 Gaussian confidence heatmap centered on [kp].
List<List<double>> computeKeypointHeatmap(Ai7Keypoint kp) {
  final gx = kp.x / ai7Stride;
  final gy = kp.y / ai7Stride;
  final sigma2 = kp.score > 0.5 ? 1.8 : 3.2;
  return List.generate(ai7GridSize, (r) {
    return List.generate(ai7GridSize, (c) {
      final d2 = (c - gx) * (c - gx) + (r - gy) * (r - gy);
      return (kp.score * math.exp(-d2 / (2 * sigma2))).clamp(0.0, 1.0);
    });
  });
}
