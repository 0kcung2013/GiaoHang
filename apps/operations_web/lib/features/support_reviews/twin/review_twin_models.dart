import 'dart:math' as math;

import '../support_review_labels.dart';
import '../support_review_repository.dart';
import 'review_hud_theme.dart';
import 'review_twin_data.dart';
import 'review_twin_palette.dart';
import 'review_twin_scene.dart';

/// Góc nhìn ban đầu cân đối: 1★ trái-trước, 2★ giữa-trên, 3★ phải-trước,
/// bao quanh lõi radar trung tâm tại (0, 0) không bị che nhãn.
const reviewTwinInitialYaw = 0.0;
const reviewTwinOverviewExtent = 4.6;
const reviewTwinOrbitRadius = 2.8;

class TwinModel {
  const TwinModel({
    required this.nodes,
    required this.links,
    required this.extent,
  });

  final List<TwinNode> nodes;
  final List<TwinLink> links;
  final double extent;
}

/// Tọa độ tam giác đều quanh tâm (0, 0):
/// 1★ bên trái phía trước, 2★ chính giữa phía trên, 3★ bên phải phía trước.
(double x, double z) reviewTwinStarPosition(int rating) => switch (rating) {
  1 => (-reviewTwinOrbitRadius * 0.88, reviewTwinOrbitRadius * 0.48),
  2 => (0.0, -reviewTwinOrbitRadius * 0.92),
  _ => (reviewTwinOrbitRadius * 0.88, reviewTwinOrbitRadius * 0.48),
};

String reviewStarsGlyph(int rating) => '★' * rating.clamp(1, 5);

/// Tổng quan 3D Hologram: Lõi Radar ở tâm (0, 0) + 3 Trạm Ngôi Sao 3D nổi
/// đúng số sao (★, ★★, ★★★) với vòng năng lượng chia tỷ lệ trạng thái.
TwinModel buildReviewOverviewModel(List<ReviewStarStats> stats) {
  final nodes = <TwinNode>[];
  final links = <TwinLink>[];
  final totalAll = stats.fold<int>(0, (sum, s) => sum + s.total);
  final maxTotal = stats.fold<int>(1, (m, s) => math.max(m, s.total));

  // Lõi hologram thấp gọn ngay tâm đĩa radar (0, 0) để không che các trạm sao.
  nodes.add(
    TwinNode(
      id: 'core:overview',
      kind: TwinNodeKind.core,
      x: 0,
      z: 0,
      color: ReviewHudColors.cyan,
      radius: 0.78,
      crystalRadius: 0.28,
      crystalHeight: 0.44,
      elevation: 0.45,
      hollow: totalAll == 0,
      interactive: false,
      title: 'TỔNG 1–3★',
      subtitle: '$totalAll hồ sơ',
    ),
  );

  for (final s in stats) {
    final (x, z) = reviewTwinStarPosition(s.rating);
    final accent = s.rating == 1
        ? ReviewHudColors.red
        : s.rating == 2
        ? ReviewHudColors.amber
        : ReviewHudColors.cyan;

    final ratio = s.total == 0 ? 0.0 : (s.total / maxTotal).clamp(0.3, 1.0);
    final segments = <TwinArcSegment>[
      if (s.total > 0) ...[
        if (s.fresh > 0)
          TwinArcSegment(
            key: 'new',
            fraction: s.fresh / s.total,
            color: twinNewColor,
          ),
        if (s.inProgress > 0)
          TwinArcSegment(
            key: 'progress',
            fraction: s.inProgress / s.total,
            color: twinProgressColor,
          ),
        if (s.closed > 0)
          TwinArcSegment(
            key: 'closed',
            fraction: s.closed / s.total,
            color: twinClosedColor,
          ),
      ],
    ];

    final defaultScope = s.fresh > 0
        ? 'new'
        : s.active > 0
        ? 'active'
        : s.closed > 0
        ? 'closed'
        : 'active';

    links.add(
      TwinLink(
        fromX: 0,
        fromZ: 0,
        toX: x,
        toZ: z,
        color: s.total > 0 ? accent : ReviewHudColors.borderStrong,
      ),
    );

    nodes.add(
      TwinNode(
        id: 'star:${s.rating}:$defaultScope',
        kind: TwinNodeKind.beacon,
        x: x,
        z: z,
        color: accent,
        radius: 1.08,
        crystalRadius: 0.44 + 0.16 * ratio,
        crystalHeight: 0.68 + 0.24 * ratio,
        elevation: 0.86 + 0.34 * ratio,
        starCount: s.rating,
        hollow: s.total == 0,
        pulse: s.fresh > 0 || s.appeals > 0,
        orbitDots: math.min(5, s.active),
        segments: segments,
        badge: reviewStarsGlyph(s.rating),
        title: '${s.total} hồ sơ',
        subtitle: s.total == 0
            ? 'Không có hồ sơ'
            : s.fresh > 0
            ? '${s.fresh} chưa nhận · ${s.active} cần xử lý'
            : s.active > 0
            ? '${s.active} đang xác minh'
            : '${s.closed} đã kết luận',
      ),
    );
  }

  return TwinModel(
    nodes: nodes,
    links: links,
    extent: reviewTwinOverviewExtent,
  );
}

/// Chi tiết 1 mức sao: Đảo Lục Giác Lý Do nối với Lõi Sao + từng hồ sơ là một
/// ngôi sao 3D phát sáng (nổi cao hơn = chờ lâu hơn, màu = trạng thái).
TwinModel buildReviewDetailModel(
  List<ReviewRow> items, {
  int rating = 1,
  DateTime? now,
}) {
  final current = (now ?? DateTime.now()).toUtc();
  final groups = <String, List<ReviewRow>>{};
  for (final item in items) {
    final raw = item['category'] as String?;
    final key = reviewCategories.containsKey(raw) ? raw! : 'other';
    groups.putIfAbsent(key, () => []).add(item);
  }
  final keys = reviewCategories.keys.where(groups.containsKey).toList();
  if (keys.isEmpty) {
    return const TwinModel(nodes: [], links: [], extent: 3.6);
  }

  final nodes = <TwinNode>[];
  final links = <TwinLink>[];
  final starColor = rating == 1
      ? ReviewHudColors.red
      : rating == 2
      ? ReviewHudColors.amber
      : ReviewHudColors.cyan;

  final singleGroup = keys.length == 1;
  final orbit = singleGroup ? 0.0 : (keys.length <= 3 ? 2.45 : 2.95);

  if (!singleGroup) {
    nodes.add(
      TwinNode(
        id: 'core:detail',
        kind: TwinNodeKind.core,
        x: 0,
        z: 0,
        color: starColor,
        radius: 0.72,
        crystalRadius: 0.34,
        crystalHeight: 0.52,
        elevation: 0.72,
        starCount: rating,
        interactive: false,
        badge: reviewStarsGlyph(rating),
        title: '${items.length} hồ sơ',
      ),
    );
  }

  for (var i = 0; i < keys.length; i++) {
    final key = keys[i];
    final cases = groups[key]!;
    final angle = -math.pi / 2 + (2 * math.pi * i) / keys.length;
    final cx = singleGroup ? 0.0 : math.cos(angle) * orbit;
    final cz = singleGroup ? 0.0 : math.sin(angle) * orbit;
    final islandRadius = singleGroup ? 2.05 : 1.38;

    if (!singleGroup) {
      links.add(
        TwinLink(fromX: 0, fromZ: 0, toX: cx, toZ: cz, color: starColor),
      );
    }

    nodes.add(
      TwinNode(
        id: 'cluster:$key',
        kind: TwinNodeKind.cluster,
        x: cx,
        z: cz,
        color: ReviewHudColors.cyan,
        radius: islandRadius,
        elevation: 0.08,
        interactive: false,
        title: '${reviewCategories[key]} · ${cases.length}',
      ),
    );

    final gemOrbit = cases.length == 1
        ? 0.0
        : math.min(islandRadius * 0.56, 0.42 + cases.length * 0.08);
    for (var j = 0; j < cases.length; j++) {
      final row = cases[j];
      final created = DateTime.tryParse('${row['created_at']}');
      final days = created == null
          ? 0.0
          : current.difference(created.toUtc()).inHours / 24;
      final ring = j ~/ 8;
      final slotCount = math.min(8, cases.length - ring * 8);
      final slotAngle =
          (2 * math.pi * (j % 8)) / math.max(1, slotCount) + ring * 0.4;
      final r = cases.length == 1 ? 0.0 : gemOrbit * (ring == 0 ? 1.0 : 0.52);
      final gx = cx + math.cos(slotAngle) * r;
      final gz = cz + math.sin(slotAngle) * r;
      final color = twinStateColor(row);

      nodes.add(
        TwinNode(
          id: 'case:${row['review_id']}',
          kind: TwinNodeKind.gem,
          x: gx,
          z: gz,
          y: 0.08,
          color: color,
          radius: 0.34,
          crystalRadius: cases.length <= 4 ? 0.36 : 0.27,
          crystalHeight: cases.length <= 4 ? 0.56 : 0.42,
          elevation: 0.58 + math.min(1.4, math.max(0.0, days) * 0.2),
          starCount: 1,
          pulse: row['state'] == 'new' || row['appeal_state'] == 'pending',
          title: cases.length <= 6
              ? (row['tracking_code'] as String? ?? 'Hồ sơ')
              : null,
        ),
      );
    }
  }

  return TwinModel(
    nodes: nodes,
    links: links,
    extent: singleGroup ? 3.7 : orbit + 1.85,
  );
}
