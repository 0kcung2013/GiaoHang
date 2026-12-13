import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/models/delivery_eta_route_profile.dart';
import '../../../../core/models/traffic_demo_clock.dart';
import '../../../delivery_eta/order_eta_providers.dart';
import '../../../../core/models/order_status_log_model.dart';
import '../../../../core/providers/customer_providers.dart';
import '../../../../core/providers/location_providers.dart';
import '../../../../core/services/osrm_service.dart';
import '../../../../core/theme/mobile_ui_style.dart';
import '../../../../core/utils/delivery_traffic_route_analyzer.dart';
import '../../../../core/utils/delivery_map_utils.dart';
import '../../../delivery_eta/widgets/order_eta_panel.dart';
import '../../../delivery_eta/order_eta_strings.dart';
import '../../../../core/widgets/delivery_map_markers.dart';
import '../../../../core/widgets/delivery_stop_marker.dart';
import '../../../../core/widgets/delivery_traffic_map_layer.dart';
import '../../../../core/widgets/order_cargo_info_block.dart';
import '../../../reviews/widgets/order_review_section.dart';
import '../../../order_handoff/widgets/customer_pickup_code_card.dart';
import '../../../returns/data/order_return_repository.dart';
import '../../widgets/delivery_proof/customer_delivery_proof_section.dart';
import '../../widgets/customer_map_tiles.dart';
import '../../widgets/order_assignment_status_card.dart';
import '../create_order/models/order_recreate_draft.dart';
import '../order/order_helpers.dart';
import 'utils/tracking_driver_position.dart';
import 'utils/tracking_location_motion.dart';
import 'utils/tracking_map_phase.dart';
import 'utils/tracking_traffic_route.dart';
import 'widgets/assigned_driver_card.dart';

part 'tracking_widgets.dart';
part 'tracking_helpers.dart';
part 'widgets/tracking_header_search.dart';
part 'widgets/tracking_order_hero.dart';
part 'widgets/tracking_timeline.dart';
part 'widgets/tracking_states.dart';
part 'widgets/tracking_map.dart';
part 'widgets/tracking_map_canvas.dart';

final trackingOrderReturnProvider = StreamProvider.autoDispose
    .family<OrderReturn?, String>((ref, orderId) {
      return SupabaseOrderReturnRepository().watchForOrder(orderId);
    });

final trackingCurrentCustomerIdProvider = Provider<String?>((ref) {
  try {
    return Supabase.instance.client.auth.currentUser?.id;
  } catch (_) {
    return null;
  }
});

class TrackingScreen extends ConsumerStatefulWidget {
  const TrackingScreen({super.key, this.initialTrackingCode});

  /// Mã đơn prefill (từ màn đặt thành công / deep link).
  final String? initialTrackingCode;

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  final _searchController = TextEditingController();
  String? _trackingCode;

  @override
  void initState() {
    super.initState();
    _applyInitialTrackingCode();
  }

  @override
  void didUpdateWidget(covariant TrackingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTrackingCode != oldWidget.initialTrackingCode) {
      _applyInitialTrackingCode();
    }
  }

  void _applyInitialTrackingCode() {
    final initial = widget.initialTrackingCode?.trim() ?? '';
    _searchController.text = initial;
    _trackingCode = initial.isEmpty ? null : initial;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    final value = _searchController.text.trim();
    if (value.isEmpty) {
      setState(() => _trackingCode = null);
      return;
    }
    setState(() => _trackingCode = value);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _trackingTheme(context),
      child: ColoredBox(
        color: SoftMinimalismColors.background,
        child: SizedBox.expand(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final layout = _TrackingLayout.fromWidth(constraints.maxWidth);
              final trackingCode = _trackingCode;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  layout.horizontalPadding,
                  layout.topPadding,
                  layout.horizontalPadding,
                  AppSpacing.xl2,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: layout.maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _TrackingHeader(),
                        SizedBox(height: layout.headerGap),
                        _SearchCard(
                          controller: _searchController,
                          onSearch: _submitSearch,
                          hasLookup: trackingCode != null,
                        ),
                        SizedBox(height: layout.sectionGap),
                        if (trackingCode == null)
                          const _TrackingMessageCard(
                            icon: Icons.inventory_2_outlined,
                            title: 'Nhập mã đơn hàng',
                            message:
                                'Tra cứu bằng mã vận đơn để xem trạng thái giao hàng hiện tại.',
                          )
                        else
                          _TrackingLookupResult(
                            key: ValueKey(trackingCode),
                            trackingCode: trackingCode,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

ThemeData _trackingTheme(BuildContext context) {
  final theme = Theme.of(context);
  return theme.copyWith(
    extensions: [
      ...theme.extensions.values.where(
        (extension) => extension is! MobileUiStyle,
      ),
      const MobileUiStyle(
        primary: SoftMinimalismColors.ink,
        bgLight: SoftMinimalismColors.background,
        bgWarm: SoftMinimalismColors.tint,
        border: SoftMinimalismColors.outline,
        borderFocus: SoftMinimalismColors.ink,
        textPrimary: SoftMinimalismColors.ink,
        textSecondary: SoftMinimalismColors.muted,
        textMuted: SoftMinimalismColors.muted,
        accent: SoftMinimalismColors.accent,
        accentInk: SoftMinimalismColors.accentInk,
        accentLight: SoftMinimalismColors.accentTint,
        textOnAccent: SoftMinimalismColors.ink,
      ),
    ],
  );
}

class _TrackingLookupResult extends ConsumerStatefulWidget {
  final String trackingCode;

  const _TrackingLookupResult({super.key, required this.trackingCode});

  @override
  ConsumerState<_TrackingLookupResult> createState() =>
      _TrackingLookupResultState();
}

class _TrackingLookupResultState extends ConsumerState<_TrackingLookupResult> {
  bool _isManuallyRefreshing = false;

  Future<void> _refresh(OrderModel order) async {
    if (_isManuallyRefreshing) return;
    setState(() => _isManuallyRefreshing = true);
    try {
      ref.invalidate(orderStatusLogsProvider(order.id));
      ref.invalidate(assignedDriverProvider(order.id));
      ref.invalidate(orderDeliveryProofsProvider(order.id));
      if (TrackingMapPhase.fromStatus(order.status).isReturn) {
        ref.invalidate(trackingOrderReturnProvider(order.id));
      }
      final orderProvider = orderByTrackingCodeProvider(widget.trackingCode);
      ref.invalidate(orderProvider);
      await ref.read(orderProvider.future);
    } catch (_) {
      // The lookup provider owns its error and any previous result.
    } finally {
      if (mounted) setState(() => _isManuallyRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = orderByTrackingCodeProvider(widget.trackingCode);
    final asyncOrder = ref.watch(orderProvider);
    final currentOrder = asyncOrder.valueOrNull;

    if (currentOrder != null) {
      return _buildTrackedOrder(currentOrder);
    }

    return asyncOrder.when(
      loading: () => const _TrackingMessageCard(
        icon: Icons.hourglass_top_rounded,
        title: 'Đang tải đơn hàng',
        message: 'Vui lòng chờ trong giây lát.',
        showLoader: true,
      ),
      error: (_, _) => _TrackingMessageCard(
        icon: Icons.error_outline_rounded,
        title: 'Không tải được đơn hàng',
        message: 'Vui lòng kiểm tra kết nối và thử lại.',
        color: AppColors.error,
        actionLabel: 'Thử lại',
        onAction: () => ref.invalidate(orderProvider),
      ),
      data: (order) {
        if (order == null) {
          return const _TrackingMessageCard(
            icon: Icons.inventory_2_outlined,
            title: 'Không tìm thấy đơn hàng',
            message: 'Mã đơn hàng không tồn tại hoặc bạn không có quyền xem.',
          );
        }

        return _buildTrackedOrder(order);
      },
    );
  }

  Widget _buildTrackedOrder(OrderModel order) {
    final trackingCode = widget.trackingCode;
    ref.watch(
      trackedOrderRealtimeProvider((
        orderId: order.id,
        trackingCode: trackingCode,
      )),
    );

    final currentCustomerId = ref.watch(trackingCurrentCustomerIdProvider);
    final canRecreate =
        currentCustomerId != null &&
        canRecreateCustomerOrder(order, currentCustomerId: currentCustomerId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TrackedOrderHero(
          order: order,
          trackingCode: trackingCode,
          isRefreshing: _isManuallyRefreshing,
          onRefresh: () => _refresh(order),
          onRecreate: canRecreate
              ? () => context.push(
                  '/customer/create-order',
                  extra: OrderRecreateDraft.fromCancelledOrder(order),
                )
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        if (order.canWaitForDriver) ...[
          OrderAssignmentStatusCard(order: order, useSoftMinimalism: true),
          const SizedBox(height: AppSpacing.md),
        ],
        if (shouldShowAssignedDriverForOrder(order)) ...[
          AssignedDriverCard(orderId: order.id, compact: true),
          const SizedBox(height: AppSpacing.md),
        ],
        if (CustomerPickupCodeCard.isRelevant(order)) ...[
          CustomerPickupCodeCard(
            key: ValueKey('handoff-${order.id}'),
            order: order,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _TrackingTimeline(order: order),
        if (const {
          'picking_up',
          'delivering',
          'delivered',
        }.contains(order.status)) ...[
          const SizedBox(height: AppSpacing.md),
          CustomerDeliveryProofSection(
            orderId: order.id,
            orderStatus: order.status,
          ),
        ],
        if (order.status == 'delivered') ...[
          const SizedBox(height: AppSpacing.md),
          OrderReviewSection(order: order),
        ],
        const SizedBox(height: AppSpacing.md),
        _PackageInfoCard(order: order),
      ],
    );
  }
}

class _TrackingLayout {
  static const tabletBreakpoint = 600.0;
  static const desktopBreakpoint = 1024.0;
  static const tabletContentMaxWidth = 720.0;
  static const desktopContentMaxWidth = 760.0;

  final double horizontalPadding;
  final double topPadding;
  final double headerGap;
  final double sectionGap;
  final double maxContentWidth;

  const _TrackingLayout({
    required this.horizontalPadding,
    required this.topPadding,
    required this.headerGap,
    required this.sectionGap,
    required this.maxContentWidth,
  });

  factory _TrackingLayout.fromWidth(double width) {
    if (width > desktopBreakpoint) {
      return const _TrackingLayout(
        horizontalPadding: AppSpacing.xl3,
        topPadding: AppSpacing.xl3,
        headerGap: AppSpacing.xl,
        sectionGap: AppSpacing.xl3,
        maxContentWidth: desktopContentMaxWidth,
      );
    }

    if (width >= tabletBreakpoint) {
      return const _TrackingLayout(
        horizontalPadding: AppSpacing.xl3,
        topPadding: AppSpacing.xl3,
        headerGap: AppSpacing.xl,
        sectionGap: AppSpacing.xl2,
        maxContentWidth: tabletContentMaxWidth,
      );
    }

    return const _TrackingLayout(
      horizontalPadding: AppSpacing.screenH,
      topPadding: AppSpacing.md,
      headerGap: AppSpacing.xl,
      sectionGap: AppSpacing.lg,
      maxContentWidth: double.infinity,
    );
  }
}
