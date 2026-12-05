import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../support_review_labels.dart';
import '../support_review_repository.dart';
import 'review_hud_theme.dart';
import 'review_twin_data.dart';
import 'review_twin_models.dart';
import 'review_twin_painter.dart';
import 'review_twin_palette.dart';
import 'review_twin_scene.dart';

/// Mô hình 3D trang Đánh giá xấu (phong cách Command Center HUD đồng bộ tab
/// Giám sát): tổng quan 1–3★ → bấm cột để xem chi tiết → bấm khối hồ sơ để mở
/// khung xử lý bên phải.
class ReviewTwinView extends StatefulWidget {
  const ReviewTwinView({
    required this.repository,
    required this.onOpenCase,
    this.selectedId,
    this.refreshToken = 0,
    super.key,
  });

  final SupportReviewRepository repository;
  final ValueChanged<String> onOpenCase;
  final String? selectedId;

  /// Tăng giá trị này để tải lại số liệu sau khi hồ sơ được xử lý.
  final int refreshToken;

  @override
  State<ReviewTwinView> createState() => _ReviewTwinViewState();
}

class _ReviewTwinViewState extends State<ReviewTwinView>
    with SingleTickerProviderStateMixin {
  late final _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  List<ReviewStarStats>? _stats;
  Object? _statsError;
  int? _rating;
  String _scope = 'active';
  ReviewPage? _detail;
  bool _detailLoading = false;
  Object? _detailError;
  int _request = 0;

  double _yaw = reviewTwinInitialYaw;
  double _zoom = 1;
  String? _hoverId;
  Offset _hoverAt = Offset.zero;
  List<TwinProjectedNode> _projected = const [];

  @override
  void initState() {
    super.initState();
    _loadStats();
    _grow.forward();
  }

  @override
  void didUpdateWidget(covariant ReviewTwinView old) {
    super.didUpdateWidget(old);
    if (old.refreshToken != widget.refreshToken) {
      _loadStats(silent: true);
      if (_rating != null) _loadDetail(silent: true);
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  Future<void> _loadStats({bool silent = false}) async {
    if (!silent) setState(() => _statsError = null);
    try {
      final stats = await loadReviewStarStats(widget.repository);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _statsError = null;
      });
    } catch (error) {
      if (mounted) setState(() => _statsError = error);
    }
  }

  Future<void> _loadDetail({bool silent = false}) async {
    final rating = _rating;
    if (rating == null) return;
    final request = ++_request;
    if (!silent) {
      setState(() {
        _detailLoading = true;
        _detailError = null;
      });
    }
    try {
      final page = await widget.repository.list(
        reviewTwinFilters(scope: _scope, rating: rating),
      );
      if (!mounted || request != _request) return;
      setState(() {
        _detail = page;
        _detailLoading = false;
        _detailError = null;
      });
      if (!silent) _grow.forward(from: 0);
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _detailLoading = false;
        _detailError = error;
      });
    }
  }

  void _openRating(int rating, String scope) {
    setState(() {
      _rating = rating;
      _scope = scope;
      _detail = null;
      _hoverId = null;
    });
    _grow.forward(from: 0);
    _loadDetail();
  }

  void _backToOverview() {
    _request++;
    setState(() {
      _rating = null;
      _detail = null;
      _detailLoading = false;
      _detailError = null;
      _hoverId = null;
    });
    _grow.forward(from: 0);
  }

  void _selectScope(String scope) {
    if (scope == _scope) return;
    setState(() => _scope = scope);
    _loadDetail();
  }

  TwinProjectedNode? _hit(Offset point) {
    for (final item in _projected.reversed) {
      if (item.node.interactive && item.contains(point)) return item;
    }
    return null;
  }

  void _tap(Offset point) {
    final id = _hit(point)?.node.id;
    if (id == null) return;
    final parts = id.split(':');
    if (parts.first == 'star' && parts.length == 3) {
      final rating = int.tryParse(parts[1]);
      if (rating != null) {
        _openRating(rating, reviewTwinScopeForSegment(parts[2]));
      }
    } else if (parts.first == 'case') {
      widget.onOpenCase(parts.sublist(1).join(':'));
    }
  }

  void _hover(Offset point) {
    final id = _hit(point)?.node.id;
    if (id != _hoverId || (id != null && point != _hoverAt)) {
      setState(() {
        _hoverId = id;
        _hoverAt = point;
      });
    }
  }

  void _rotate(double delta) => setState(() => _yaw += delta);

  void _zoomBy(double factor) =>
      setState(() => _zoom = (_zoom * factor).clamp(0.55, 2.2));

  void _resetCamera() => setState(() {
    _yaw = reviewTwinInitialYaw;
    _zoom = 1;
  });

  TwinModel _model() {
    if (_rating == null) return buildReviewOverviewModel(_stats ?? const []);
    return buildReviewDetailModel(_detail?.items ?? const [], rating: _rating!);
  }

  String? _tooltip() {
    final id = _hoverId;
    if (id == null) return null;
    final parts = id.split(':');
    if (parts.first == 'star' && parts.length == 3) {
      final stat = _stats
          ?.where((s) => s.rating == int.tryParse(parts[1]))
          .firstOrNull;
      if (stat == null) return null;
      return '${stat.rating}★ · Tổng ${stat.total} hồ sơ'
          '\nChưa nhận: ${stat.fresh} · Đang xử lý: ${stat.inProgress} · Đã kết luận: ${stat.closed}'
          '\nBấm vào tinh thể để mở chi tiết';
    }
    if (parts.first == 'case') {
      final caseId = parts.sublist(1).join(':');
      final row = _detail?.items
          .where((item) => item['review_id'] == caseId)
          .firstOrNull;
      if (row == null) return null;
      final state = row['appeal_state'] == 'pending'
          ? reviewAppeals['pending']
          : reviewStates[row['state']];
      return '${row['tracking_code'] ?? '—'} · ${row['rating']}★'
          '\n${state ?? '—'} · ${reviewCategories[row['category']] ?? 'Khác'}'
          '\nGửi ${reviewDate(row['created_at'])}'
          '\nBấm để xử lý ngay bên phải';
    }
    return null;
  }

  String _summary() {
    if (_rating == null) {
      return [
        for (final s in _stats ?? const <ReviewStarStats>[])
          '${s.rating} sao: ${s.total} hồ sơ, ${s.active} cần xử lý',
      ].join('. ');
    }
    return '$_rating sao, ${_detail?.items.length ?? 0} hồ sơ đang hiển thị';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _kpiStrip(),
      const SizedBox(height: 10),
      Expanded(
        child: ReviewHudPanel(
          child: Stack(
            children: [
              Positioned.fill(child: _canvas()),
              Positioned(left: 12, top: 10, right: 56, child: _header()),
              Positioned(right: 10, bottom: 10, child: _controls()),
              Positioned(left: 10, bottom: 10, child: _legend()),
              ..._overlays(),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _kpiStrip() {
    final stats = _stats;
    final total = stats?.fold<int>(0, (s, e) => s + e.total);
    final active = stats?.fold<int>(0, (s, e) => s + e.active);
    final fresh = stats?.fold<int>(0, (s, e) => s + e.fresh);
    final appeals = stats?.fold<int>(0, (s, e) => s + e.appeals);
    final oneStar = stats?.where((s) => s.rating == 1).firstOrNull;

    return Row(
      children: [
        Expanded(
          child: ReviewHudKpiCard(
            value: total == null ? '—' : '$total',
            label: 'Tổng 1–3★',
            subtitle: oneStar == null
                ? 'Đang đồng bộ'
                : '1★: ${oneStar.total} hồ sơ',
            tone: ReviewHudColors.cyan,
            selected: _rating == null,
            onTap: _rating == null ? null : _backToOverview,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ReviewHudKpiCard(
            value: active == null ? '—' : '$active',
            label: 'Cần xử lý',
            subtitle: 'Đang mở xác minh',
            tone: ReviewHudColors.amber,
            selected: _rating != null && _scope == 'active',
            onTap: () => _rating == null
                ? _openRating(1, 'active')
                : _selectScope('active'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ReviewHudKpiCard(
            value: fresh == null ? '—' : '$fresh',
            label: 'Chưa nhận',
            subtitle: 'Ưu tiên tiếp nhận',
            tone: ReviewHudColors.red,
            selected: _rating != null && _scope == 'new',
            onTap: () =>
                _rating == null ? _openRating(1, 'new') : _selectScope('new'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ReviewHudKpiCard(
            value: appeals == null ? '—' : '$appeals',
            label: 'Kháng cáo',
            subtitle: 'Chờ CSKH giải quyết',
            tone: ReviewHudColors.violet,
            selected: _rating != null && _scope == 'appeals',
            onTap: () => _rating == null
                ? _openRating(1, 'appeals')
                : _selectScope('appeals'),
          ),
        ),
      ],
    );
  }

  Widget _canvas() => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      return AnimatedBuilder(
        animation: _grow,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_grow.value);
          final model = _model();
          final projector = TwinProjector(
            size: size,
            yaw: _yaw,
            zoom: _zoom,
            extent: model.extent,
          );
          _projected = projectNodes([
            for (final node in model.nodes) node.animated(t),
          ], projector);
          return Semantics(
            label: _summary(),
            child: MouseRegion(
              cursor: _hoverId != null
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.grab,
              onHover: (event) => _hover(event.localPosition),
              onExit: (_) {
                if (_hoverId != null) setState(() => _hoverId = null);
              },
              child: Listener(
                onPointerSignal: (event) {
                  if (event is PointerScrollEvent) {
                    _zoomBy(math.exp(-event.scrollDelta.dy * 0.0012));
                  }
                },
                child: GestureDetector(
                  key: const Key('review-twin-canvas'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _tap(details.localPosition),
                  onPanUpdate: (details) => _rotate(details.delta.dx * 0.01),
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: ReviewTwinPainter(
                      projector: projector,
                      items: _projected,
                      links: model.links,
                      extent: model.extent,
                      hoveredId: _hoverId,
                      selectedId: widget.selectedId == null
                          ? null
                          : 'case:${widget.selectedId}',
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );

  Widget _header() {
    final rating = _rating;
    final stats = _stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: ReviewHudColors.cyan,
                boxShadow: [
                  BoxShadow(color: ReviewHudColors.cyan, blurRadius: 8),
                ],
              ),
            ),
            if (rating != null) ...[
              Material(
                color: ReviewHudColors.surfaceStrong,
                borderRadius: BorderRadius.circular(4),
                child: InkWell(
                  key: const Key('review-twin-back'),
                  onTap: _backToOverview,
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: ReviewHudColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.arrow_back_rounded,
                          size: 14,
                          color: ReviewHudColors.cyan,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Tổng quan',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: ReviewHudColors.cyan,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: ReviewHudColors.textMuted,
              ),
            ],
            Text(
              rating == null
                  ? 'Tổng quan đánh giá 1–3★'
                  : '$rating★ · ${reviewScopes[_scope]}',
              style: AppTextStyles.labelLarge.copyWith(
                color: ReviewHudColors.text,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          rating == null
              ? 'Bấm trạm sao ★ / ★★ / ★★★ để mở chi tiết · kéo ngang xoay 360°'
              : 'Bấm ngôi sao hồ sơ để xử lý bên phải · nổi cao hơn = chờ lâu hơn',
          style: AppTextStyles.bodySmall.copyWith(
            color: ReviewHudColors.textMuted,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 8),
        if (rating == null)
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: ReviewHudColors.surfaceStrong,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: ReviewHudColors.border),
            ),
            child: Wrap(
              spacing: 2,
              runSpacing: 2,
              children: [
                for (final star in reviewTwinRatings)
                  ReviewHudPillButton(
                    label:
                        '${reviewStarsGlyph(star)} (${stats?.where((s) => s.rating == star).firstOrNull?.total ?? 0})',
                    selected: false,
                    onTap: () => _openRating(star, 'active'),
                  ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: ReviewHudColors.surfaceStrong,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: ReviewHudColors.border),
            ),
            child: Wrap(
              spacing: 2,
              runSpacing: 2,
              children: [
                for (final scope in reviewScopes.entries)
                  ReviewHudPillButton(
                    label:
                        '${scope.value} · ${_detail?.scopes[scope.key] ?? stats?.where((s) => s.rating == rating).firstOrNull?.let(scope.key) ?? 0}',
                    selected: scope.key == _scope,
                    onTap: () => _selectScope(scope.key),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _controls() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _tool(Icons.rotate_left_rounded, 'Xoay trái', () => _rotate(-0.3)),
      const SizedBox(height: 4),
      _tool(Icons.rotate_right_rounded, 'Xoay phải', () => _rotate(0.3)),
      const SizedBox(height: 4),
      _tool(Icons.add_rounded, 'Phóng to', () => _zoomBy(1.2)),
      const SizedBox(height: 4),
      _tool(Icons.remove_rounded, 'Thu nhỏ', () => _zoomBy(1 / 1.2)),
      const SizedBox(height: 4),
      _tool(
        Icons.center_focus_strong_rounded,
        'Đặt lại góc nhìn',
        _resetCamera,
      ),
    ],
  );

  Widget _tool(IconData icon, String tooltip, VoidCallback onPressed) =>
      Tooltip(
        message: tooltip,
        child: Material(
          color: ReviewHudColors.surfaceStrong,
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(4),
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: ReviewHudColors.border),
              ),
              child: Icon(icon, size: 16, color: ReviewHudColors.text),
            ),
          ),
        ),
      );

  Widget _legend() {
    final entries = _rating == null
        ? const [
            ('Chưa nhận', twinNewColor),
            ('Đang xử lý', twinProgressColor),
            ('Đã kết luận', twinClosedColor),
          ]
        : const [
            ('Chưa nhận', twinNewColor),
            ('Đang xác minh', twinProgressColor),
            ('Chờ phản hồi', twinWaitingColor),
            ('Đã kết luận', twinClosedColor),
            ('Kháng cáo', twinAppealColor),
          ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: ReviewHudColors.surfaceStrong,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: ReviewHudColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'CHÚ THÍCH TRẠNG THÁI',
            style: AppTextStyles.mono.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: ReviewHudColors.cyan,
            ),
          ),
          const SizedBox(height: 4),
          for (final (label, color) in entries)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _overlays() {
    final tooltip = _tooltip();
    final loading = _rating == null
        ? _stats == null && _statsError == null
        : _detailLoading;
    final error = _rating == null ? _statsError : _detailError;
    final empty = _rating == null
        ? _stats != null && _stats!.every((s) => s.total == 0)
        : !_detailLoading &&
              _detailError == null &&
              _detail != null &&
              _detail!.items.isEmpty;
    return [
      if (tooltip != null)
        Positioned(
          left: _hoverAt.dx + 14,
          top: _hoverAt.dy + 14,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: ReviewHudColors.tooltipBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: ReviewHudColors.cyan),
                boxShadow: const [
                  BoxShadow(color: Color(0x99000000), blurRadius: 18),
                  BoxShadow(color: Color(0x3800E5FF), blurRadius: 16),
                ],
              ),
              child: Text(
                tooltip,
                style: AppTextStyles.bodySmall.copyWith(
                  color: ReviewHudColors.text,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ),
      if (loading)
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: Colors.transparent,
            color: ReviewHudColors.cyan,
          ),
        ),
      if (error != null)
        Center(
          child: OutlinedButton.icon(
            onPressed: () => _rating == null ? _loadStats() : _loadDetail(),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Không tải được dữ liệu. Thử lại'),
          ),
        ),
      if (empty)
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ReviewHudColors.surfaceStrong,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: ReviewHudColors.border),
            ),
            child: Text(
              _rating == null
                  ? 'Chưa có đánh giá xấu nào cần theo dõi'
                  : 'Không có hồ sơ trong nhóm này',
              style: AppTextStyles.bodySmall.copyWith(
                color: ReviewHudColors.textSecondary,
              ),
            ),
          ),
        ),
    ];
  }
}

extension on ReviewStarStats {
  int? let(String scope) => switch (scope) {
    'new' => fresh,
    'closed' => closed,
    'appeals' => appeals,
    'active' => active,
    _ => null,
  };
}
