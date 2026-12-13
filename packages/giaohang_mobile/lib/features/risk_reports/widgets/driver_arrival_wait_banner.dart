import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/models/order_model.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../../driver/cancellation/data/driver_cancellation_repository.dart';
import '../../driver/screens/navigation/data/driver_delivery_arrival_repository.dart';
import '../../driver/screens/navigation/models/driver_delivery_arrival.dart';
import '../../driver/screens/navigation/utils/driver_delivery_arrival_strings.dart';
import '../utils/risk_report_strings.dart';

/// Hiển thị tiến độ chờ 10 phút tại điểm lấy/giao trong sheet báo cáo tài xế.
/// Tự quản lý timer cục bộ để không rebuild toàn bộ form mỗi giây.
class DriverArrivalWaitBanner extends StatefulWidget {
  const DriverArrivalWaitBanner({
    required this.order,
    this.highlightRequired = false,
    this.deliveryArrivalRepository,
    this.cancellationRepository,
    super.key,
  });

  final OrderModel order;
  final bool highlightRequired;
  final DriverDeliveryArrivalRepository? deliveryArrivalRepository;
  final DriverCancellationRepository? cancellationRepository;

  static const minimumWait = DriverDeliveryArrival.minimumWait;

  @override
  State<DriverArrivalWaitBanner> createState() =>
      _DriverArrivalWaitBannerState();
}

class _DriverArrivalWaitBannerState extends State<DriverArrivalWaitBanner>
    with WidgetsBindingObserver {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  DateTime? _arrivedAt;
  Duration? _baseElapsed;
  bool _serverCanReport = false;
  bool _loading = false;
  bool _loaded = false;
  bool _loadFailed = false;
  int _ticks = 0;

  bool get _isDeliveryStage => widget.order.status == 'delivering';

  bool get _isPickupStage =>
      (widget.order.status == 'assigned' ||
          widget.order.status == 'picking_up') &&
      widget.order.actualPickedUpAt == null;

  bool get _supportsWait => _isDeliveryStage || _isPickupStage;

  Duration get _elapsed {
    final base = _baseElapsed;
    if (base == null) return Duration.zero;
    final total = base + _stopwatch.elapsed;
    return total.isNegative ? Duration.zero : total;
  }

  bool get _reachedTenMinutes =>
      _arrivedAt != null && _elapsed >= DriverArrivalWaitBanner.minimumWait;

  bool get _isReady =>
      _isDeliveryStage ? _serverCanReport : _reachedTenMinutes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_supportsWait) {
      _seedPickupArrivalFromOrder();
      unawaited(_load());
    }
  }

  @override
  void didUpdateWidget(covariant DriverArrivalWaitBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id ||
        oldWidget.order.status != widget.order.status ||
        oldWidget.order.pickupArrivedAt != widget.order.pickupArrivedAt) {
      _stopTimer();
      _arrivedAt = null;
      _baseElapsed = null;
      _serverCanReport = false;
      _loaded = false;
      _loadFailed = false;
      if (_supportsWait) {
        _seedPickupArrivalFromOrder();
        unawaited(_load());
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_supportsWait) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_load());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimer();
    super.dispose();
  }

  void _seedPickupArrivalFromOrder() {
    if (!_isPickupStage) return;
    final arrivedAt = widget.order.pickupArrivedAt;
    if (arrivedAt == null) return;
    final elapsed = DateTime.now().difference(arrivedAt);
    _arrivedAt = arrivedAt;
    _baseElapsed = elapsed.isNegative ? Duration.zero : elapsed;
    _stopwatch
      ..reset()
      ..start();
    _syncTimer();
  }

  Future<void> _load() async {
    if (_loading || !_supportsWait) return;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      if (_isDeliveryStage) {
        final repo =
            widget.deliveryArrivalRepository ??
            DriverDeliveryArrivalRepository();
        final arrival = await repo.read(widget.order.id);
        if (!mounted) return;
        setState(() {
          _arrivedAt = arrival.arrivedAt;
          _baseElapsed = arrival.elapsed;
          _serverCanReport = arrival.canReport;
          _loaded = true;
          _loadFailed = false;
          _stopwatch
            ..reset()
            ..start();
        });
        _syncTimer();
      } else if (_isPickupStage) {
        final repo =
            widget.cancellationRepository ?? DriverCancellationRepository();
        final snapshot = await repo.getCancellationState(widget.order.id);
        if (!mounted) return;
        final arrivedAt = snapshot.policy.pickupArrivedAt;
        final elapsed = arrivedAt == null
            ? null
            : snapshot.clock.now().difference(arrivedAt);
        setState(() {
          _arrivedAt = arrivedAt;
          _baseElapsed = elapsed == null || elapsed.isNegative
              ? Duration.zero
              : elapsed;
          _loaded = true;
          _loadFailed = false;
          _stopwatch
            ..reset()
            ..start();
        });
        _syncTimer();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loaded = true;
        _loadFailed = _arrivedAt == null;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _syncTimer() {
    if (_arrivedAt == null || _isReady) {
      _stopTimer();
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _ticks++;
      setState(() {});
      if (_isDeliveryStage && !_serverCanReport) {
        if (_reachedTenMinutes || _ticks % 15 == 0) {
          unawaited(_load());
        }
      } else if (_isReady) {
        _stopTimer();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  static String _formatClock(int totalSeconds) {
    final safe = totalSeconds.clamp(0, 600);
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    if (!_supportsWait) return const SizedBox.shrink();

    final style = MobileUiStyle.of(context);

    // Chưa xác nhận đã đến nơi: chỉ nhắc khi tài xế đang chọn báo cáo cần chờ tại điểm giao.
    if (_arrivedAt == null) {
      if (!_loaded && _loading && widget.highlightRequired) {
        return _NoticeCard(
          key: const Key('driver-arrival-wait-loading'),
          icon: Icons.schedule_rounded,
          accent: style.textSecondary,
          background: style.bgLight,
          borderColor: style.border,
          text: RiskReportStrings.waitLoading,
        );
      }
      if (_loadFailed && widget.highlightRequired) {
        return _NoticeCard(
          key: const Key('driver-arrival-wait-error'),
          icon: Icons.sync_problem_rounded,
          accent: style.warning,
          background: style.warning.withValues(alpha: 0.08),
          borderColor: style.warning.withValues(alpha: 0.28),
          text: DriverDeliveryArrivalStrings.retry,
          trailing: TextButton(
            onPressed: _loading ? null : () => unawaited(_load()),
            style: TextButton.styleFrom(
              foregroundColor: style.accentInk,
              minimumSize: const Size(48, 36),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              textStyle: AppTextStyles.labelSmall,
            ),
            child: const Text(RiskReportStrings.waitRetry),
          ),
        );
      }
      if (_loaded && _isDeliveryStage && widget.highlightRequired) {
        return _NoticeCard(
          key: const Key('driver-arrival-wait-unarrived'),
          icon: Icons.location_on_outlined,
          accent: style.warning,
          background: style.warning.withValues(alpha: 0.08),
          borderColor: style.warning.withValues(alpha: 0.28),
          text: DriverDeliveryArrivalStrings.arrivalRequired,
        );
      }
      return const SizedBox.shrink();
    }

    const totalSeconds = 600;
    final elapsedSeconds = _elapsed.inSeconds.clamp(0, totalSeconds);
    final remainingSeconds = (totalSeconds - elapsedSeconds).clamp(
      0,
      totalSeconds,
    );
    final ready = _isReady;
    final syncingReady = _isDeliveryStage && _reachedTenMinutes && !ready;

    final accentColor = ready ? style.success : style.accent;
    final badgeBackground = ready
        ? style.success.withValues(alpha: 0.14)
        : style.accentLight;
    final badgeTextColor = ready ? style.success : style.accentInk;
    final progressValue = (elapsedSeconds / totalSeconds).clamp(0.0, 1.0);
    final title = _isDeliveryStage
        ? RiskReportStrings.deliveryWaitTitle
        : RiskReportStrings.pickupWaitTitle;
    final progressLabel = RiskReportStrings.waitProgress(
      _formatClock(elapsedSeconds),
    );
    final badgeLabel = ready
        ? RiskReportStrings.waitReadyBadge
        : syncingReady
        ? RiskReportStrings.waitSyncing
        : RiskReportStrings.waitRemaining(_formatClock(remainingSeconds));
    final hint = ready
        ? RiskReportStrings.waitReadyHint
        : _isDeliveryStage
        ? RiskReportStrings.deliveryWaitHint
        : RiskReportStrings.pickupWaitHint;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Semantics(
        container: true,
        label: '$title. $progressLabel. $badgeLabel.',
        child: Container(
          key: const Key('driver-arrival-wait-banner'),
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: ready
                ? style.success.withValues(alpha: 0.08)
                : style.accentLight.withValues(alpha: 0.55),
            borderRadius: style.radius.lg,
            border: Border.all(
              color: ready
                  ? style.success.withValues(alpha: 0.35)
                  : style.accent.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    ready
                        ? Icons.check_circle_rounded
                        : Icons.timer_outlined,
                    size: 18,
                    color: accentColor,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: style.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBackground,
                      borderRadius: style.radius.full,
                    ),
                    child: Text(
                      badgeLabel,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: badgeTextColor,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                progressLabel,
                key: const Key('driver-arrival-wait-progress'),
                style: AppTextStyles.headingSmall.copyWith(
                  color: ready ? style.success : style.accentInk,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: style.radius.full,
                child: LinearProgressIndicator(
                  value: progressValue,
                  minHeight: 6,
                  color: accentColor,
                  backgroundColor: ready
                      ? style.success.withValues(alpha: 0.16)
                      : style.bgCard,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                hint,
                style: AppTextStyles.bodySmall.copyWith(
                  color: style.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.accent,
    required this.background,
    required this.borderColor,
    required this.text,
    this.trailing,
    super.key,
  });

  final IconData icon;
  final Color accent;
  final Color background;
  final Color borderColor;
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: style.radius.md,
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.bodySmall.copyWith(
                  color: style.textPrimary,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
