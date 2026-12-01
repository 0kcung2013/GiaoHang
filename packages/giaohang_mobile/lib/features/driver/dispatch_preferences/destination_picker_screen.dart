import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/services/reverse_geocoding_service.dart';
import '../../customer/screens/create_order/utils/address_search_result.dart';
import '../../customer/screens/create_order/utils/address_search_service.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'dispatch_preferences.dart';
import 'dispatch_preferences_strings.dart';
import 'widgets/destination_history_sheet.dart';
import 'widgets/destination_picker_footer.dart';
import 'widgets/destination_picker_search.dart';
import 'widgets/destination_route_map.dart';

class DestinationPickerScreen extends StatefulWidget {
  const DestinationPickerScreen({
    super.key,
    required this.origin,
    required this.loadRecentDestinations,
    this.searchService,
    this.geocodingService,
    this.tileProvider,
  });

  final LatLng? origin;

  final Future<List<DispatchDestination>> Function() loadRecentDestinations;
  final AddressSearchService? searchService;
  final ReverseGeocodingService? geocodingService;
  final TileProvider? tileProvider;

  @override
  State<DestinationPickerScreen> createState() =>
      _DestinationPickerScreenState();
}

class _DestinationPickerScreenState extends State<DestinationPickerScreen> {
  final _query = TextEditingController();
  final _map = MapController();
  late final _searchService = widget.searchService ?? AddressSearchService();
  late final _geocodingService =
      widget.geocodingService ?? ReverseGeocodingService();
  final _resolvedLabels = <LatLng, String>{};
  Timer? _addressDebounce;
  List<AddressSearchResult> _results = const [];
  DispatchDestination? _selection;
  bool _loading = false;
  bool _resolvingAddress = false;
  String? _error;
  int _searchRequest = 0;
  @override
  void dispose() {
    _query.dispose();
    _map.dispose();
    _addressDebounce?.cancel();
    if (widget.searchService == null) _searchService.dispose();
    if (widget.geocodingService == null) _geocodingService.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.length < 3 || _loading) return;
    final request = ++_searchRequest;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _results = const [];
      _error = null;
    });
    try {
      final results = await _searchService.search(
        query,
        proximity: widget.origin,
      );
      if (mounted && request == _searchRequest && _query.text.trim() == query) {
        setState(() {
          _results = results;
          if (results.isEmpty) _error = DispatchPreferencesStrings.searchEmpty;
        });
      }
    } catch (_) {
      if (mounted && request == _searchRequest && _query.text.trim() == query) {
        setState(() => _error = DispatchPreferencesStrings.searchError);
      }
    } finally {
      if (mounted && request == _searchRequest) {
        setState(() => _loading = false);
      }
    }
  }

  void _clearSearchResults() {
    if (_results.isEmpty && _error == null) return;
    setState(() {
      _results = const [];
      _error = null;
    });
  }

  void _select(DispatchDestination selection, {bool resolvingAddress = false}) {
    _addressDebounce?.cancel();
    FocusScope.of(context).unfocus();
    setState(() {
      _searchRequest++;
      _loading = false;
      _resolvingAddress = resolvingAddress;
      _selection = selection;
      _results = const [];
      _error = null;
    });
  }

  void _selectSearchResult(AddressSearchResult result) {
    _selectAndCenter(
      DispatchDestination(result.position, result.displayAddress),
    );
  }

  void _selectAndCenter(DispatchDestination destination) {
    _select(destination);
    _map.move(destination.point, 16);
  }

  Future<void> _openHistory() async {
    FocusScope.of(context).unfocus();
    final destination = await showModalBottomSheet<DispatchDestination>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          DestinationHistorySheet(load: widget.loadRecentDestinations),
    );
    if (mounted && destination != null) _selectAndCenter(destination);
  }

  void _selectMapPoint(LatLng point) {
    final cachedLabel = _resolvedLabels[point];
    final selection = DispatchDestination(
      point,
      cachedLabel ?? DispatchPreferencesStrings.pinnedDestination,
    );
    _select(selection, resolvingAddress: cachedLabel == null);
    if (cachedLabel != null) return;

    _addressDebounce = Timer(
      const Duration(seconds: 1),
      () => unawaited(_resolveAddress(selection)),
    );
  }

  Future<void> _resolveAddress(DispatchDestination selection) async {
    final point = selection.point;
    var label = _resolvedLabels[point];
    if (label == null) {
      try {
        final address = await _geocodingService.resolve(point);
        // The dispatch preferences RPC accepts labels of up to 300 characters.
        label = String.fromCharCodes(
          address.placeAddress.runes.take(300),
        ).trimRight();
      } catch (_) {
        // A map point can still be used when its address is unavailable.
      }
    }
    if (!mounted) return;
    if (label != null) _resolvedLabels[point] = label;
    if (!identical(_selection, selection)) return;

    setState(() {
      _resolvingAddress = false;
      _selection = DispatchDestination(point, label ?? selection.label);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selection = _selection;
    return Scaffold(
      backgroundColor: DriverColors.bgCard,
      appBar: AppBar(
        backgroundColor: DriverColors.bgCard,
        title: Text(
          DispatchPreferencesStrings.chooseDestination,
          style: AppTextStyles.headingMedium,
        ),
        actions: [
          IconButton(
            tooltip: DispatchPreferencesStrings.recentDestinations,
            onPressed: _openHistory,
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DestinationPickerSearchField(
              controller: _query,
              loading: _loading,
              onSearch: _search,
              onChanged: (_) => _clearSearchResults(),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  fit: StackFit.expand,
                  children: [
                    DestinationRouteMap.picker(
                      origin: widget.origin,
                      destination: selection?.point,
                      mapController: _map,
                      tileProvider: widget.tileProvider,
                      onTap: _selectMapPoint,
                    ),
                    if (_loading)
                      const Align(
                        alignment: Alignment.topCenter,
                        child: LinearProgressIndicator(),
                      ),
                    if (_results.isNotEmpty || _error != null)
                      Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: 600,
                              maxHeight: constraints.maxHeight * 0.65,
                            ),
                            child: DestinationPickerSearchResults(
                              results: _results,
                              error: _error,
                              onSelect: _selectSearchResult,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              DestinationPickerFooter(
                label: _resolvingAddress
                    ? DispatchPreferencesStrings.resolvingDestination
                    : selection?.label,
                onConfirm: selection == null || _resolvingAddress
                    ? null
                    : () => Navigator.pop(context, selection),
              ),
          ],
        ),
      ),
    );
  }
}
