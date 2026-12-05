import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../finance/models/driver_goods_deposit.dart';
import '../../home/widgets/driver_order_offer_summary.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'driver_order_details_content.dart';

/// Giữ map và thanh nghiệp vụ mounted khi chuyển giữa MAP / thông tin đơn.
class DriverOrderDetailsLayout extends StatefulWidget {
  const DriverOrderDetailsLayout({
    super.key,
    required this.order,
    required this.mapBuilder,
    required this.footer,
    required this.onBack,
    required this.helpAction,
    required this.status,
    this.pickupConfirmed = false,
    this.initialShowMap = false,
    this.openMapSignal = 0,
    this.notice,
    this.cancellationAction,
    this.goodsDeposit,
    this.messageAlert,
    this.etaPanel,
    this.monitoringPanel,
    this.onContact,
    this.driverLatitude,
    this.driverLongitude,
  });

  final OrderModel order;
  final Widget Function(VoidCallback onBack) mapBuilder;
  final Widget footer;
  final VoidCallback onBack;
  final Widget helpAction;
  final Widget status;
  final bool pickupConfirmed;
  final bool initialShowMap;
  final int openMapSignal;
  final Widget? notice;
  final Widget? cancellationAction;
  final DriverGoodsDeposit? goodsDeposit;
  final Widget? messageAlert;
  final Widget? etaPanel;
  final Widget? monitoringPanel;
  final VoidCallback? onContact;
  final double? driverLatitude;
  final double? driverLongitude;

  @override
  State<DriverOrderDetailsLayout> createState() =>
      _DriverOrderDetailsLayoutState();
}

class _DriverOrderDetailsLayoutState extends State<DriverOrderDetailsLayout> {
  late bool _showMap = widget.initialShowMap;

  @override
  void didUpdateWidget(covariant DriverOrderDetailsLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openMapSignal != oldWidget.openMapSignal) {
      _showMap = true;
    }
  }

  void _back() {
    if (_showMap) {
      setState(() => _showMap = false);
    } else {
      widget.onBack();
    }
  }

  void _openMap() {
    if (!_showMap) {
      setState(() => _showMap = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compactHeight = MediaQuery.sizeOf(context).height < 460;

    return PopScope(
      canPop: !_showMap,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _showMap) setState(() => _showMap = false);
      },
      child: Scaffold(
        backgroundColor: DriverColors.bgLight,
        body: Column(
          children: [
            if (!_showMap)
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenH,
                    compactHeight ? 4 : AppSpacing.sm,
                    AppSpacing.screenH,
                    compactHeight ? 4 : AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      Material(
                        color: DriverColors.bgCard,
                        shape: const CircleBorder(),
                        elevation: 1,
                        shadowColor: DriverColors.primary.withValues(
                          alpha: 0.12,
                        ),
                        child: IconButton(
                          constraints: const BoxConstraints.tightFor(
                            width: 44,
                            height: 44,
                          ),
                          tooltip: DriverOrderPresentationStrings.back,
                          onPressed: _back,
                          icon: const Icon(Icons.arrow_back_rounded, size: 20),
                          color: DriverColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!compactHeight)
                              Text(
                                'ĐƠN HÀNG HIỆN TẠI',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: DriverColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            Text(
                              'Chi tiết đơn hàng',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.headingSmall.copyWith(
                                color: DriverColors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Material(
                        color: DriverColors.accent,
                        shape: const CircleBorder(),
                        elevation: 2,
                        shadowColor: DriverColors.accent.withValues(
                          alpha: 0.35,
                        ),
                        child: IconButton(
                          key: const ValueKey('driver-open-map'),
                          constraints: const BoxConstraints.tightFor(
                            width: 44,
                            height: 44,
                          ),
                          tooltip: DriverOrderPresentationStrings.map,
                          onPressed: _openMap,
                          icon: const Icon(
                            Icons.navigation_rounded,
                            size: 20,
                            color: DriverColors.bgCard,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Offstage(
                    offstage: !_showMap,
                    child: widget.mapBuilder(_back),
                  ),
                  if (!_showMap)
                    DriverOrderDetailsContent(
                      order: widget.order,
                      pickupConfirmed: widget.pickupConfirmed,
                      status: widget.status,
                      notice: widget.notice,
                      cancellationAction: widget.cancellationAction,
                      goodsDeposit: widget.goodsDeposit,
                      monitoringPanel: widget.monitoringPanel,
                      etaPanel: widget.etaPanel,
                      onOpenMap: _openMap,
                      onContact: widget.onContact,
                      driverLatitude: widget.driverLatitude,
                      driverLongitude: widget.driverLongitude,
                    ),
                ],
              ),
            ),
            if (widget.messageAlert != null)
              SafeArea(
                key: const ValueKey('driver-active-order-message-alert'),
                top: false,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: widget.messageAlert!,
                  ),
                ),
              ),
            if (_showMap && widget.etaPanel != null)
              SafeArea(top: false, bottom: false, child: widget.etaPanel!),
            Offstage(
              offstage: _showMap,
              child: SafeArea(top: false, child: widget.footer),
            ),
          ],
        ),
      ),
    );
  }
}
