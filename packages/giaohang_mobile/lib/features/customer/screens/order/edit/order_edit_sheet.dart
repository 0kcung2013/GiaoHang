import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/models/recent_address_model.dart';
import '../../create_order/widgets/map_picker_sheet.dart';
import '../utils/order_list_format.dart';
import 'customer_order_edit_service.dart';
import 'order_edit_draft.dart';
import 'order_edit_strings.dart';
import 'widgets/order_edit_fields.dart';
import 'widgets/order_edit_contact_fields.dart';
import 'widgets/order_edit_route_quote.dart';

Future<OrderModel?> showOrderEditSheet(
  BuildContext context,
  OrderModel order,
) => showModalBottomSheet<OrderModel>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: false,
  enableDrag: false,
  backgroundColor: Colors.transparent,
  builder: (_) => OrderEditSheet(order: order),
);

class OrderEditSheet extends ConsumerStatefulWidget {
  const OrderEditSheet({super.key, required this.order, this.locationPicker});
  final OrderModel order;
  final Future<MapPickerResult?> Function(
    BuildContext context,
    bool pickup,
    MapPickerResult selection,
    MapPickerResult pickupSelection,
  )?
  locationPicker;
  @override
  ConsumerState<OrderEditSheet> createState() => _OrderEditSheetState();
}

class _OrderEditSheetState extends ConsumerState<OrderEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _recipient = TextEditingController(
    text: widget.order.recipientName,
  );
  late final _phone = TextEditingController(text: widget.order.recipientPhone);
  late final _item = TextEditingController(text: widget.order.itemName);
  late final _description = TextEditingController(
    text: widget.order.itemDescription,
  );
  late final _note = TextEditingController(text: widget.order.note);
  late var _pickup = orderEditLocation(widget.order, pickup: true);
  late var _delivery = orderEditLocation(widget.order, pickup: false);
  OrderEditQuote? _quote;
  String? _error;
  bool _busy = false;

  OrderEditDraft get _draft => OrderEditDraft(
    pickup: _pickup,
    delivery: _delivery,
    recipientName: _recipient.text,
    recipientPhone: _phone.text,
    itemName: _item.text,
    itemDescription: _description.text,
    note: _note.text,
  );

  @override
  void dispose() {
    for (final c in [_recipient, _phone, _item, _description, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(bool pickup) async {
    FocusScope.of(context).unfocus();
    final selection = pickup ? _pickup : _delivery;
    final selectionFuture = widget.locationPicker != null
        ? widget.locationPicker!(context, pickup, selection, _pickup)
        : showModalBottomSheet<MapPickerResult>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            builder: (_) => MapPickerSheet(
              initialPosition: selection.position,
              initialSelection: selection,
              pickupSelection: pickup ? null : _pickup,
              addressType: pickup
                  ? RecentAddressType.pickup
                  : RecentAddressType.delivery,
            ),
          );
    final result = await selectionFuture;
    if (!mounted || result == null) return;
    setState(() {
      if (pickup) {
        _pickup = result;
      } else {
        _delivery = result;
      }
      _quote = null;
      _error = null;
    });
  }

  Future<void> _calculate() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final quote = await ref
          .read(customerOrderEditServiceProvider)
          .quote(widget.order, _draft);
      if (mounted) setState(() => _quote = quote);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is OrderEditException
              ? error.message
              : OrderEditStrings.routeFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await ref
          .read(customerOrderEditServiceProvider)
          .save(widget.order, _draft, _quote);
      if (mounted) Navigator.pop(context, saved);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is OrderEditException
              ? error.message
              : OrderEditStrings.failed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final changedRoute = _draft.routeChanged(widget.order);
    final feeChanged =
        _quote != null &&
        _quote!.deliveryFee != widget.order.deliveryFee.round();
    final feeLocked =
        changedRoute &&
        feeChanged &&
        (widget.order.paymentMethod != 'cash' ||
            widget.order.paymentStatus.databaseValue != 'not_required');
    final needQuote = changedRoute && _quote == null;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: FractionallySizedBox(
          heightFactor: keyboardInset > 0 ? 1 : 0.95,
          child: Material(
            color: AppColors.bgLight,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenH,
                          AppSpacing.sm,
                          AppSpacing.sm,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                OrderEditStrings.title,
                                style: AppTextStyles.headingMedium,
                              ),
                            ),
                            IconButton(
                              tooltip: OrderEditStrings.close,
                              onPressed: _busy
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.screenH,
                          ),
                          child: AbsorbPointer(
                            absorbing: _busy,
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    orderListCode(widget.order),
                                    style: AppTextStyles.mono.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  if (widget.order.isAssignmentTimedOutAt(
                                    DateTime.now(),
                                  )) ...[
                                    Text(
                                      OrderEditStrings.timedOut,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                  ],
                                  OrderEditLocationField(
                                    label: OrderEditStrings.pickup,
                                    selection: _pickup,
                                    pickup: true,
                                    onTap: () => _pick(true),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  OrderEditLocationField(
                                    label: OrderEditStrings.delivery,
                                    selection: _delivery,
                                    pickup: false,
                                    onTap: () => _pick(false),
                                  ),
                                  if (changedRoute)
                                    OrderEditRouteQuote(
                                      order: widget.order,
                                      quote: _quote,
                                      busy: _busy,
                                      feeLocked: feeLocked,
                                      onCalculate: _calculate,
                                    ),
                                  const SizedBox(height: AppSpacing.xl2),
                                  OrderEditContactFields(
                                    recipient: _recipient,
                                    phone: _phone,
                                    item: _item,
                                    description: _description,
                                    note: _note,
                                  ),
                                  const SizedBox(height: AppSpacing.xl2),
                                  if (keyboardInset > 0)
                                    _saveAction(
                                      needQuote: needQuote,
                                      feeLocked: feeLocked,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (keyboardInset == 0)
                        _saveAction(needQuote: needQuote, feeLocked: feeLocked),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _saveAction({required bool needQuote, required bool feeLocked}) =>
      Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenH,
          AppSpacing.md,
          AppSpacing.screenH,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
            FilledButton(
              onPressed: _busy || needQuote || feeLocked ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                minimumSize: const Size(48, 52),
                padding: const EdgeInsets.all(AppSpacing.lg),
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
                textStyle: AppTextStyles.labelLarge,
              ),
              child: Text(
                _busy
                    ? (needQuote
                          ? OrderEditStrings.quoting
                          : OrderEditStrings.saving)
                    : needQuote
                    ? OrderEditStrings.routeRequired
                    : OrderEditStrings.save,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
}
