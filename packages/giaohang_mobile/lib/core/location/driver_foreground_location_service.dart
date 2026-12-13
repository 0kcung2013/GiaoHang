import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_config/giaohang_config.dart';
import 'location_ingest_config.dart';
import 'location_ingest_service.dart';
import 'driver_location_producer_policy.dart';

/// Quyền vị trí đạt được khi tài xế bắt đầu giao hàng.
///
/// Android 11+ có thể chỉ trả về [whileInUse] ở hộp thoại đầu tiên. Foreground
/// service vẫn tiếp tục được phép theo dõi cho phiên giao đang chạy; quyền
/// [always] giúp hệ điều hành cho phép khởi động lại tác vụ vị trí từ nền.
enum DriverLocationPermission { denied, whileInUse, always }

/// Foreground service Android cho phiên giao hàng đang active.
///
/// Service độc lập với màn Map: isolate nền tự lấy GPS và gọi pipeline ingest
/// hiện có. Vì thế khách vẫn nhận vị trí mới khi tài xế thu nhỏ app hoặc trở về
/// dashboard. Service khởi động sau nhận đơn hoặc khi mở điều hướng; dừng khi
/// đơn hoàn tất, hủy hoặc bị thu hồi trước nhận hàng.
class DriverForegroundLocationService {
  DriverForegroundLocationService._();

  static const _serviceId = 601;
  static const _driverProfileIdKey = 'delivery_driver_profile_id';
  static const _driverUserIdKey = 'delivery_driver_user_id';
  static const _orderIdKey = 'delivery_order_id';
  static bool _initialized = false;

  static void initialize() {
    if (kIsWeb || _initialized) return;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'driver_location_tracking',
        channelName: 'Theo dõi vị trí giao hàng',
        channelDescription:
            'Đang chia sẻ vị trí tài xế cho đơn hàng đang giao.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        allowWakeLock: true,
        allowWifiLock: false,
        allowAutoRestart: true,
        stopWithTask: false,
      ),
    );
    _initialized = true;
  }

  static Future<DriverLocationPermission> requestLocationPermission() async {
    if (kIsWeb || !Platform.isAndroid) {
      return DriverLocationPermission.always;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always => DriverLocationPermission.always,
      LocationPermission.whileInUse => DriverLocationPermission.whileInUse,
      _ => DriverLocationPermission.denied,
    };
  }

  static Future<bool> start({
    required String driverProfileId,
    required String driverUserId,
    required String orderId,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    initialize();

    final locationPermission = await requestLocationPermission();
    if (locationPermission == DriverLocationPermission.denied) return false;

    final notificationPermission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (notificationPermission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    await FlutterForegroundTask.saveData(
      key: _driverProfileIdKey,
      value: driverProfileId,
    );
    await FlutterForegroundTask.saveData(
      key: _driverUserIdKey,
      value: driverUserId,
    );
    await FlutterForegroundTask.saveData(key: _orderIdKey, value: orderId);

    if (await FlutterForegroundTask.isRunningService) {
      FlutterForegroundTask.sendDataToTask({
        'driverProfileId': driverProfileId,
        'driverUserId': driverUserId,
        'orderId': orderId,
      });
      return true;
    }

    final result = await FlutterForegroundTask.startService(
      serviceId: _serviceId,
      serviceTypes: const [ForegroundServiceTypes.location],
      notificationTitle: 'Đang chia sẻ vị trí',
      notificationText: 'Vị trí được cập nhật khi đang giao hàng',
      callback: startDriverForegroundLocationTask,
    );
    return result is ServiceRequestSuccess;
  }

  static Future<void> stop() async {
    if (kIsWeb || !Platform.isAndroid) return;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
    await FlutterForegroundTask.removeData(key: _driverProfileIdKey);
    await FlutterForegroundTask.removeData(key: _driverUserIdKey);
    await FlutterForegroundTask.removeData(key: _orderIdKey);
  }
}

/// Entry point bắt buộc là top-level để Android mở isolate foreground service.
@pragma('vm:entry-point')
void startDriverForegroundLocationTask() {
  FlutterForegroundTask.setTaskHandler(_DriverForegroundLocationTaskHandler());
}

class _DriverForegroundLocationTaskHandler extends TaskHandler {
  StreamSubscription<Position>? _positionStream;
  LocationIngestService? _ingest;
  String? _driverProfileId;
  String? _driverUserId;
  String? _orderId;
  bool _uploading = false;
  bool _sampling = false;
  DateTime? _lastSampleAt;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    await _restoreDeliveryContext();
    await _initializeUploader();
    _startGpsStream();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    if (_sampling ||
        (_lastSampleAt != null &&
            DateTime.now().difference(_lastSampleAt!) <
                (LocationIngestConfig.adaptiveGps
                    ? LocationIngestConfig.stoppedInterval
                    : const Duration(seconds: 15)))) {
      return;
    }
    _sampling = true;
    unawaited(() async {
      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
        _publish(position);
      } catch (error) {
        debugPrint('[ForegroundGPS] Fresh sample unavailable: $error');
      } finally {
        _sampling = false;
      }
    }());
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await _positionStream?.cancel();
    _positionStream = null;
    await _ingest?.dispose();
    _ingest = null;
  }

  @override
  void onReceiveData(Object data) {
    if (data is! Map) return;
    final profileId = data['driverProfileId']?.toString();
    final userId = data['driverUserId']?.toString();
    final orderId = data['orderId']?.toString();
    if (profileId == null ||
        profileId.isEmpty ||
        userId == null ||
        userId.isEmpty ||
        orderId == null ||
        orderId.isEmpty) {
      return;
    }
    _driverProfileId = profileId;
    _driverUserId = userId;
    _orderId = orderId;
  }

  Future<void> _restoreDeliveryContext() async {
    _driverProfileId = await FlutterForegroundTask.getData<String>(
      key: DriverForegroundLocationService._driverProfileIdKey,
    );
    _driverUserId = await FlutterForegroundTask.getData<String>(
      key: DriverForegroundLocationService._driverUserIdKey,
    );
    _orderId = await FlutterForegroundTask.getData<String>(
      key: DriverForegroundLocationService._orderIdKey,
    );
  }

  Future<void> _initializeUploader() async {
    try {
      await Supabase.initialize(
        url: SupabaseConstants.supabaseUrl,
        anonKey: SupabaseConstants.supabaseAnonKey,
      );
      _ingest = LocationIngestService();
    } catch (error) {
      debugPrint('[ForegroundGPS] Cannot initialize uploader: $error');
    }
  }

  void _startGpsStream() {
    _positionStream?.cancel();
    _positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen(
          _publish,
          onError: (Object error) {
            debugPrint('[ForegroundGPS] Stream error: $error');
          },
        );
  }

  void _publish(Position position) {
    if (_uploading ||
        _ingest == null ||
        _driverProfileId == null ||
        _driverUserId == null ||
        _orderId == null) {
      return;
    }
    _uploading = true;
    _lastSampleAt = DateTime.now();
    unawaited(() async {
      try {
        await _ingest!.ingest(
          driverProfileId: _driverProfileId,
          driverUserId: _driverUserId,
          orderId: _orderId,
          lat: position.latitude,
          lng: position.longitude,
          heading: position.heading,
          speed: position.speed,
          accuracy: position.accuracy,
          capturedAt: position.timestamp,
          prioritySync: true,
          coordinateSpace: LocationIngestCoordinateSpace.mapCoordinates,
        );
        FlutterForegroundTask.sendDataToMain({
          'type': 'driver_location',
          'lat': position.latitude,
          'lng': position.longitude,
        });
      } finally {
        _uploading = false;
      }
    }());
  }
}
