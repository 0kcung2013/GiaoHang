import 'package:flutter/material.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/providers/customer_providers.dart';
import '../../../core/providers/location_providers.dart';
import 'destination_history_store.dart';
import 'destination_picker_screen.dart';
import 'dispatch_preferences.dart';
import 'dispatch_preferences_providers.dart';
import 'dispatch_preferences_strings.dart';
import 'widgets/dispatch_mode_selector.dart';
import 'widgets/dispatch_mode_form.dart';

class DispatchPreferencesScreen extends ConsumerStatefulWidget {
  const DispatchPreferencesScreen({
    super.key,
    required this.userId,
    required this.initial,
    this.embedded = false,
  });
  final String userId;
  final DispatchPreferences initial;
  final bool embedded;
  @override
  ConsumerState<DispatchPreferencesScreen> createState() =>
      _DispatchPreferencesScreenState();
}

class _DispatchPreferencesScreenState
    extends ConsumerState<DispatchPreferencesScreen> {
  final _destinationHistory = DestinationHistoryStore();
  late DispatchMode _mode;
  late int? _deliveryLimit;
  String? _areaId;
  DispatchDestination? _destination;
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _mode = widget.initial.mode;
    _deliveryLimit = widget.initial.nearbyDeliveryLimitMeters;
    _areaId = widget.initial.areaId;
    if (widget.initial.destination != null) {
      _destination = DispatchDestination(
        widget.initial.destination!,
        widget.initial.destinationLabel!,
      );
    }
  }

  Future<void> _persist(DispatchMode mode, DispatchDestination? destination) =>
      ref
          .read(dispatchPreferencesRepositoryProvider)
          .save(
            DispatchPreferences(
              mode: mode,
              areaId: mode == DispatchMode.area ? _areaId : null,
              destination: mode == DispatchMode.destination
                  ? destination?.point
                  : null,
              destinationLabel: mode == DispatchMode.destination
                  ? destination?.label
                  : null,
              nearbyDeliveryLimitMeters: _deliveryLimit,
            ),
          );

  void _refreshPreferences() {
    ref.invalidate(dispatchPreferencesProvider(widget.userId));
    ref.invalidate(driverByUserIdProvider(widget.userId));
    ref.invalidate(destinationUsageProvider(widget.userId));
  }

  String _saveErrorMessage(Object error) {
    if (error is PostgrestException) {
      if (error.message.contains('DISPATCH_OFFER_PENDING')) {
        return DispatchPreferencesStrings.pendingOffer;
      }
      if (error.message.contains('DESTINATION_DAILY_LIMIT_REACHED')) {
        if (mounted) ref.invalidate(destinationUsageProvider(widget.userId));
        return DispatchPreferencesStrings.dailyLimitReached;
      }
    }
    return DispatchPreferencesStrings.saveError;
  }

  Future<void> _openDestinationPicker(LatLng? origin) async {
    final userId = widget.userId;
    final picked = await Navigator.push<DispatchDestination>(
      context,
      MaterialPageRoute(
        builder: (_) => DestinationPickerScreen(
          origin: origin,
          loadRecentDestinations: () => _destinationHistory.load(userId),
        ),
      ),
    );
    if (!mounted || picked == null) return;

    setState(() {
      _destination = picked;
      _error = null;
    });
  }

  Future<void> _save({bool end = false}) async {
    if (_saving) return;
    final mode = end ? DispatchMode.nearby : _mode;
    final destination = _destination;
    final userId = widget.userId;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _persist(mode, destination);
      var message = DispatchPreferencesStrings.savedMode(
        dispatchModeLabel(mode),
      );
      if (mode == DispatchMode.destination && destination != null) {
        try {
          await _destinationHistory.record(userId, destination);
        } catch (_) {
          message = '$message ${DispatchPreferencesStrings.saveHistoryError}';
        }
      }
      if (!mounted) return;
      _refreshPreferences();
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: DriverColors.textOnDark,
              ),
            ),
            backgroundColor: DriverColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      if (!widget.embedded &&
          ModalRoute.of(context)?.isCurrent == true &&
          Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        final message = _saveErrorMessage(error);
        setState(() => _error = message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = ref.watch(driverByUserIdProvider(widget.userId)).valueOrNull;
    final physical = ref.watch(driverPhysicalPositionProvider);
    final origin =
        physical ??
        (driver?.currentLat != null && driver?.currentLng != null
            ? LatLng(driver!.currentLat!, driver.currentLng!)
            : null);
    final canSave =
        !_saving &&
        (_mode == DispatchMode.nearby ||
            (_mode == DispatchMode.area && _areaId != null) ||
            (_mode == DispatchMode.destination && _destination != null));
    final content = SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenH),
                  children: [
                    DispatchModeSelector(
                      mode: _mode,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() {
                              _mode = value;
                              _error = null;
                            }),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    DispatchModeForm(
                      userId: widget.userId,
                      mode: _mode,
                      enabled: !_saving,
                      areaId: _areaId,
                      onAreaChanged: (value) => setState(() => _areaId = value),
                      deliveryLimit: _deliveryLimit,
                      onLimitChanged: (value) =>
                          setState(() => _deliveryLimit = value),
                      destination: _destination,
                      origin: origin,
                      expired:
                          widget.initial.expired &&
                          _destination?.point == widget.initial.destination,
                      onPickDestination: () => _openDestinationPicker(origin),
                    ),
                    if (widget.initial.mode == DispatchMode.destination)
                      TextButton(
                        onPressed: _saving ? null : () => _save(end: true),
                        child: Text(
                          DispatchPreferencesStrings.end,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: DriverColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: DriverColors.bgCard,
              border: Border(top: BorderSide(color: DriverColors.border)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenH,
                    vertical: AppSpacing.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: DriverColors.error,
                              ),
                            ),
                          ),
                        ),
                      FilledButton(
                        onPressed: canSave ? () => _save() : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: DriverColors.accent,
                          foregroundColor: DriverColors.textOnAccent,
                          textStyle: AppTextStyles.labelLarge,
                          minimumSize: const Size.fromHeight(52),
                          shape: const RoundedRectangleBorder(
                            borderRadius: DriverRadius.full,
                          ),
                        ),
                        child: _saving
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(DispatchPreferencesStrings.save),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (widget.embedded) {
      return ColoredBox(color: DriverColors.bgLight, child: content);
    }
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: DriverColors.bgLight,
        appBar: AppBar(
          backgroundColor: DriverColors.bgLight,
          toolbarHeight: MediaQuery.textScalerOf(context).scale(18) > 24
              ? 80
              : 56,
          title: Text(
            DispatchPreferencesStrings.title,
            maxLines: 2,
            style: AppTextStyles.headingMedium,
          ),
        ),
        body: content,
      ),
    );
  }
}
