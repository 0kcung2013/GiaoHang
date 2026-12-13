import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../location/browser_fix_stub.dart'
    if (dart.library.js_interop) '../location/browser_fix_web.dart';
import '../location/driver_presence_strings.dart';
import '../location/location_failure.dart';
import '../location/online_location_request.dart';
import '../location/online_position_quality.dart';

class LocationService {
  LocationService({
    bool? isWeb,
    DateTime Function()? now,
    this.androidInterval = const Duration(seconds: 5),
  }) : _isWeb = isWeb ?? kIsWeb,
       _now = now ?? DateTime.now;

  static const acquisitionTimeout = Duration(seconds: 8);
  static const cacheLifetime = Duration(seconds: 5);
  final Duration androidInterval;
  final bool _isWeb;
  final DateTime Function() _now;
  final _updates = StreamController<Position>.broadcast();
  StreamSubscription<Position>? _acquisitionSubscription;
  Future<Position?>? _acquisition;
  Future<Position>? _browserRead;
  Future<Position>? _onlineAcquisition;
  OnlineLocationRequest? _onlineRequest;
  Position? _latest;
  Position? _lastValidOnlinePosition;
  bool _disposed = false;
  int _acquisitionGeneration = 0;
  LocationFailure? lastFailure;

  StreamSubscription<Position>? _positionStream;
  bool _isTracking = false;
  int _trackingGeneration = 0;

  bool get isWeb => _isWeb;
  bool get isTracking => _isTracking;

  bool _transientBrowserError(Object error) =>
      _isWeb && (error is PositionUpdateException || error is TimeoutException);

  String _describeError(Object error) {
    if (_isWeb &&
        error is PositionUpdateException &&
        (error.message?.isEmpty ?? true)) {
      return 'Browser geolocation: POSITION_UNAVAILABLE (code 2, no details)';
    }
    return error.toString();
  }

  Future<bool> requestPermission() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      final result = await Geolocator.requestPermission();
      return result == LocationPermission.whileInUse ||
          result == LocationPermission.always;
    }
    if (permission == LocationPermission.deniedForever) {
      return false;
    }
    return true;
  }

  Future<Position?> getCurrentPosition() {
    if (_disposed) return Future.value(null);
    if (_acquisition != null) return _acquisition!;
    final latest = _recentPosition;
    if (latest != null) {
      return Future.value(latest);
    }
    final request = _acquire();
    _acquisition = request;
    unawaited(
      request.then((_) {
        if (identical(_acquisition, request)) _acquisition = null;
      }),
    );
    return request;
  }

  Future<Position>? _directBrowserRead() {
    if (!_isWeb || _disposed) return null;
    if (_browserRead != null) return _browserRead;
    final read = readBrowserFix(acquisitionTimeout);
    if (read == null) return null;
    return _browserRead = read.whenComplete(() => _browserRead = null);
  }

  /// An explicit retry takes its own measurement even if the periodic watch
  /// is already waiting for the browser to report movement.
  Future<Position?> getPositionForInspection() async {
    if (_disposed) return null;
    final read = _directBrowserRead();
    if (read == null) return getCurrentPosition();
    try {
      final fix = await read;
      if (_disposed) return null;
      rememberOnlinePosition(fix);
      lastFailure = null;
      return fix;
    } catch (error) {
      if (!_disposed) lastFailure = LocationFailure.from(error);
      return null;
    }
  }

  Position? get _recentPosition {
    final latest = _latest;
    if (lastFailure != null || latest == null) return null;
    final age = _now().difference(latest.timestamp);
    return !age.isNegative && age <= cacheLifetime ? latest : null;
  }

  Future<Position?> _acquire() async {
    final generation = ++_acquisitionGeneration;
    try {
      final position = await _readDevicePosition(
        generation,
      ).timeout(acquisitionTimeout);
      if (_disposed) return null;
      _latest = position;
      rememberOnlinePosition(position);
      lastFailure = null;
      return position;
    } catch (e) {
      final failure = LocationFailure.from(e);
      if (failure != LocationFailure.timeout || lastFailure != failure) {
        debugPrint('[GPS] getCurrentPosition error: ${_describeError(e)}');
      }
      lastFailure = failure;
      return null;
    } finally {
      if (generation == _acquisitionGeneration) {
        _acquisitionGeneration++;
        unawaited(_acquisitionSubscription?.cancel());
        _acquisitionSubscription = null;
      }
    }
  }

  Future<Position> _readDevicePosition(int generation) async {
    if (!_isWeb) {
      if (!await requestPermission()) {
        throw const PermissionDeniedException('Location permission denied');
      }
      if (generation != _acquisitionGeneration || _disposed) {
        throw TimeoutException('Location acquisition expired');
      }
      final latest = _recentPosition;
      if (latest != null) return latest;
      if (_isTracking) return _readFromStream(_updates.stream);
      return Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: acquisitionTimeout,
        ),
      );
    }
    // geolocator_web 4.1.4 passes Duration.inMicroseconds to browser milliseconds.
    // Use a cancellable watch with a Dart deadline, also covering permission UI.
    // Keep a cold tracking watch alive. Once it has delivered a fix, a
    // stationary browser may never notify it again until the device moves.
    if (_isTracking && _latest == null) return _readFromStream(_updates.stream);
    final previous = _latest;
    final fresh = Geolocator.getPositionStream(
      locationSettings: WebSettings(
        accuracy: LocationAccuracy.high,
        maximumAge: previous == null ? cacheLifetime : Duration.zero,
      ),
    );
    if (previous == null) return _readFromStream(fresh);
    // Either source can deliver the next capture. Cancel the temporary watch
    // and our listener (never the tracking watch) on success, timeout or dispose.
    final measured = Stream<Position>.multi((controller) {
      final sources = [fresh, if (_isTracking) _updates.stream];
      final unavailable = <Stream<Position>>{};
      final subscriptions = [
        for (final stream in sources)
          stream.listen(
            (p) {
              unavailable.remove(stream);
              controller.addSync(p);
            },
            onError: (Object error, StackTrace stack) {
              unavailable.add(stream);
              if (!_transientBrowserError(error) ||
                  unavailable.length == sources.length) {
                controller.addErrorSync(error, stack);
              }
            },
            onDone: () {
              unavailable.add(stream);
              if (unavailable.length == sources.length) controller.closeSync();
            },
          ),
      ];
      controller.onCancel = () async {
        await Future.wait(subscriptions.map((s) => s.cancel()));
      };
    });
    return _readFromStream(
      measured.where((position) {
        final age = _now().difference(position.timestamp);
        return position.timestamp.isAfter(previous.timestamp) &&
            !age.isNegative &&
            age <= cacheLifetime;
      }),
    );
  }

  Future<Position> _readFromStream(Stream<Position> source) {
    final result = Completer<Position>();
    _acquisitionSubscription = source.listen(
      (p) {
        if (!result.isCompleted) result.complete(p);
      },
      onError: (Object error) {
        if (!result.isCompleted) result.completeError(error);
      },
      onDone: () {
        if (!result.isCompleted) {
          result.completeError(
            const PositionUpdateException('Location source stopped'),
          );
        }
      },
    );
    return result.future;
  }

  /// Acquire at PIN submission time, not before the PIN sheet was opened.
  Future<Position> getOnlinePosition() {
    final pending = _onlineAcquisition;
    if (pending != null) return pending;
    final request = _acquireOnlinePosition();
    _onlineAcquisition = request;
    void clear() {
      if (identical(_onlineAcquisition, request)) _onlineAcquisition = null;
    }

    unawaited(
      request.then<void>((_) => clear(), onError: (Object _) => clear()),
    );
    return request;
  }

  Future<Position> _acquireOnlinePosition() async {
    if (_disposed) {
      throw const OnlineLocationException(
        DriverPresenceStrings.positionUnavailable,
      );
    }
    final retained = _lastValidOnlinePosition;
    if (retained != null && _acceptsOnlinePosition(retained)) {
      if (!await requestPermission().timeout(
        acquisitionTimeout,
        onTimeout: () => throw const OnlineLocationException(
          DriverPresenceStrings.onlineTimedOut,
        ),
      )) {
        _lastValidOnlinePosition = null;
        throw const OnlineLocationException(
          DriverPresenceStrings.permissionDenied,
        );
      }
      if (!_isWeb &&
          !await isLocationServiceEnabled().timeout(
            acquisitionTimeout,
            onTimeout: () => throw const OnlineLocationException(
              DriverPresenceStrings.onlineTimedOut,
            ),
          )) {
        _lastValidOnlinePosition = null;
        throw const OnlineLocationException(
          DriverPresenceStrings.serviceDisabled,
        );
      }
      if (_disposed) {
        throw const OnlineLocationException(
          DriverPresenceStrings.positionUnavailable,
        );
      }
      // Preserve the measured capture time and accuracy when re-entering Online.
      if (_acceptsOnlinePosition(retained)) return retained;
    }
    if (_isWeb) {
      final recent = _recentPosition;
      if (recent != null && _acceptsOnlinePosition(recent)) return recent;
      final request = OnlineLocationRequest(
        directRead: _directBrowserRead,
        watch: (accuracy) => accuracy == LocationAccuracy.high && _isTracking
            ? _updates.stream
            : Geolocator.getPositionStream(
                locationSettings: WebSettings(
                  accuracy: accuracy,
                  maximumAge: cacheLifetime,
                ),
              ),
        validate: _onlinePositionRejection,
      );
      _onlineRequest = request;
      try {
        final position = await request.start();
        _latest = position;
        rememberOnlinePosition(position);
        lastFailure = null;
        return position;
      } finally {
        if (identical(_onlineRequest, request)) _onlineRequest = null;
      }
    }
    final position = await getCurrentPosition().timeout(
      acquisitionTimeout,
      onTimeout: () => throw const OnlineLocationException(
        DriverPresenceStrings.onlineTimedOut,
      ),
    );
    if (position == null) {
      throw OnlineLocationException(
        lastFailure?.message ?? DriverPresenceStrings.gpsUnavailable,
      );
    }
    final rejection = _onlinePositionRejection(position);
    if (rejection != null) throw OnlineLocationException(rejection);
    rememberOnlinePosition(position);
    return position;
  }

  /// Share a qualified raw capture across independent GPS subscription owners.
  /// Coarse or older browser samples cannot replace the last qualified capture.
  void rememberOnlinePosition(Position position) {
    if (_disposed || !_acceptsOnlinePosition(position)) return;
    final previous = _lastValidOnlinePosition;
    if (previous == null || !position.timestamp.isBefore(previous.timestamp)) {
      _lastValidOnlinePosition = position;
    }
  }

  bool _acceptsOnlinePosition(Position position) =>
      _onlinePositionRejection(position) == null;

  String? _onlinePositionRejection(Position position) =>
      onlinePositionRejection(position, now: _now(), isWeb: _isWeb);

  void startTracking({
    required void Function(Position position) onPosition,
    void Function(String error)? onError,
    int distanceFilterMeters = 10,
  }) {
    if (_disposed || _isTracking) return;
    _positionStream?.cancel();
    _isTracking = true;
    final generation = ++_trackingGeneration;

    try {
      _positionStream =
          Geolocator.getPositionStream(
            locationSettings:
                !_isWeb && defaultTargetPlatform == TargetPlatform.android
                ? AndroidSettings(
                    accuracy: LocationAccuracy.high,
                    distanceFilter: distanceFilterMeters,
                    intervalDuration: androidInterval,
                  )
                : LocationSettings(
                    accuracy: LocationAccuracy.high,
                    distanceFilter: distanceFilterMeters,
                  ),
          ).listen(
            (position) {
              if (!_isTracking || generation != _trackingGeneration) return;
              _latest = position;
              rememberOnlinePosition(position);
              lastFailure = null;
              _updates.add(position);
              onPosition(position);
            },
            onError: (error) {
              if (generation != _trackingGeneration) return;
              // A browser watch can emit positions after POSITION_UNAVAILABLE.
              if (!_transientBrowserError(error)) _isTracking = false;
              lastFailure = LocationFailure.from(error);
              _updates.addError(error);
              onError?.call(_describeError(error));
            },
            onDone: () {
              if (generation == _trackingGeneration) _isTracking = false;
            },
          );
    } catch (error) {
      _isTracking = false;
      lastFailure = LocationFailure.from(error);
      _updates.addError(error);
      onError?.call(error.toString());
    }
  }

  void stopTracking() {
    _trackingGeneration++;
    _isTracking = false;
    _positionStream?.cancel();
    _positionStream = null;
  }

  Future<bool> isLocationServiceEnabled() async {
    return Geolocator.isLocationServiceEnabled();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _onlineRequest?.cancel();
    _acquisitionGeneration++;
    unawaited(_acquisitionSubscription?.cancel());
    _latest = null;
    _lastValidOnlinePosition = null;
    stopTracking();
    unawaited(_updates.close());
  }
}
