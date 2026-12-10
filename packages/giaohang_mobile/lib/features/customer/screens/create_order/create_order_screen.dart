import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart'
    show
        BusinessSettings,
        CargoDetails,
        CargoPricingPolicy,
        CargoSizeGroup,
        parseCargoWeightKg;
import 'widgets/cargo_pricing_fields.dart';
import '../../../../core/models/recent_address_model.dart';
import '../../../../core/providers/location_providers.dart';
import '../../../../core/providers/business_settings_providers.dart';
import '../../../../core/utils/delivery_fee_calculator.dart';
import '../../../../core/services/osrm_service.dart';
import '../../../../core/utils/order_cargo_utils.dart';
import 'utils/vietnam_phone_input.dart';
import 'models/order_recreate_draft.dart';
import 'models/traffic_demo_scenario.dart';
import 'controllers/create_order_confirmation_controller.dart';
import 'controllers/order_finance_form_controller.dart';
import 'controllers/order_map_picker_controller.dart';
import 'controllers/order_quote_controller.dart';
import 'utils/create_order_feedback.dart';
import 'utils/order_cargo_picker.dart';
import 'utils/order_form_validators.dart';
import 'utils/validate_order_form.dart';
import 'widgets/create_order_app_bar.dart';
import 'widgets/create_order_body.dart';
import 'widgets/customer_order_payment_step.dart';
import 'widgets/fee_loading_dialog.dart';
import 'widgets/map_picker_sheet.dart';
import 'widgets/order_location_step.dart';
import 'widgets/order_quote_step.dart';
import 'widgets/submit_order_button.dart';
import 'widgets/traffic_demo_route_selector.dart';
import 'widgets/order_settings_changed_notice.dart';
import 'utils/order_settings_review.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({
    super.key,
    this.mapPicker = const OrderMapPickerController(),
    this.osrm,
    this.tileProvider,
    this.initialDraft,
    this.quoteController,
    this.senderContactLoader,
  });

  final OrderMapPickerController mapPicker;
  final OsrmService? osrm;
  final TileProvider? tileProvider;
  final OrderRecreateDraft? initialDraft;
  final OrderQuoteController? quoteController;
  final OrderSenderContactLoader? senderContactLoader;

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _paymentFormKey = GlobalKey<FormState>();
  final _pickupAddressController = TextEditingController();
  final _deliveryAddressController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();
  final _noteController = TextEditingController();
  final _itemNameController = TextEditingController();
  final _itemDescriptionController = TextEditingController();
  final _itemWeightController = TextEditingController();
  final _packageCountController = TextEditingController(text: '1');
  String _cargoSizeValue = '';
  final _financeController = OrderFinanceFormController();

  String _itemCategory = '';
  XFile? _cargoImage;
  String? _existingItemImageUrl;
  String? _preferredPaymentMethod;
  bool _initializingRecreate = false;
  bool _editingFromReview = false;
  String? _recreateNotice;

  double _pickupLat = 0;
  double _pickupLng = 0;
  double _deliveryLat = 0;
  double _deliveryLng = 0;
  MapPickerResult? _pickupSelection;
  MapPickerResult? _deliverySelection;
  TrafficDemoScenario? _trafficDemoScenario;
  DateTime _forecastAt = DateTime.now();
  DeliveryFeeEstimate? _quote;
  var _step = 0;

  Position? _currentPosition;
  bool _isLoadingPosition = false;

  bool get _isRecreate => widget.initialDraft != null;

  OrderQuoteController get _quoteController =>
      widget.quoteController ?? OrderQuoteController();

  @override
  void initState() {
    super.initState();
    _itemWeightController.addListener(_cargoChanged);
    _packageCountController.addListener(_cargoChanged);
    final draft = widget.initialDraft;
    if (draft != null) {
      _applyRecreateDraft(draft);
      _initializingRecreate = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _prepareRecreateFlow();
      });
    } else {
      _preloadCurrentPosition();
    }
  }

  void _applyRecreateDraft(OrderRecreateDraft draft) {
    _pickupSelection = draft.pickup;
    _deliverySelection = draft.delivery;
    _pickupLat = draft.pickup.position.latitude;
    _pickupLng = draft.pickup.position.longitude;
    _deliveryLat = draft.delivery.position.latitude;
    _deliveryLng = draft.delivery.position.longitude;
    _pickupAddressController.text = draft.pickup.address;
    _deliveryAddressController.text = draft.delivery.address;
    _recipientNameController.text = draft.recipientName;
    _recipientPhoneController.text = draft.recipientPhone;
    _noteController.text = draft.note;
    _itemNameController.text = draft.itemName;
    _itemDescriptionController.text = draft.itemDescription;
    _itemWeightController.text = draft.itemWeightText;
    _packageCountController.text = draft.packageCountText;
    _cargoSizeValue = draft.cargoSizeValue;
    _itemCategory = draft.itemCategory;
    _existingItemImageUrl = draft.existingItemImageUrl;
    _preferredPaymentMethod = draft.preferredPaymentMethod;
    _financeController.setCollectCod(draft.collectCod);
    if (draft.collectCod && draft.codCollectionAmount > 0) {
      _financeController.setCodCollectionAmount(draft.codCollectionAmount);
    } else if (!draft.collectCod && draft.goodsValue > 0) {
      _financeController.setGoodsValue(draft.goodsValue);
    }
  }

  Future<void> _prepareRecreateFlow() async {
    final draft = widget.initialDraft;
    if (draft == null) return;
    if (!draft.hasValidLocation) {
      setState(() {
        _initializingRecreate = false;
        _step = 0;
        _recreateNotice = draft.incompleteNotice(null);
      });
      return;
    }
    try {
      final quote = await _quoteController.calculate(
        pickupLat: _pickupLat,
        pickupLng: _pickupLng,
        deliveryLat: _deliveryLat,
        deliveryLng: _deliveryLng,
        quotedAt: _forecastAt,
      );
      if (!mounted) return;
      final incompleteStep = _firstIncompleteCurrentStep(quote.settings);
      if (incompleteStep != null) {
        setState(() {
          _quote = quote;
          _initializingRecreate = false;
          _step = incompleteStep;
          _recreateNotice = _incompleteNoticeForStep(incompleteStep);
        });
        return;
      }
      setState(() {
        _quote = quote;
        _recreateNotice = null;
      });
      await _openConfirmation(
        fromReviewBootstrap: true,
        showLoadingDialog: false,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _initializingRecreate = false;
        _step = 0;
      });
      _showSnackBar(
        'Không tính được phí giao hàng cho đơn tạo lại: $error',
        isError: true,
      );
    }
  }

  int? _firstIncompleteCurrentStep(BusinessSettings? settings) {
    if (!_hasPickupPin ||
        !_hasDeliveryPin ||
        _pickupAddressController.text.trim().isEmpty ||
        _deliveryAddressController.text.trim().isEmpty) {
      return 0;
    }
    final hasPhoto =
        _cargoImage != null ||
        (_existingItemImageUrl != null &&
            _existingItemImageUrl!.trim().isNotEmpty);
    final detailsError = validateOrderDetails(
      recipientName: _recipientNameController.text.trim(),
      recipientPhone: _recipientPhoneController.text.trim(),
      itemName: _itemNameController.text.trim(),
      itemCategory: _itemCategory,
      hasPhoto: hasPhoto,
      itemWeight: _itemWeightController.text,
    );
    if (detailsError != null) return 2;

    if (settings != null && CargoPricingPolicy.enabled(settings)) {
      final size = CargoSizeGroup.parse(_cargoSizeValue);
      final count = int.tryParse(_packageCountController.text.trim());
      final weight = parseCargoWeightKg(_itemWeightController.text);
      if (size == null || count == null || count < 1 || count > 100) {
        return 2;
      }
      if (weight == null ||
          weight * 1000 > settings.number('cargo_extra_large_weight_g')) {
        return 2;
      }
    }

    final policy = settings ?? BusinessSettings();
    if (_financeController.collectCod) {
      final cod = _financeController.codCollectionAmount;
      if (cod <= 0 || cod > policy.maxCod) return 3;
    } else {
      final goods = _financeController.goodsValue;
      if (goods <= 0 || goods > policy.maxPaidGoodsValue) return 3;
    }
    return null;
  }

  String? _incompleteNoticeForStep(int step) => switch (step) {
    0 => 'Đơn cũ thiếu vị trí hợp lệ. Vui lòng chọn lại điểm lấy và điểm giao.',
    2 =>
      'Đơn cũ thiếu một số thông tin kiện hàng theo quy định hiện tại. Vui lòng bổ sung trước khi xác nhận.',
    3 =>
      'Thông tin thanh toán hoặc giá trị hàng của đơn cũ cần cập nhật theo hạn mức hiện hành.',
    _ => null,
  };

  @override
  void dispose() {
    for (final controller in [
      _pickupAddressController,
      _deliveryAddressController,
      _recipientNameController,
      _recipientPhoneController,
      _noteController,
      _itemNameController,
      _itemDescriptionController,
      _itemWeightController,
      _packageCountController,
    ]) {
      controller.dispose();
    }
    _financeController.dispose();
    super.dispose();
  }

  Future<void> _preloadCurrentPosition() async {
    if (_isLoadingPosition) return;
    _isLoadingPosition = true;
    try {
      _currentPosition = await Geolocator.getLastKnownPosition();
      _currentPosition ??= await ref
          .read(locationServiceProvider)
          .getCurrentPosition();
    } catch (_) {
      _currentPosition = null;
    } finally {
      _isLoadingPosition = false;
    }
  }

  Future<void> _openMapPicker(String type) async {
    final isPickup = type == 'pickup';
    final outcome = await widget.mapPicker.pick(
      context: context,
      addressType: isPickup
          ? RecentAddressType.pickup
          : RecentAddressType.delivery,
      currentSelection: isPickup ? _pickupSelection : _deliverySelection,
      pickupSelection: isPickup ? null : _pickupSelection,
      currentPosition: _currentPosition,
      locate: () => ref.read(locationServiceProvider).getCurrentPosition(),
    );
    if (!mounted) return;
    _currentPosition = outcome.currentPosition;
    if (outcome.usedFallback) {
      _showSnackBar(
        'Không thể định vị vị trí hiện tại. Vui lòng chọn vị trí trên bản đồ.',
        isError: true,
      );
    }
    final result = outcome.selection;
    if (!mounted || result == null) return;

    final address = result.address;
    final lat = result.position.latitude;
    final lng = result.position.longitude;

    setState(() {
      _trafficDemoScenario = null;
      _forecastAt = DateTime.now();
      _quote = null;
      if (isPickup) {
        _pickupSelection = result;
        _pickupLat = lat;
        _pickupLng = lng;
        _pickupAddressController.text = address;
      } else {
        _deliverySelection = result;
        _deliveryLat = lat;
        _deliveryLng = lng;
        _deliveryAddressController.text = address;
      }
    });
  }

  void _selectTrafficDemoTime(TrafficDemoScenario scenario) {
    _applySampleRoute(scenario);
  }

  void _applySampleRoute([TrafficDemoScenario? selected]) {
    final scenario =
        selected ?? _trafficDemoScenario ?? TrafficDemoScenario.warehouse1;
    setState(() {
      _trafficDemoScenario = scenario;
      _forecastAt = scenario.forecastAt;
      _quote = null;
      _pickupLat = scenario.pickup.latitude;
      _pickupLng = scenario.pickup.longitude;
      _deliveryLat = scenario.delivery.latitude;
      _deliveryLng = scenario.delivery.longitude;
      _pickupSelection = MapPickerResult(
        position: scenario.pickup,
        formattedAddress: scenario.pickupAddress,
        addressDetail: '',
        deliveryNote: 'Tuyến AI mẫu dùng để kiểm thử ETA',
      );
      _deliverySelection = MapPickerResult(
        position: scenario.delivery,
        formattedAddress: scenario.deliveryAddress,
        addressDetail: '',
        deliveryNote: 'Tuyến AI mẫu dùng để kiểm thử ETA',
      );
      _pickupAddressController.text = scenario.pickupAddress;
      _deliveryAddressController.text = scenario.deliveryAddress;
    });
  }

  bool get _hasPickupPin => _pickupLat != 0 && _pickupLng != 0;
  bool get _hasDeliveryPin => _deliveryLat != 0 && _deliveryLng != 0;

  void _cargoChanged() => setState(() {});

  bool get _cargoEnabled =>
      _quote?.settings != null && CargoPricingPolicy.enabled(_quote!.settings!);

  CargoDetails? get _cargoDeclaration {
    if (!_cargoEnabled) return null;
    final size = CargoSizeGroup.parse(_cargoSizeValue);
    final count = int.tryParse(_packageCountController.text);
    if (size == null || count == null || count < 1 || count > 100) return null;
    return CargoDetails(sizeGroup: size, packageCount: count);
  }

  DeliveryFeeEstimate? get _effectiveQuote {
    final cargo = _cargoDeclaration;
    final weight = parseCargoWeightKg(_itemWeightController.text);
    if (cargo == null || weight == null) return _quote;
    try {
      return _quote?.withCargo(weight, cargo);
    } on FormatException {
      return _quote;
    }
  }

  Future<void> _goToQuote([OsrmRouteResult? previewRoute]) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const FeeLoadingDialog(),
    );

    try {
      final quote = await _quoteController.calculate(
        pickupLat: _pickupLat,
        pickupLng: _pickupLng,
        deliveryLat: _deliveryLat,
        deliveryLng: _deliveryLng,
        route: previewRoute,
        quotedAt: _forecastAt,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (_editingFromReview) {
        final incompleteStep = _firstIncompleteCurrentStep(quote.settings);
        setState(() {
          _quote = quote;
          if (incompleteStep != null) {
            _editingFromReview = false;
            _step = incompleteStep;
            _recreateNotice = _incompleteNoticeForStep(incompleteStep);
          }
        });
        if (incompleteStep == null) {
          await _openConfirmation(fromReviewBootstrap: _isRecreate);
        }
        return;
      }
      setState(() {
        _quote = quote;
        _step = 1;
      });
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      _showSnackBar('Không tính được phí giao hàng: $error', isError: true);
    }
  }

  void _goToInformation() => setState(() => _step = 2);

  Future<void> _goToPayment() async {
    if (!validateOrderForm(_formKey)) return;
    FocusScope.of(context).unfocus();
    if (_editingFromReview) {
      final incompleteStep = _firstIncompleteCurrentStep(_quote?.settings);
      if (incompleteStep == null) {
        await _openConfirmation(fromReviewBootstrap: _isRecreate);
        return;
      }
      setState(() {
        _editingFromReview = false;
        _step = incompleteStep;
        _recreateNotice = _incompleteNoticeForStep(incompleteStep);
      });
      return;
    }
    setState(() => _step = 3);
  }

  Future<void> _goToConfirmation() async {
    if (!validateOrderForm(_paymentFormKey)) return;
    FocusScope.of(context).unfocus();
    await _openConfirmation(fromReviewBootstrap: _isRecreate);
  }

  Future<void> _openConfirmation({
    bool fromReviewBootstrap = false,
    bool showLoadingDialog = true,
  }) async {
    final quote = _effectiveQuote;
    if (quote == null) {
      setState(() {
        _initializingRecreate = false;
        _step = 0;
      });
      _showSnackBar('Vui lòng xem phí giao hàng trước.', isError: true);
      return;
    }
    if (showLoadingDialog) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const FeeLoadingDialog(
          title: 'Đang chuẩn bị đơn',
          message: 'Đang kiểm tra thông tin trước khi xác nhận.',
          icon: Icons.fact_check_outlined,
        ),
      );
    }

    try {
      final formData =
          await CreateOrderConfirmationController(
            ref,
            senderLoader: widget.senderContactLoader,
          ).prepare(
            pickupAddress: _pickupAddressController.text.trim(),
            pickupFormattedAddress:
                _pickupSelection?.formattedAddress ??
                _pickupAddressController.text.trim(),
            pickupAddressDetail: _pickupSelection?.addressDetail ?? '',
            pickupDeliveryNote: _pickupSelection?.deliveryNote ?? '',
            pickupLat: _pickupLat,
            pickupLng: _pickupLng,
            deliveryAddress: _deliveryAddressController.text.trim(),
            deliveryFormattedAddress:
                _deliverySelection?.formattedAddress ??
                _deliveryAddressController.text.trim(),
            deliveryAddressDetail: _deliverySelection?.addressDetail ?? '',
            deliveryDeliveryNote: _deliverySelection?.deliveryNote ?? '',
            deliveryLat: _deliveryLat,
            deliveryLng: _deliveryLng,
            recipientName: _recipientNameController.text.trim(),
            recipientPhone: _recipientPhoneController.text.trim(),
            note: _noteController.text.trim(),
            itemName: _itemNameController.text.trim(),
            itemCategory: _itemCategory,
            itemDescription: _itemDescriptionController.text.trim(),
            itemWeightKg: parseCargoWeightKg(_itemWeightController.text)!,
            cargoDetails: _cargoDeclaration,
            cargoImage: _cargoImage,
            existingItemImageUrl: _cargoImage == null
                ? _existingItemImageUrl
                : null,
            sourceTrackingCode: widget.initialDraft?.displaySourceCode,
            previousDeliveryFee: widget.initialDraft?.previousDeliveryFee,
            preferredPaymentMethod: _preferredPaymentMethod,
            codCollectionAmount: _financeController.codCollectionAmount,
            goodsValue: _financeController.goodsValue,
            deliveryFeePayer: _financeController.deliveryFeePayer,
            quote: quote,
            trafficDemoKey: _trafficDemoScenario?.key,
          );

      if (!mounted) return;
      if (showLoadingDialog) Navigator.of(context).pop();
      final result = await context.push<OrderConfirmationResult>(
        '/customer/create-order/confirm',
        extra: formData,
      );
      if (!mounted) return;
      switch (result) {
        case OrderConfirmationResult.reviewSettings:
          setState(() {
            _initializingRecreate = false;
            _editingFromReview = _isRecreate;
          });
          await _goToQuote();
        case OrderConfirmationResult.editLocation:
          setState(() {
            _initializingRecreate = false;
            _editingFromReview = true;
            _recreateNotice = null;
            _step = 0;
          });
        case OrderConfirmationResult.editInformation:
          setState(() {
            _initializingRecreate = false;
            _editingFromReview = true;
            _recreateNotice = null;
            _step = 2;
          });
        case OrderConfirmationResult.editPayment:
          setState(() {
            _initializingRecreate = false;
            _editingFromReview = true;
            _recreateNotice = null;
            _step = 3;
          });
        case null:
          if (fromReviewBootstrap) {
            Navigator.of(context).maybePop();
          } else {
            setState(() {
              _initializingRecreate = false;
              _editingFromReview = false;
            });
          }
      }
    } catch (e) {
      if (mounted) {
        if (showLoadingDialog) Navigator.of(context).pop();
        if (fromReviewBootstrap) {
          setState(() {
            _initializingRecreate = false;
            _step = 2;
            _recreateNotice = '$e';
          });
        }
        _showSnackBar('Không thể chuẩn bị đơn hàng: $e', isError: true);
      }
    }
  }

  void _handleStepBack() {
    if (_editingFromReview) {
      if (_step == 2 && validateOrderForm(_formKey)) {
        _openConfirmation(fromReviewBootstrap: _isRecreate);
        return;
      }
      if (_step == 3 && validateOrderForm(_paymentFormKey)) {
        _openConfirmation(fromReviewBootstrap: _isRecreate);
        return;
      }
    }
    setState(() {
      _editingFromReview = false;
      _step -= 1;
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    showCreateOrderSnackBar(context, message, isError: isError);
  }

  Future<void> _pickCargoImage(ImageSource source) async {
    try {
      final image = await pickOrderCargoImage(source);
      if (!mounted || image == null) return;
      setState(() => _cargoImage = image);
    } on OrderCargoPickerException catch (error) {
      if (mounted) _showSnackBar(error.message, isError: true);
    }
  }

  void _autofillDemoData() {
    setState(() {
      _recipientNameController.text = 'Nguyễn Minh Anh';
      _recipientPhoneController.text = '0901234567';
      _noteController.text = 'Gọi trước khi giao hàng.';
      _itemNameController.text = 'Hộp bánh sinh nhật';
      _itemDescriptionController.text = 'Hàng dễ vỡ, vui lòng giữ thẳng.';
      _itemWeightController.text = '1,5';
      _financeController.setCodCollectionAmount(50000);
      _financeController.setGoodsValue(50000);
      _itemCategory = cargoCategories.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_initializingRecreate) {
      return Scaffold(
        backgroundColor: SoftMinimalismColors.background,
        appBar: AppBar(
          backgroundColor: SoftMinimalismColors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          iconTheme: const IconThemeData(color: SoftMinimalismColors.ink),
          title: Text(
            'Tạo lại đơn hàng',
            style: AppTextStyles.headingMedium.copyWith(
              color: SoftMinimalismColors.ink,
            ),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                  color: SoftMinimalismColors.accent,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Đang chuẩn bị đơn tạo lại',
                  style: AppTextStyles.headingSmall.copyWith(
                    color: SoftMinimalismColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Đang tính lại phí giao hàng theo biểu phí hiện tại.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: SoftMinimalismColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final initialCenter = LatLng(
      _currentPosition?.latitude ?? 10.762622,
      _currentPosition?.longitude ?? 106.660172,
    );
    final isLocationStep = _step == 0;
    final quote = _effectiveQuote;
    final latestRevision =
        ref.watch(businessSettingsProvider).valueOrNull?.revision ?? 0;
    final needsReview =
        quote != null &&
        requiresOrderSettingsReview(
          quotedRevision: quote.settings?.revision,
          latestRevision: latestRevision,
        );
    return Scaffold(
      backgroundColor: SoftMinimalismColors.background,
      appBar: isLocationStep
          ? null
          : CreateOrderAppBar(
              onBack: _handleStepBack,
              stepLabel: _editingFromReview ? 'Chỉnh sửa' : '${_step + 1} / 4',
              sectionLabel: switch (_step) {
                1 => 'Báo giá',
                3 => _editingFromReview ? 'Chỉnh sửa thanh toán' : 'Thanh toán',
                _ => _editingFromReview ? 'Chỉnh sửa thông tin' : 'Thông tin',
              },
            ),
      bottomNavigationBar: isLocationStep
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (needsReview) const OrderSettingsChangedNotice(),
                SubmitOrderButton(
                  label: needsReview
                      ? OrderSettingsChangedNotice.action
                      : switch (_step) {
                          1 => 'Nhập thông tin đơn',
                          2 =>
                            _editingFromReview
                                ? 'Lưu & Xem lại đơn'
                                : 'Thanh toán',
                          _ =>
                            _editingFromReview
                                ? 'Lưu & Xem lại đơn'
                                : 'Kiểm tra đơn hàng',
                        },
                  subtitle: needsReview
                      ? ''
                      : switch (_step) {
                          1 => 'Thêm người nhận và kiện hàng',
                          _ => '',
                        },
                  onPressed: needsReview
                      ? _goToQuote
                      : switch (_step) {
                          1 => _goToInformation,
                          2 => _goToPayment,
                          _ => _goToConfirmation,
                        },
                ),
              ],
            ),
      body: isLocationStep
          ? OrderLocationStep(
              initialCenter: initialCenter,
              pickup: _hasPickupPin ? LatLng(_pickupLat, _pickupLng) : null,
              delivery: _hasDeliveryPin
                  ? LatLng(_deliveryLat, _deliveryLng)
                  : null,
              pickupAddress: _pickupAddressController.text,
              deliveryAddress: _deliveryAddressController.text,
              onPickPickup: () => _openMapPicker('pickup'),
              onPickDelivery: () => _openMapPicker('delivery'),
              onContinue: _goToQuote,
              onClose: _editingFromReview && _effectiveQuote != null
                  ? () => _openConfirmation(fromReviewBootstrap: _isRecreate)
                  : null,
              quotedAt: _forecastAt,
              osrm: widget.osrm,
              tileProvider: widget.tileProvider,
              sampleRoutes: TrafficDemoRouteSelector(
                selectedId: _trafficDemoScenario?.id,
                onApply: _selectTrafficDemoTime,
                onUseSampleRoute: _applySampleRoute,
              ),
            )
          : SafeArea(
              child: switch (_step) {
                3 => Column(
                  children: [
                    if (_recreateNotice != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenH,
                          AppSpacing.md,
                          AppSpacing.screenH,
                          0,
                        ),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: SoftMinimalismColors.tint,
                            borderRadius: AppRadius.lg,
                            border: Border.all(
                              color: SoftMinimalismColors.outline,
                            ),
                          ),
                          child: Text(
                            _recreateNotice!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: SoftMinimalismColors.ink,
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: CustomerOrderPaymentStep(
                        formKey: _paymentFormKey,
                        controller: _financeController,
                        deliveryFee: quote!.deliveryFee,
                        settings: quote.settings,
                      ),
                    ),
                  ],
                ),
                1 => OrderQuoteStep(
                  quote: quote!,
                  pickupAddress: _pickupAddressController.text,
                  deliveryAddress: _deliveryAddressController.text,
                  isTrafficDemo: _trafficDemoScenario != null,
                  demoPickupMinutes: _trafficDemoScenario?.pickupMinutes,
                ),
                _ => CreateOrderBody(
                  formKey: _formKey,
                  recipientNameController: _recipientNameController,
                  recipientPhoneController: _recipientPhoneController,
                  noteController: _noteController,
                  itemNameController: _itemNameController,
                  itemDescriptionController: _itemDescriptionController,
                  itemWeightController: _itemWeightController,
                  cargoPricingFields: _cargoEnabled
                      ? CargoPricingFields(
                          settings: _quote!.settings!,
                          weightController: _itemWeightController,
                          countController: _packageCountController,
                          sizeValue: _cargoSizeValue,
                          onSizeChanged: (value) =>
                              setState(() => _cargoSizeValue = value),
                        )
                      : null,
                  itemCategory: _itemCategory,
                  cargoImage: _cargoImage,
                  existingCargoImageUrl: _existingItemImageUrl,
                  recreateNotice: _recreateNotice,
                  requiredText: requiredOrderText,
                  validatePhone: validateVietnamPhone,
                  onCategoryChanged: (value) =>
                      setState(() => _itemCategory = value),
                  onPickCamera: () => _pickCargoImage(ImageSource.camera),
                  onPickGallery: () => _pickCargoImage(ImageSource.gallery),
                  onRemoveImage: () => setState(() {
                    _cargoImage = null;
                    _existingItemImageUrl = null;
                  }),
                  onAutofillDemo: _autofillDemoData,
                ),
              },
            ),
    );
  }
}
