import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/services/delivery_proof_watermark_service.dart';
import '../../../../../core/services/order_assignment_service.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../order_handoff/data/pickup_handoff_service.dart';
import '../../../../order_handoff/pickup_handoff_strings.dart';
import '../../../../order_handoff/widgets/pickup_code_field.dart';
import '../models/driver_delivery_workflow.dart';
import 'driver_pickup_confirmation_form.dart';
import 'driver_proof_photo_field.dart';

const _pickupPhotoTitle = 'Ảnh kiện hàng';
const _deliveryPhotoTitle = 'Ảnh giao hàng';
const _pickupPhotoGuidance = 'Chụp ít nhất 1 ảnh rõ kiện và niêm phong.';
const _deliveryPhotoGuidance = 'Chụp ít nhất 1 ảnh rõ kiện tại điểm bàn giao.';
const _receiverCollectionLabel = 'Cần thu từ người nhận';

class DriverDeliveryConfirmationResult {
  const DriverDeliveryConfirmationResult({
    DeliveryProofCapture? proof,
    this.pickupCode,
    this.pickupProofs = const [],
    this.deliveryProofs = const [],
  }) : _proof = proof;

  final DeliveryProofCapture? _proof;
  final String? pickupCode;
  final List<DeliveryProofCapture> pickupProofs;
  final List<DeliveryProofCapture> deliveryProofs;

  DeliveryProofCapture? get proof =>
      pickupProofs.firstOrNull ?? deliveryProofs.firstOrNull ?? _proof;
}

Future<DriverDeliveryConfirmationResult?> showDriverDeliveryConfirmationSheet({
  required BuildContext context,
  required DriverDeliveryAction action,
  required OrderModel order,
  required DeliveryProofLocationProvider locationProvider,
  CaptureProofPhoto? capturePhoto,
  DeliveryProofAddressResolver? resolveAddress,
  DeliveryProofWatermarker? watermarkPhoto,
  Future<void> Function(DriverDeliveryConfirmationResult)? onConfirm,
}) async {
  return showModalBottomSheet<DriverDeliveryConfirmationResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: action.requiresProofPhoto,
    constraints: action.requiresProofPhoto
        ? const BoxConstraints(maxWidth: 520)
        : null,
    isDismissible: !action.requiresProofPhoto,
    enableDrag: !action.requiresProofPhoto,
    builder: (_) => DriverDeliveryConfirmationSheet(
      action: action,
      order: order,
      locationProvider: locationProvider,
      capturePhoto: capturePhoto,
      resolveAddress: resolveAddress,
      watermarkPhoto: watermarkPhoto,
      onConfirm: onConfirm,
    ),
  );
}

class DriverDeliveryConfirmationSheet extends StatefulWidget {
  const DriverDeliveryConfirmationSheet({
    super.key,
    required this.action,
    required this.order,
    required this.locationProvider,
    this.capturePhoto,
    this.resolveAddress,
    this.watermarkPhoto,
    this.onConfirm,
  });

  final DriverDeliveryAction action;
  final OrderModel order;
  final DeliveryProofLocationProvider locationProvider;
  final CaptureProofPhoto? capturePhoto;
  final DeliveryProofAddressResolver? resolveAddress;
  final DeliveryProofWatermarker? watermarkPhoto;
  final Future<void> Function(DriverDeliveryConfirmationResult)? onConfirm;

  @override
  State<DriverDeliveryConfirmationSheet> createState() =>
      _DriverDeliveryConfirmationSheetState();
}

class _DriverDeliveryConfirmationSheetState
    extends State<DriverDeliveryConfirmationSheet> {
  final _errorKey = GlobalKey();
  List<DeliveryProofCapture> _photos = const [];
  String _pickupCode = '';
  bool _capturing = false;
  bool _submitting = false;
  String? _error;

  Future<void> _confirm() async {
    if (_submitting || !_canConfirm) return;
    if (_isPickup) FocusScope.of(context).unfocus();
    final result = DriverDeliveryConfirmationResult(
      pickupProofs: _isPickup ? _photos : const [],
      deliveryProofs: _isDelivery ? _photos : const [],
      pickupCode: _isPickup ? _pickupCode : null,
    );
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onConfirm?.call(result);
      if (mounted) Navigator.of(context).pop(result);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is PickupHandoffException
            ? error.message
            : OrderAssignmentService.advanceStatusErrorMessage(
                error.toString(),
              ),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final errorContext = _errorKey.currentContext;
        if (errorContext != null) {
          Scrollable.ensureVisible(errorContext, alignment: 1);
        }
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  bool get _isPickup => widget.action == DriverDeliveryAction.confirmPickup;
  bool get _isDelivery => widget.action == DriverDeliveryAction.confirmDelivery;

  bool get _canConfirm {
    if (_capturing || (widget.action.requiresProofPhoto && _photos.isEmpty)) {
      return false;
    }
    return !_isPickup || RegExp(r'^\d{4}$').hasMatch(_pickupCode);
  }

  Widget _photoGallery() => DriverProofPhotoField.gallery(
    galleryTitle: _isPickup ? _pickupPhotoTitle : _deliveryPhotoTitle,
    guidance: _isPickup ? _pickupPhotoGuidance : _deliveryPhotoGuidance,
    accent: _isPickup ? DriverColors.markerPickup : DriverColors.success,
    enabled: !_submitting,
    locationProvider: widget.locationProvider,
    capturePhoto: widget.capturePhoto,
    resolveAddress: widget.resolveAddress,
    watermarkPhoto: widget.watermarkPhoto,
    onPhotosChanged: (photos) => setState(() {
      _photos = photos;
      _error = null;
    }),
    onCaptureStateChanged: (capturing) =>
        setState(() => _capturing = capturing),
  );

  @override
  Widget build(BuildContext context) {
    if (_isPickup) {
      return PopScope(
        canPop: !_submitting,
        child: DriverPickupConfirmationForm(
          photos: _photoGallery(),
          codeField: PickupCodeField(
            enabled: !_submitting,
            onChanged: (value) => setState(() {
              _pickupCode = value;
              _error = null;
            }),
          ),
          onBack: _submitting ? null : () => Navigator.of(context).pop(),
          onConfirm: !_submitting && _canConfirm ? _confirm : null,
          submitting: _submitting,
          errorKey: _errorKey,
          error: _error,
        ),
      );
    }
    final config = _config(widget.action);
    final collectionAmount = widget.order.receiverCollectionAmount;
    return PopScope(
      canPop: !_submitting,
      child: Container(
        decoration: const BoxDecoration(
          color: DriverColors.bgCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: AppShadow.elevated,
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(child: _SheetHandle()),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: config.accent.withValues(alpha: 0.12),
                          borderRadius: DriverRadius.lg,
                        ),
                        child: Icon(
                          config.icon,
                          color: config.accent,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        config.title,
                        style: AppTextStyles.headingMedium.copyWith(
                          color: DriverColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (config.description case final String description) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          description,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: DriverColors.textSecondary,
                          ),
                        ),
                      ],
                      if (_isDelivery && collectionAmount > 0) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: const BoxDecoration(
                            color: DriverColors.accentLight,
                            borderRadius: DriverRadius.md,
                          ),
                          child: Text(
                            '$_receiverCollectionLabel: ${formatVnd(collectionAmount)}',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: DriverColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                      if (_isDelivery) ...[
                        const SizedBox(height: AppSpacing.xl),
                        _photoGallery(),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          key: _errorKey,
                          liveRegion: true,
                          child: Text(
                            _error!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: DriverColors.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DriverColors.textSecondary,
                        side: const BorderSide(color: DriverColors.border),
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.md,
                        ),
                        textStyle: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: DriverRadius.full,
                        ),
                      ),
                      child: const Text('Quay lại'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _canConfirm && !_submitting ? _confirm : null,
                      icon: Icon(config.icon, size: 19),
                      label: Text(
                        _submitting
                            ? PickupHandoffStrings.confirming
                            : config.confirmLabel,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: config.accent,
                        disabledBackgroundColor: DriverColors.border,
                        foregroundColor: _isDelivery
                            ? DriverColors.primary
                            : DriverColors.textOnAccent,
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                        textStyle: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: DriverRadius.full,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 4,
      decoration: BoxDecoration(
        color: DriverColors.border,
        borderRadius: DriverRadius.full,
      ),
    );
  }
}

({
  String title,
  String? description,
  String confirmLabel,
  IconData icon,
  Color accent,
})
_config(DriverDeliveryAction action) {
  return switch (action) {
    DriverDeliveryAction.confirmPickupArrival => (
      title: 'Đã đến điểm lấy hàng?',
      description:
          'Ghi nhận đã đến điểm lấy hàng và bắt đầu thời gian chờ người gửi.',
      confirmLabel: 'Đã đến điểm lấy hàng',
      icon: Icons.location_on_rounded,
      accent: DriverColors.accent,
    ),
    DriverDeliveryAction.confirmPickup => throw StateError(
      'Pickup uses its own form',
    ),
    DriverDeliveryAction.startDelivery => (
      title: 'Xác nhận đã lấy hàng',
      description: 'Đồng bộ trạng thái đơn và chuyển lộ trình sang người nhận.',
      confirmLabel: 'Đã lấy hàng',
      icon: Icons.local_shipping_rounded,
      accent: DriverColors.accent,
    ),
    DriverDeliveryAction.confirmDelivery => (
      title: 'Hoàn tất đơn hàng?',
      description: null,
      confirmLabel: 'Hoàn tất giao hàng',
      icon: Icons.check_circle_rounded,
      accent: DriverColors.success,
    ),
    DriverDeliveryAction.none => (
      title: 'Không có thao tác',
      description: 'Đơn hàng không có bước tiếp theo.',
      confirmLabel: 'Đóng',
      icon: Icons.info_outline_rounded,
      accent: DriverColors.textMuted,
    ),
  };
}
