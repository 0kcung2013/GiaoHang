import 'dart:async';
import '../../../core/theme/mobile_ui_style.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/models/order_model.dart';
import '../../../core/services/reverse_geocoding_service.dart';
import '../controllers/risk_report_form_controller.dart';
import '../data/risk_report_repository.dart';
import '../utils/risk_report_options.dart';
import '../utils/risk_report_strings.dart';
import 'risk_evidence_step.dart';
import 'risk_reason_step.dart';
import 'risk_review_step.dart';
import 'risk_report_sheet_chrome.dart';
import 'driver_incident_form.dart';
import '../../driver/cancellation/data/driver_cancellation_repository.dart';
import '../../driver/screens/navigation/data/driver_delivery_arrival_repository.dart';
import '../../driver/screens/navigation/utils/driver_delivery_arrival_strings.dart';

Future<RiskReportSubmissionResult?> showRiskReportSheet(
  BuildContext context, {
  required OrderModel order,
  required RiskReporterRole role,
  RiskCategory? initialCategory,
  double? initialLatitude,
  double? initialLongitude,
  List<String> initialMessageIds = const [],
  ParticipantRiskReportRepository? repository,
  DriverDeliveryArrivalRepository? deliveryArrivalRepository,
  DriverCancellationRepository? cancellationRepository,
}) {
  return showModalBottomSheet<RiskReportSubmissionResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: MobileUiStyle.of(context).primary.withValues(alpha: 0.42),
    builder: (_) => RiskReportSheet(
      order: order,
      role: role,
      initialCategory: initialCategory,
      initialLatitude: initialLatitude,
      initialLongitude: initialLongitude,
      initialMessageIds: initialMessageIds,
      repository: repository ?? SupabaseParticipantRiskReportRepository(),
      deliveryArrivalRepository: deliveryArrivalRepository,
      cancellationRepository: cancellationRepository,
    ),
  );
}

class RiskReportSheet extends StatefulWidget {
  const RiskReportSheet({
    required this.order,
    required this.role,
    required this.repository,
    this.initialCategory,
    this.initialLatitude,
    this.initialLongitude,
    this.initialMessageIds = const [],
    this.deliveryArrivalRepository,
    this.cancellationRepository,
    super.key,
  });

  final OrderModel order;
  final RiskReporterRole role;
  final ParticipantRiskReportRepository repository;
  final RiskCategory? initialCategory;
  final double? initialLatitude;
  final double? initialLongitude;
  final List<String> initialMessageIds;
  final DriverDeliveryArrivalRepository? deliveryArrivalRepository;
  final DriverCancellationRepository? cancellationRepository;

  @override
  State<RiskReportSheet> createState() => _RiskReportSheetState();
}

class _RiskReportSheetState extends State<RiskReportSheet> {
  bool get _compactDriver => widget.role == RiskReporterRole.driver;
  late final RiskReportFormController _controller;
  late final TextEditingController _descriptionController;
  final ReverseGeocodingService _reverseGeocodingService =
      ReverseGeocodingService();
  bool _loadingEvidence = false;

  @override
  void initState() {
    super.initState();
    _controller = RiskReportFormController(
      orderId: widget.order.id,
      repository: widget.repository,
      initialLatitude: widget.initialLatitude,
      initialLongitude: widget.initialLongitude,
      requireCargoEvidence: _compactDriver,
      allowedCategories: _compactDriver
          ? riskOptionsFor(
              widget.role,
              orderStatus: widget.order.status,
              hasPickedUp: widget.order.actualPickedUpAt != null,
            ).map((option) => option.category).toSet()
          : null,
      requireRecipientEvidence:
          widget.role == RiskReporterRole.driver &&
          widget.order.status == 'delivering',
      canReportRecipient: () async =>
          (await (widget.deliveryArrivalRepository ??
                  DriverDeliveryArrivalRepository())
              .read(widget.order.id))
              .canReport,
    );
    _controller.setMessageIds(widget.initialMessageIds);
    final initialCategory = widget.initialCategory;
    if (initialCategory != null &&
        riskOptionFor(
              widget.role,
              initialCategory,
              orderStatus: widget.order.status,
              hasPickedUp: widget.order.actualPickedUpAt != null,
            ) !=
            null) {
      _controller.selectCategory(initialCategory);
      if (!_compactDriver) _controller.next();
    }
    _controller.addListener(_refresh);
    _descriptionController = TextEditingController();
    final latitude = widget.initialLatitude;
    final longitude = widget.initialLongitude;
    if (latitude != null && longitude != null) {
      unawaited(_resolveLocationAddress(latitude, longitude));
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _controller.dispose();
    _descriptionController.dispose();
    _reverseGeocodingService.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.state;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return PopScope(
      canPop: !state.isSubmitting,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: FractionallySizedBox(
            heightFactor: 0.92,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: MobileUiStyle.of(context).bgCard,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: AppShadow.elevated,
              ),
              child: Column(
                children: [
                  RiskReportSheetHeader(
                    step: state.step,
                    showSteps: !_compactDriver,
                    title: _controller.requestsRecipientReturn
                        ? RiskReportStrings.recipientReturnTitle
                        : _compactDriver
                        ? RiskReportStrings.driverIncidentTitle
                        : RiskReportStrings.reportTitle,
                    onClose: state.isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                  ),
                  if (state.messageIds.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenH,
                      ),
                      child: Text(
                        RiskReportStrings.linkedMessages(
                          state.messageIds.length,
                        ),
                        style: AppTextStyles.labelMedium,
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenH,
                        AppSpacing.md,
                        AppSpacing.screenH,
                        AppSpacing.xl,
                      ),
                      child: AnimatedSwitcher(
                        duration: AppDuration.normal,
                        child: KeyedSubtree(
                          key: ValueKey(state.step),
                          child: _stepContent(state),
                        ),
                      ),
                    ),
                  ),
                  RiskReportSheetFooter(
                    step: state.step,
                    singlePage: _compactDriver,
                    submitLabel: _controller.requestsRecipientReturn
                        ? RiskReportStrings.sendRecipientReturn
                        : _compactDriver
                        ? RiskReportStrings.sendIncident
                        : RiskReportStrings.sendReport,
                    submitting: state.isSubmitting,
                    submissionLabel: _submissionLabel(state.submissionPhase),
                    errorMessage: state.errorMessage,
                    onBack: _controller.back,
                    onPrimary: _compactDriver || state.step == 2
                        ? _submit
                        : _next,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepContent(RiskReportFormState state) {
    if (_compactDriver) {
      return DriverIncidentForm(
        order: widget.order,
        controller: _controller,
        descriptionController: _descriptionController,
        onPickPhotos: _pickPhotos,
        onCaptureLocation: _captureLocation,
        deliveryArrivalRepository: widget.deliveryArrivalRepository,
        cancellationRepository: widget.cancellationRepository,
      );
    }
    if (state.step == 0) {
      return RiskReasonStep(
        role: widget.role,
        selected: state.category,
        errorText: state.categoryError,
        onSelected: _controller.selectCategory,
      );
    }
    if (state.step == 1) {
      return RiskEvidenceStep(
        descriptionController: _descriptionController,
        photos: state.photos,
        latitude: state.latitude,
        longitude: state.longitude,
        locationAddress: state.locationAddress,
        locationRequired: widget.role == RiskReporterRole.driver,
        callEvidenceRequired: _controller.needsCallEvidence,
        descriptionLimit: _controller.descriptionLimit,
        descriptionError: state.descriptionError,
        photoError: state.photoError,
        locationError: state.locationError,
        onDescriptionChanged: _controller.setDescription,
        onPickPhotos: _pickPhotos,
        onCaptureLocation: _captureLocation,
        onRemovePhoto: _removePhotoAt,
      );
    }
    return RiskReviewStep(
      trackingCode: widget.order.trackingCode,
      option: riskOptionFor(widget.role, state.category),
      description: state.description,
      photoCount: state.photos.length,
      photos: state.photos,
      hasLocation: state.latitude != null,
      locationAddress: state.locationAddress,
      requestsRecipientReturn: _controller.requestsRecipientReturn,
    );
  }

  void _removePhotoAt(int index) {
    final photos = _controller.state.photos;
    if (index < 0 || index >= photos.length) return;
    _controller.setPhotos([
      for (var i = 0; i < photos.length; i++)
        if (i != index) photos[i],
    ]);
  }

  Future<void> _pickPhotos() async {
    if (_loadingEvidence) return;
    setState(() => _loadingEvidence = true);
    try {
      final remaining = 5 - _controller.state.photos.length;
      if (remaining <= 0) {
        _showMessage('Bạn đã chọn đủ 5 ảnh.');
        return;
      }
      final files = await ImagePicker().pickMultiImage(
        imageQuality: 82,
        maxWidth: 1600,
        maxHeight: 1600,
        limit: remaining,
      );
      final additions = <RiskPhotoInput>[];
      for (final file in files.take(remaining)) {
        additions.add(
          RiskPhotoInput(
            fileName: file.name,
            bytes: Uint8List.fromList(await file.readAsBytes()),
          ),
        );
      }
      _controller.setPhotos([..._controller.state.photos, ...additions]);
    } catch (_) {
      _showMessage('Không thể đọc ảnh đã chọn.');
    } finally {
      if (mounted) setState(() => _loadingEvidence = false);
    }
  }

  Future<void> _captureLocation() async {
    if (_loadingEvidence) return;
    setState(() => _loadingEvidence = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage(RiskReportStrings.locationPermissionDenied);
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      _controller.setLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        capturedAt: position.timestamp,
        address: RiskReportStrings.locationResolving,
      );
      await _resolveLocationAddress(
        position.latitude,
        position.longitude,
        showFailure: true,
      );
    } catch (_) {
      _showMessage(RiskReportStrings.locationUnavailable);
    } finally {
      if (mounted) setState(() => _loadingEvidence = false);
    }
  }

  Future<void> _resolveLocationAddress(
    double latitude,
    double longitude, {
    bool showFailure = false,
  }) async {
    try {
      final result = await _reverseGeocodingService.resolve(
        LatLng(latitude, longitude),
      );
      if (!mounted) return;
      _controller.setLocation(
        latitude: latitude,
        longitude: longitude,
        address: result.displayAddress,
      );
    } catch (_) {
      if (!mounted) return;
      _controller.setLocation(
        latitude: latitude,
        longitude: longitude,
        address: RiskReportStrings.locationShared,
      );
      if (showFailure) {
        _showMessage(RiskReportStrings.locationAddressUnavailable);
      }
    }
  }

  Future<void> _submit() async {
    final result = await _controller.submit();
    if (result != null && mounted) Navigator.pop(context, result);
  }

  Future<void> _next() async {
    if (_controller.state.step == 0 &&
        !await _controller.checkRecipientWait()) {
      if (mounted) {
        _showMessage(
          _controller.state.errorMessage ??
              DriverDeliveryArrivalStrings.waitRequired,
        );
      }
      return;
    }
    if (mounted) _controller.next();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _submissionLabel(RiskReportSubmissionPhase? phase) => switch (phase) {
    RiskReportSubmissionPhase.checkingDuplicate => 'Đang kiểm tra báo cáo',
    RiskReportSubmissionPhase.processingImages => 'Đang xử lý ảnh',
    RiskReportSubmissionPhase.uploadingImages => 'Đang tải ảnh',
    RiskReportSubmissionPhase.sendingReport => 'Đang gửi báo cáo',
    null => 'Đang chuẩn bị báo cáo',
  };
}
