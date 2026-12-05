import 'dart:math' as math;

import 'package:flutter/material.dart';

enum TwinNodeKind { core, beacon, cluster, gem }

class TwinArcSegment {
  const TwinArcSegment({
    required this.key,
    required this.fraction,
    required this.color,
  });

  final String key;
  final double fraction;
  final Color color;
}

/// Một thực thể hologram 3D trong không gian (x, y, z) với y hướng lên.
class TwinNode {
  const TwinNode({
    required this.id,
    required this.kind,
    required this.x,
    required this.z,
    required this.color,
    this.y = 0,
    this.radius = 0.8,
    this.crystalRadius = 0.45,
    this.crystalHeight = 0.72,
    this.elevation = 0.9,
    this.starCount = 0,
    this.hollow = false,
    this.pulse = false,
    this.interactive = true,
    this.orbitDots = 0,
    this.segments = const [],
    this.title,
    this.subtitle,
    this.badge,
  });

  final String id;
  final TwinNodeKind kind;
  final double x;
  final double y;
  final double z;
  final Color color;

  /// Bán kính bệ lục giác 3D (world units).
  final double radius;

  /// Bán kính & chiều cao biểu tượng 3D nổi phía trên.
  final double crystalRadius;
  final double crystalHeight;

  /// Độ cao biểu tượng lơ lửng so với bệ (thể hiện mức ưu tiên / thời gian chờ).
  final double elevation;

  /// Số icon ngôi sao 3D cần vẽ (1, 2 hoặc 3; 0 = lõi trung tâm).
  final int starCount;

  /// `true` khi 0 hồ sơ: vẽ ngôi sao 3D dạng wireframe hologram mảnh thay vì khối đặc.
  final bool hollow;

  /// Hiện vòng cảnh báo nhẹ (dùng cho hồ sơ chưa nhận / kháng cáo).
  final bool pulse;
  final bool interactive;

  /// Số vệ tinh nhỏ quay quanh (biểu thị hồ sơ đang hoạt động).
  final int orbitDots;

  /// Các cung màu quanh vòng năng lượng bệ (Chưa nhận / Đang xử lý / Đã kết luận).
  final List<TwinArcSegment> segments;

  final String? title;
  final String? subtitle;
  final String? badge;

  TwinNode animated(double t) => TwinNode(
    id: id,
    kind: kind,
    x: x,
    y: y * t,
    z: z,
    color: color,
    radius: radius * (0.4 + 0.6 * t),
    crystalRadius: crystalRadius * t,
    crystalHeight: crystalHeight * t,
    elevation: elevation * t,
    starCount: starCount,
    hollow: hollow,
    pulse: pulse,
    interactive: interactive,
    orbitDots: orbitDots,
    segments: segments,
    title: title,
    subtitle: subtitle,
    badge: badge,
  );
}

/// Đường tia năng lượng kết nối giữa hai tọa độ trên mặt sàn 3D.
class TwinLink {
  const TwinLink({
    required this.fromX,
    required this.fromZ,
    required this.toX,
    required this.toZ,
    required this.color,
    this.y = 0.14,
  });

  final double fromX;
  final double fromZ;
  final double toX;
  final double toZ;
  final double y;
  final Color color;
}

/// Phép chiếu 3D phối cảnh nhẹ quanh trục đứng (yaw), dùng chung cho vẽ & hit-test.
class TwinProjector {
  TwinProjector({
    required this.size,
    required this.yaw,
    required this.zoom,
    required double extent,
  }) : unit = math.min(size.width, size.height * 1.32) / (2 * extent + 1.8),
       _cos = math.cos(yaw),
       _sin = math.sin(yaw);

  final Size size;
  final double yaw;
  final double zoom;
  final double unit;
  final double _cos;
  final double _sin;

  double depth(double x, double z) => x * _sin + z * _cos;

  double perspectiveForDepth(double rz) =>
      (1 / (1 - (rz * 0.045).clamp(-0.35, 0.35))).clamp(0.76, 1.32);

  Offset project(double x, double y, double z) {
    final rx = x * _cos - z * _sin;
    final rz = x * _sin + z * _cos;
    final p = perspectiveForDepth(rz);
    final scale = unit * zoom * p;
    return Offset(
      size.width / 2 + rx * scale,
      size.height * 0.62 + rz * scale * 0.48 - y * scale,
    );
  }

  double scaleAt(double x, double z) =>
      unit * zoom * perspectiveForDepth(depth(x, z));

  double faceDepth(double nx, double nz) => nx * _sin + nz * _cos;

  double faceScreenX(double nx, double nz) => nx * _cos - nz * _sin;
}

class TwinProjectedNode {
  const TwinProjectedNode({
    required this.node,
    required this.depth,
    required this.baseCenter,
    required this.crystalCenter,
    required this.hitRadius,
    required this.localScale,
  });

  final TwinNode node;
  final double depth;
  final Offset baseCenter;
  final Offset crystalCenter;
  final double hitRadius;
  final double localScale;

  bool contains(Offset point) {
    if ((point - crystalCenter).distance <= hitRadius) return true;
    final dx = (point.dx - baseCenter.dx) / (hitRadius * 1.15);
    final dy = (point.dy - baseCenter.dy) / (hitRadius * 0.62);
    return dx * dx + dy * dy <= 1.0;
  }
}

List<TwinProjectedNode> projectNodes(
  List<TwinNode> nodes,
  TwinProjector projector,
) {
  final projected = <TwinProjectedNode>[];
  for (final node in nodes) {
    final d = projector.depth(node.x, node.z);
    final localScale = projector.scaleAt(node.x, node.z);
    final baseCenter = projector.project(node.x, node.y, node.z);
    final crystalCenter = projector.project(
      node.x,
      node.y + node.elevation,
      node.z,
    );
    final hitRadius = math.max(
      24.0,
      math.max(node.radius, node.crystalRadius * 1.45) * localScale,
    );
    projected.add(
      TwinProjectedNode(
        node: node,
        depth: d,
        baseCenter: baseCenter,
        crystalCenter: crystalCenter,
        hitRadius: hitRadius,
        localScale: localScale,
      ),
    );
  }

  projected.sort((a, b) {
    final aCluster = a.node.kind == TwinNodeKind.cluster;
    final bCluster = b.node.kind == TwinNodeKind.cluster;
    if (aCluster != bCluster) return aCluster ? -1 : 1;
    return a.depth.compareTo(b.depth);
  });
  return projected;
}
