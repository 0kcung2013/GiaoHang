part of 'driver_return_navigation_screen.dart';

extension _DriverReturnNavigationActions on _DriverReturnNavigationScreenState {
  Future<void> _loadCancellationState() async {
    final source = widget.repository;
    if (source is! OrderReturnRedeliveryRepository ||
        _mission.status != OrderReturnStatus.returning) {
      return;
    }
    try {
      final allowed = await (source as OrderReturnRedeliveryRepository)
          .canCancelReturn(widget.order.id);
      _updateUi(() => _canCancelReturn = allowed);
    } catch (_) {
      _updateUi(() => _canCancelReturn = false);
    }
  }

  Future<void> _cancelReturn() async {
    final source = widget.repository;
    if (_submitting ||
        !_canCancelReturn ||
        source is! OrderReturnRedeliveryRepository) {
      return;
    }
    if (!await showCancelReturnSheet(context) || !mounted) return;
    _updateUi(() => _submitting = true);
    try {
      final mission = await (source as OrderReturnRedeliveryRepository)
          .cancelReturn(
            orderId: widget.order.id,
            reason: ReturnNavigationStrings.cancelReturnReason,
          );
      if (mission.status != OrderReturnStatus.cancelled) {
        throw StateError('RETURN_CANCEL_NOT_ALLOWED');
      }
      await _tracker.stop();
      if (!mounted) return;
      _updateUi(() {
        _mission = mission;
        _movementStarted = false;
        _canCancelReturn = false;
      });
      await ref
          .read(driverNavSessionsProvider.notifier)
          .remove(widget.order.id);
      if (!mounted) return;
      Navigator.of(context).pop(
        ReturnRedeliveryResult(
          order: widget.order.copyWith(
            status: 'delivering',
            statusNote: ReturnNavigationStrings.cancelReturnReason,
          ),
          position: _position,
        ),
      );
    } catch (_) {
      _updateUi(() => _error = ReturnNavigationStrings.cancelReturnError);
    } finally {
      _updateUi(() => _submitting = false);
    }
  }

  Future<void> _startReturn() async {
    if (_submitting || _mission.status != OrderReturnStatus.approved) return;
    _updateUi(() => _submitting = true);
    try {
      final mission = await widget.repository.startReturn(widget.order.id);
      if (mounted) {
        _updateUi(() {
          _mission = mission;
          _error = null;
        });
        unawaited(_saveNavigationSession());
        await _loadCancellationState();
      }
    } catch (error) {
      if (mounted) {
        _updateUi(() => _error = ReturnNavigationStrings.startReturnError);
      }
    } finally {
      if (mounted) _updateUi(() => _submitting = false);
    }
  }

  Future<void> _completeReturn() async {
    if (_loading ||
        _submitting ||
        _mission.status != OrderReturnStatus.returning) {
      return;
    }
    final uploaded = <XFile, String>{};
    final result = await showDriverReturnConfirmationSheet(
      context,
      onConfirm: (result) async {
        final point = await _resolveReturnConfirmationPosition();
        if (point == null) throw StateError('RETURN_LOCATION_REQUIRED');
        final distance = ReturnCompletionGuard.distanceMeters(
          currentLat: point.latitude,
          currentLng: point.longitude,
          destinationLat: _destination.latitude,
          destinationLng: _destination.longitude,
        );
        if (!ReturnCompletionGuard.canComplete(distance)) {
          throw StateError('RETURN_OUTSIDE_GEOFENCE');
        }
        final mission = await (widget.proofService ?? ReturnProofService())
            .complete(
              orderId: widget.order.id,
              photos: result.photos,
              signature: result.signature,
              receiverName: result.receiverName,
              note: result.note,
              uploaded: uploaded,
            );
        if (mounted) _updateUi(() => _mission = mission);
      },
      locationProvider: () {
        final position = _position;
        if (position == null) return null;
        return DeliveryProofLocation(
          latitude: position.latitude,
          longitude: position.longitude,
        );
      },
    );
    if (result == null || !mounted) return;
    _updateUi(() => _submitting = true);
    try {
      await _tracker.stop();
      _movementStarted = false;
      await ref
          .read(driverNavSessionsProvider.notifier)
          .remove(widget.order.id);
      if (!mounted) return;
      await showReturnSuccessDialog(
        context,
        returnFee: _mission.driverReturnEarning,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        _updateUi(() => _error = ReturnCompletionGuard.userMessage(error));
      }
    } finally {
      if (mounted) _updateUi(() => _submitting = false);
    }
  }

  Future<LatLng?> _resolveReturnConfirmationPosition() async {
    final strategy = ReturnConfirmationPositionPolicy.resolve(
      usesRouteSimulation: _usesRouteSimulation,
      displayedSource: _positionSource,
    );
    if (strategy == ReturnConfirmationPositionStrategy.displayedPosition) {
      return _position;
    }
    if (strategy == ReturnConfirmationPositionStrategy.serverProfile) {
      final serverPosition = await _loadServerProfilePosition(refresh: true);
      if (serverPosition == null) return null;
      await _onPositionChanged(
        serverPosition,
        source: DriverPositionSource.serverProfile,
      );
      return _position;
    }

    final current = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    await _onPositionChanged(
      LatLng(current.latitude, current.longitude),
      source: kIsWeb
          ? DriverPositionSource.browserGps
          : DriverPositionSource.deviceGps,
    );
    return _position;
  }
}
