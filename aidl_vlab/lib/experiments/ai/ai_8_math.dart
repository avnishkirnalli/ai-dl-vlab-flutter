import 'dart:math' as math;

import 'package:flutter/material.dart';

enum Ai8StageView { raw, conf, nms }

class Ai8RawBox {
  const Ai8RawBox({
    required this.id,
    required this.label,
    required this.score,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.color,
  });

  final String id;
  final String label;
  final double score;
  final double x;
  final double y;
  final double w;
  final double h;
  final Color color;
}

class Ai8Scene {
  const Ai8Scene({
    required this.id,
    required this.name,
    required this.sky,
    required this.ground,
    required this.boxes,
  });

  final String id;
  final String name;
  final Color sky;
  final Color ground;
  final List<Ai8RawBox> boxes;
}

const List<Ai8Scene> ai8Scenes = [
  Ai8Scene(
    id: 'street',
    name: 'Street Scene',
    sky: Color(0xFFE0F2FE),
    ground: Color(0xFFCBD5E1),
    boxes: [
      Ai8RawBox(id: 'B1', label: 'car', score: 0.92, x: 75, y: 175, w: 175, h: 95, color: Color(0xFF2563EB)),
      Ai8RawBox(id: 'B2', label: 'car', score: 0.78, x: 92, y: 185, w: 165, h: 88, color: Color(0xFF2563EB)),
      Ai8RawBox(id: 'B3', label: 'car', score: 0.41, x: 64, y: 168, w: 190, h: 105, color: Color(0xFF2563EB)),
      Ai8RawBox(id: 'B4', label: 'person', score: 0.88, x: 325, y: 145, w: 68, h: 145, color: Color(0xFF15803D)),
      Ai8RawBox(id: 'B5', label: 'person', score: 0.63, x: 336, y: 152, w: 62, h: 136, color: Color(0xFF15803D)),
      Ai8RawBox(id: 'B6', label: 'traffic light', score: 0.74, x: 470, y: 55, w: 42, h: 96, color: Color(0xFFD97706)),
      Ai8RawBox(id: 'B7', label: 'car', score: 0.24, x: 430, y: 190, w: 120, h: 72, color: Color(0xFF2563EB)),
    ],
  ),
  Ai8Scene(
    id: 'desk',
    name: 'Workspace Desk',
    sky: Color(0xFFFEF3C7),
    ground: Color(0xFFD6D3D1),
    boxes: [
      Ai8RawBox(id: 'B1', label: 'laptop', score: 0.94, x: 140, y: 110, w: 200, h: 145, color: Color(0xFF800000)),
      Ai8RawBox(id: 'B2', label: 'laptop', score: 0.71, x: 155, y: 122, w: 185, h: 132, color: Color(0xFF800000)),
      Ai8RawBox(id: 'B3', label: 'cup', score: 0.85, x: 405, y: 175, w: 65, h: 82, color: Color(0xFF0284C7)),
      Ai8RawBox(id: 'B4', label: 'cup', score: 0.44, x: 412, y: 180, w: 60, h: 78, color: Color(0xFF0284C7)),
      Ai8RawBox(id: 'B5', label: 'phone', score: 0.61, x: 65, y: 195, w: 54, h: 76, color: Color(0xFF7C3AED)),
      Ai8RawBox(id: 'B6', label: 'keyboard', score: 0.29, x: 165, y: 245, w: 165, h: 48, color: Color(0xFF0F766E)),
    ],
  ),
  Ai8Scene(
    id: 'park',
    name: 'Park & Pets',
    sky: Color(0xFFDBEAFE),
    ground: Color(0xFFBBF7D0),
    boxes: [
      Ai8RawBox(id: 'B1', label: 'dog', score: 0.90, x: 120, y: 170, w: 135, h: 105, color: Color(0xFFB45309)),
      Ai8RawBox(id: 'B2', label: 'dog', score: 0.75, x: 134, y: 178, w: 128, h: 98, color: Color(0xFFB45309)),
      Ai8RawBox(id: 'B3', label: 'person', score: 0.86, x: 295, y: 95, w: 95, h: 190, color: Color(0xFF15803D)),
      Ai8RawBox(id: 'B4', label: 'bicycle', score: 0.69, x: 410, y: 165, w: 145, h: 112, color: Color(0xFF2563EB)),
      Ai8RawBox(id: 'B5', label: 'bicycle', score: 0.31, x: 422, y: 172, w: 132, h: 102, color: Color(0xFF2563EB)),
    ],
  ),
];

class Ai8Rect {
  const Ai8Rect({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final double x;
  final double y;
  final double w;
  final double h;

  Ai8Rect copyWith({double? x, double? y}) => Ai8Rect(
        x: x ?? this.x,
        y: y ?? this.y,
        w: w,
        h: h,
      );
}

class Ai8IoUMetrics {
  const Ai8IoUMetrics({
    required this.inter,
    required this.areaA,
    required this.areaB,
    required this.union,
    required this.iou,
  });

  final double inter;
  final double areaA;
  final double areaB;
  final double union;
  final double iou;
}

Ai8IoUMetrics computeIoU(Ai8Rect a, Ai8Rect b) {
  final x1 = math.max(a.x, b.x);
  final y1 = math.max(a.y, b.y);
  final x2 = math.min(a.x + a.w, b.x + b.w);
  final y2 = math.min(a.y + a.h, b.y + b.h);
  final inter = math.max(0.0, x2 - x1) * math.max(0.0, y2 - y1);
  final areaA = a.w * a.h;
  final areaB = b.w * b.h;
  final union = areaA + areaB - inter;
  return Ai8IoUMetrics(
    inter: inter,
    areaA: areaA,
    areaB: areaB,
    union: union,
    iou: union > 0 ? inter / union : 0.0,
  );
}

class Ai8SuppressedInfo {
  const Ai8SuppressedInfo({required this.by, required this.iou});
  final String by;
  final double iou;
}

class Ai8PipelineResult {
  const Ai8PipelineResult({
    required this.rawCount,
    required this.confCount,
    required this.afterConfIds,
    required this.kept,
    required this.keptIds,
    required this.suppressedBy,
  });

  final int rawCount;
  final int confCount;
  final Set<String> afterConfIds;
  final List<Ai8RawBox> kept;
  final Set<String> keptIds;
  final Map<String, Ai8SuppressedInfo> suppressedBy;
}

Ai8PipelineResult runYoloPipeline({
  required Ai8Scene scene,
  required double confThresh,
  required double iouThresh,
}) {
  final afterConf = scene.boxes.where((b) => b.score >= confThresh).toList();
  final afterConfIds = afterConf.map((b) => b.id).toSet();
  final sorted = List<Ai8RawBox>.from(afterConf)
    ..sort((a, b) => b.score.compareTo(a.score));

  final kept = <Ai8RawBox>[];
  final suppressedBy = <String, Ai8SuppressedInfo>{};

  for (final box in sorted) {
    Ai8SuppressedInfo? sup;
    for (final k in kept) {
      if (k.label != box.label) continue;
      final res = computeIoU(
        Ai8Rect(x: box.x, y: box.y, w: box.w, h: box.h),
        Ai8Rect(x: k.x, y: k.y, w: k.w, h: k.h),
      );
      if (res.iou > iouThresh) {
        sup = Ai8SuppressedInfo(by: k.id, iou: res.iou);
        break;
      }
    }
    if (sup != null) {
      suppressedBy[box.id] = sup;
    } else {
      kept.add(box);
    }
  }

  return Ai8PipelineResult(
    rawCount: scene.boxes.length,
    confCount: afterConf.length,
    afterConfIds: afterConfIds,
    kept: kept,
    keptIds: kept.map((b) => b.id).toSet(),
    suppressedBy: suppressedBy,
  );
}
