import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import '../widgets/business_charts.dart';
import '../widgets/business_frame.dart';

class BusinessOrderMapDialog extends StatefulWidget {
  const BusinessOrderMapDialog({
    super.key,
    required this.code,
    required this.load,
  });

  final String code;
  final Future<BusinessOrderMapData?> Function() load;

  @override
  State<BusinessOrderMapDialog> createState() => _BusinessOrderMapDialogState();
}

class _BusinessOrderMapDialogState extends State<BusinessOrderMapDialog> {
  BusinessOrderMapData? _data;
  Timer? _refreshTimer;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_busy) return;
    _refreshTimer?.cancel();
    setState(() => _busy = true);
    try {
      final next = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = next;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (businessActiveMapStatuses.contains(_data?.order['status'])) {
          _refreshTimer = Timer(const Duration(seconds: 10), _refresh);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    backgroundColor: BusinessVisual.background,
    child: SizedBox(
      width: 780,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Bản đồ đơn ${widget.code}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: BusinessText.refresh,
                  onPressed: _busy ? null : _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
                IconButton(
                  tooltip: 'Đóng bản đồ',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (_busy && _data == null) const LinearProgressIndicator(),
            if (_failed)
              BusinessLoadNote(
                message: 'Chưa tải được vị trí của đơn.',
                retry: _busy ? null : _refresh,
              ),
            if (_data case final data?)
              _OrderMap(data: data)
            else if (!_busy && !_failed)
              const BusinessLoadNote(message: 'Không tìm thấy đơn hàng.'),
          ],
        ),
      ),
    ),
  );
}

typedef _MapStop = ({
  LatLng location,
  String label,
  Color color,
  IconData icon,
});

class _OrderMap extends StatelessWidget {
  const _OrderMap({required this.data});

  final BusinessOrderMapData data;

  @override
  Widget build(BuildContext context) {
    final status = data.order['status'];
    final returning = BusinessOrderPhase.returns.codes.contains(status);
    final pickup = _point(data.order, 'pickup');
    final delivery = _point(data.order, 'delivery');
    final destination = _point(data.returnStop, 'destination');
    final driver = _point(data.driver, 'current');
    final stops = <_MapStop>[
      if (status != 'returned' || destination == null) ...[
        if (pickup != null)
          (
            location: pickup,
            label: 'Điểm lấy',
            color: BusinessVisual.accent,
            icon: Icons.inventory_2_outlined,
          ),
        if (delivery != null)
          (
            location: delivery,
            label: 'Điểm giao',
            color: const Color(0xff247764),
            icon: Icons.location_on_outlined,
          ),
      ],
      if (destination != null)
        (
          location: destination,
          label: 'Điểm hoàn hàng',
          color: const Color(0xff9a561e),
          icon: Icons.assignment_return_outlined,
        ),
      if (driver != null)
        (
          location: driver,
          label: 'Vị trí tài xế gần nhất',
          color: const Color(0xff235e94),
          icon: Icons.local_shipping_outlined,
        ),
    ];
    if (stops.isEmpty) {
      return const BusinessLoadNote(message: 'Đơn này chưa có tọa độ bản đồ.');
    }
    final coordinates = stops.map((stop) => stop.location).toSet().toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          businessOrderStatus(status),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: (MediaQuery.sizeOf(context).height * .54).clamp(190.0, 475.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: FlutterMap(
              key: ValueKey((status, stops.length)),
              options: MapOptions(
                initialCenter: coordinates.first,
                initialZoom: 15,
                initialCameraFit: coordinates.length > 1
                    ? CameraFit.coordinates(
                        coordinates: coordinates,
                        padding: const EdgeInsets.all(46),
                        maxZoom: 16,
                      )
                    : null,
                maxZoom: 19,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.datn.giaohang',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    for (final stop in stops)
                      Marker(
                        point: stop.location,
                        width: 38,
                        height: 38,
                        child: Tooltip(
                          message: stop.label,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: stop.color,
                              foregroundColor: Colors.white,
                              child: Icon(stop.icon, size: 18),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [for (final stop in stops) _StopLegend(stop: stop)],
        ),
        if (returning && destination == null)
          const Text('Chưa có tọa độ điểm hoàn hàng.'),
      ],
    );
  }

  static LatLng? _point(BusinessRow? source, String prefix) {
    final lat = source?['${prefix}_lat'];
    final lng = source?['${prefix}_lng'];
    if (lat is! num ||
        lng is! num ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180 ||
        (lat == 0 && lng == 0)) {
      return null;
    }
    return LatLng(lat.toDouble(), lng.toDouble());
  }
}

class _StopLegend extends StatelessWidget {
  const _StopLegend({required this.stop});

  final _MapStop stop;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(stop.icon, color: stop.color, size: 16),
      const SizedBox(width: 5),
      Text(stop.label),
    ],
  );
}
