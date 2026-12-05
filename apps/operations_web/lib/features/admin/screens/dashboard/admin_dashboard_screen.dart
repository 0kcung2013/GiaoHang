import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../support_orders/utils/support_order_ui.dart';
import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/admin_strings.dart';
import '../../constants/admin_twin_strings.dart';
import '../../data/admin_repository.dart';
import '../../data/admin_twin_repository.dart';
import '../../models/admin_section.dart';
import '../../models/admin_snapshot.dart';
import '../../models/admin_twin_snapshot.dart';
import '../../models/vietnam_province_models.dart';
import '../../widgets/admin_decision_queue.dart';
import '../../widgets/admin_metrics.dart';
import '../../widgets/twin/admin_command_cockpit.dart';
import '../../widgets/twin/admin_twin_feeds.dart';
import '../../widgets/twin/admin_twin_panel.dart';
import '../../widgets/twin/admin_twin_stage.dart';
import '../../widgets/twin/hud/admin_scifi_frame.dart';
import 'admin_overview_refresh_queue.dart';
import 'widgets/admin_province_overview.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    this.repository,
    this.twinRepository,
    this.tileProvider,
    required this.onNavigate,
    required this.onProfileChanges,
    this.onDisabledAccounts,
    this.provinceCode,
    this.onProvinceChanged,
  });
  final AdminRepository? repository;
  final AdminTwinRepository? twinRepository;
  final TileProvider? tileProvider;
  final ValueChanged<AdminSection> onNavigate;
  final VoidCallback onProfileChanges;
  final VoidCallback? onDisabledAccounts;
  final String? provinceCode;
  final ValueChanged<String?>? onProvinceChanged;
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late final _repository =
      widget.repository ?? SupabaseAdminRepository(Supabase.instance.client);
  late final AdminTwinRepository? _twinRepository = _resolveTwinRepository();

  AdminSnapshot? _snapshot;
  AdminTwinSnapshot? _twin;
  Map<String, VietnamProvinceStats> _provinceStats = const {};
  String? _localProvinceCode;
  String? get _selectedProvinceCode => widget.onProvinceChanged == null
      ? _localProvinceCode
      : widget.provinceCode;
  String _range = 'all';
  bool _loading = true, _snapshotFailed = false;
  bool _twinLoading = false, _twinFailed = false;
  int _generation = 0, _twinGeneration = 0;

  late final _background = AdminOverviewRefreshQueue(_refreshSilently);
  StreamSubscription<AdminTwinSignal>? _realtimeSub;
  Timer? _reconciliation;
  Future<void>? _foreground;
  bool _visible = true, _backgroundFailed = false;
  AdminOverviewLiveStatus _liveStatus = AdminOverviewLiveStatus.connecting;

  AdminTwinRepository? _resolveTwinRepository() {
    if (widget.twinRepository != null) return widget.twinRepository;
    // Khi chạy test với FakeAdminRepository mà không khởi tạo Supabase,
    // bỏ qua kênh Digital Twin thay vì ném AssertionError.
    if (widget.repository != null) return null;
    try {
      return SupabaseAdminTwinRepository(Supabase.instance.client);
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
    final repo = _twinRepository;
    if (repo != null) {
      _realtimeSub = repo.changes().listen(
        _handleSignal,
        onError: (Object _) => _handleSignal(AdminTwinSignal.disconnected),
        onDone: () => _handleSignal(AdminTwinSignal.disconnected),
      );
      _scheduleReconciliation();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.of(context);
    if (_visible == visible) return;
    _visible = visible;
    _background.setEnabled(visible);
    if (visible && _twinRepository != null) {
      _background.request(includeSummary: true);
      _scheduleReconciliation();
    } else {
      _reconciliation?.cancel();
    }
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    _reconciliation?.cancel();
    _background.dispose();
    super.dispose();
  }

  void _handleSignal(AdminTwinSignal signal) {
    if (!mounted) return;
    switch (signal) {
      case AdminTwinSignal.connected:
        if (_liveStatus == AdminOverviewLiveStatus.live) return;
        setState(() => _liveStatus = AdminOverviewLiveStatus.live);
        // Catch up after subscribing or reconnecting.
        if (_visible) _background.request(includeSummary: true);
        _scheduleReconciliation();
      case AdminTwinSignal.disconnected:
        if (_liveStatus == AdminOverviewLiveStatus.retrying) return;
        setState(() => _liveStatus = AdminOverviewLiveStatus.retrying);
        _scheduleReconciliation();
      case AdminTwinSignal.operations:
      case AdminTwinSignal.system:
        if (_visible) {
          _background.request(includeSummary: signal == AdminTwinSignal.system);
        }
    }
  }

  void _scheduleReconciliation() {
    _reconciliation?.cancel();
    if (!_visible) return;
    // SLA and driver freshness can change with time alone.
    final connected = _liveStatus == AdminOverviewLiveStatus.live;
    _reconciliation = Timer(
      connected ? const Duration(minutes: 2) : const Duration(seconds: 45),
      () => _background.request(includeSummary: !connected),
    );
  }

  Future<void> _trackForeground(Future<void> request) {
    _foreground = request;
    return request.whenComplete(() {
      if (!identical(_foreground, request)) return;
      _foreground = null;
      if (mounted && _twinRepository != null) _scheduleReconciliation();
    });
  }

  Future<void> _loadAll() =>
      _trackForeground(Future.wait([_loadSnapshot(), _loadTwin()]));

  Future<AdminSnapshot?> _readSnapshot() async {
    try {
      return await _repository.fetchSnapshot();
    } catch (_) {
      return null;
    }
  }

  Future<AdminTwinSnapshot?> _readTwin() async {
    try {
      return await _twinRepository?.fetch(_range);
    } catch (_) {
      return null;
    }
  }

  void _applyTwin(AdminTwinSnapshot twin) {
    if (!listEquals(_twin?.points, twin.points)) {
      _provinceStats = VietnamProvinceSpatialIndex.aggregate(
        twin,
        previous: _provinceStats,
      );
    }
    _twin = twin;
  }

  Future<void> _loadSnapshot() async {
    final version = ++_generation;
    setState(() => _loading = true);
    final snapshot = await _readSnapshot();
    if (!mounted || version != _generation) return;
    setState(() {
      _loading = false;
      _snapshot = snapshot ?? _snapshot;
      _snapshotFailed = snapshot == null;
    });
  }

  Future<void> _loadTwin() async {
    if (_twinRepository == null) return;
    final version = ++_twinGeneration;
    setState(() => _twinLoading = true);
    final twin = await _readTwin();
    if (!mounted || version != _twinGeneration) return;
    setState(() {
      _twinLoading = false;
      if (twin != null) _applyTwin(twin);
      _twinFailed = twin == null && _twin?.range != _range;
      _backgroundFailed = twin == null;
    });
  }

  Future<void> _refreshSilently({required bool includeSummary}) async {
    for (var pending = _foreground; pending != null; pending = _foreground) {
      await pending;
    }
    if (!mounted || !_visible) return;

    final twinVersion = ++_twinGeneration;
    final summaryVersion = includeSummary ? ++_generation : null;
    final (twin, summary) = await (
      _readTwin(),
      includeSummary ? _readSnapshot() : Future<AdminSnapshot?>.value(),
    ).wait;
    if (!mounted) return;
    setState(() {
      if (twinVersion == _twinGeneration) {
        if (twin != null) _applyTwin(twin);
        _twinFailed = twin == null && _twin?.range != _range;
        _backgroundFailed = twin == null;
      }
      if (summaryVersion == _generation && summary != null) {
        _snapshot = summary;
        _snapshotFailed = false;
      }
    });
    _scheduleReconciliation();
  }

  void _changeRange(String range) {
    if (_range == range) return;
    setState(() => _range = range);
    unawaited(_trackForeground(_loadTwin()));
  }

  void _selectProvince(String? code) {
    if (_selectedProvinceCode == code) return;
    if (widget.onProvinceChanged case final navigate?) {
      navigate(code);
    } else {
      setState(() => _localProvinceCode = code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _loading || _twinLoading;
    final twin = _twin?.range == _range ? _twin : null;
    final province = VietnamProvinceSpatialIndex.byCode[_selectedProvinceCode];
    final stats = _provinceStats[province?.code];
    final liveStatus = _twinRepository == null
        ? AdminOverviewLiveStatus.snapshot
        : _backgroundFailed
        ? AdminOverviewLiveStatus.retrying
        : _liveStatus;

    return Theme(
      data: reviewHudThemeData(Theme.of(context)),
      child: SizedBox.expand(
        child: RepaintBoundary(
          child: ReviewHudBackdrop(
            child: RefreshIndicator(
              onRefresh: _loadAll,
              child: ListView(
                key: PageStorageKey(
                  province == null
                      ? 'admin-overview-scroll'
                      : 'admin-overview-province-${province.code}',
                ),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  AdminCommandCenterHeader(
                    range: _range,
                    loading: busy,
                    syncedAt: twin?.generatedAt ?? _snapshot?.updatedAt,
                    province: province?.name,
                    subtitle: province?.region,
                    status: liveStatus,
                    onRangeChanged: _changeRange,
                    onBack: () => _selectProvince(null),
                    onRetry:
                        _backgroundFailed ||
                            _snapshotFailed ||
                            liveStatus == AdminOverviewLiveStatus.retrying
                        ? _loadAll
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_snapshotFailed || _snapshot?.hasErrors == true)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Text(
                        AdminStrings.partialError,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.red,
                        ),
                      ),
                    ),
                  if (_twinFailed && twin == null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.md),
                      child: AdminTwinNote(
                        AdminTwinStrings.failed,
                        color: ReviewHudColors.amber,
                      ),
                    ),
                  if (province != null)
                    if (twin != null && stats != null)
                      AdminProvinceOverview(
                        snapshot: twin,
                        stats: stats,
                        provinces: _provinceStats,
                        onSelectProvince: _selectProvince,
                        onNavigate: widget.onNavigate,
                      )
                    else
                      AdminTwinNote(
                        busy
                            ? AdminTwinStrings.loading
                            : AdminTwinStrings.noData,
                      )
                  else ...[
                    if (twin != null) ...[
                      AdminCommandCockpit(
                        snapshot: twin,
                        admin: _snapshot,
                        statsByCode: _provinceStats,
                        selectedProvinceCode: null,
                        onSelectProvince: _selectProvince,
                        onNavigate: widget.onNavigate,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    // === HÀNG ĐỢI QUYẾT ĐỊNH QUẢN TRỊ ===
                    AdminDecisionQueue(
                      snapshot: _snapshot,
                      onNavigate: widget.onNavigate,
                      onProfileChanges: widget.onProfileChanges,
                      onDisabledAccounts:
                          widget.onDisabledAccounts ??
                          () => widget.onNavigate(AdminSection.accounts),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // === 6 PHÂN HỆ DIGITAL TWIN & DÒNG CẢNH BÁO CHI TIẾT ===
                    if (twin != null) ...[
                      AdminTwinStage(
                        twin: twin,
                        admin: _snapshot,
                        onNavigate: widget.onNavigate,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AdminTwinRow(
                        flexes: const [1, 1],
                        breakpoint: 900,
                        children: [
                          AdminTwinAlertsPanel(
                            snapshot: twin,
                            onNavigate: widget.onNavigate,
                          ),
                          AdminTwinRealtimeFeedPanel(
                            snapshot: twin,
                            onNavigate: widget.onNavigate,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    Row(
                      children: [
                        const Icon(
                          Icons.grid_view_rounded,
                          size: 16,
                          color: ReviewHudColors.cyan,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AdminStrings.systemOverview,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: ReviewHudColors.text,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        Text(
                          AdminStrings.allTime,
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10,
                            color: ReviewHudColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AdminMetrics(snapshot: _snapshot, loading: _loading),
                    if (_snapshot != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AdminStrings.updated(
                          SupportOrderUi.formatDateTime(_snapshot!.updatedAt),
                        ),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10.5,
                          color: ReviewHudColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
