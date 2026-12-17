import 'dart:math' as math;

import 'speed_features.dart';

/// Stop proximity for the v3 effective-speed model, mirroring
/// `supabase/functions/_shared/delivery_eta_sim_stop_features.mjs`.
/// Positions are geometry meters along one leg; a stop slows the approach
/// before it, never the road after it.
const stopZoneSignal = 60.0, stopZoneJunction = 30.0, stopZoneEndpoint = 80.0;
const _mergeMeters = 30.0;
double _round(double value) => (value * 10).round() / 10;

class RouteStops {
  const RouteStops(this.signals, this.junctions);
  final List<double> signals, junctions;
}

/// A traffic signal outranks a junction at the same place; nearby OSM nodes of
/// one intersection count as a single stop at the first node reached.
RouteStops routeStops(List<double> lengths, List? nodes, RoadNodeIndex index) {
  final signals = <double>[], junctions = <double>[];
  if (nodes == null || nodes.length != lengths.length + 1) {
    return RouteStops(signals, junctions);
  }
  var along = 0.0;
  for (var i = 0; i < nodes.length; i++) {
    if (i > 0) along += lengths[i - 1];
    // The first node is the departure point, handled by the endpoint zone.
    if (i == 0) continue;
    final value = index.get(nodes[i] as num?);
    if (value == null) continue;
    final list = (value >> 5) & 1 == 1
        ? signals
        : (value >> 4) & 1 == 1
        ? junctions
        : null;
    if (list == null) continue;
    if (list.isNotEmpty && along - list.last < _mergeMeters) continue;
    list.add(along);
  }
  return RouteStops(signals, [
    for (final at in junctions)
      if (!signals.any((s) => (s - at).abs() < _mergeMeters)) at,
  ]);
}

double _approach(List<double> stops, double zone, double at) {
  var value = 0.0;
  for (final stop in stops) {
    final gap = stop - at;
    if (gap >= 0 && gap <= zone) value = math.max(value, 1 - gap / zone);
  }
  return value;
}

List<double> stopFeatures(RouteStops stops, double total, double at) {
  final end = math.max(
    0.0,
    math.max(1 - at / stopZoneEndpoint, 1 - (total - at) / stopZoneEndpoint),
  );
  return [
    _round(_approach(stops.signals, stopZoneSignal, at)),
    _round(_approach(stops.junctions, stopZoneJunction, at)),
    _round(end),
  ];
}

/// Cut points inside each approach zone keep proximity piecewise: 10 m for
/// signals and leg ends, 15 m for the short junction zone.
List<double> stopCuts(
  RouteStops stops,
  double total,
  double start,
  double length,
) {
  final values = <double>[0, 1];
  final zones = <(double, double, double)>[
    (0, stopZoneEndpoint, 10),
    (total - stopZoneEndpoint, total, 10),
    for (final at in stops.signals) (at - stopZoneSignal, at, 10),
    for (final at in stops.junctions) (at - stopZoneJunction, at, 15),
  ];
  for (final (from, to, step) in zones) {
    if (to <= start || from >= start + length) continue;
    for (var at = from; at <= to + 1e-9; at += step) {
      if (at > start && at < start + length) values.add((at - start) / length);
    }
  }
  return values;
}
