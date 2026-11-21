import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../data/osm_tile_http_client.dart';

class CustomerMapTiles extends StatefulWidget {
  const CustomerMapTiles({
    super.key,
    this.tileProvider,
    this.noticeAlignment = const Alignment(0, -0.18),
  });

  final TileProvider? tileProvider;
  final Alignment noticeAlignment;

  @override
  State<CustomerMapTiles> createState() => _CustomerMapTilesState();
}

class _CustomerMapTilesState extends State<CustomerMapTiles> {
  static const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _failedLabel = 'Chưa tải được bản đồ';
  static const _retryLabel = 'Tải lại';
  static const _retryingLabel = 'Đang tải bản đồ';

  late TileProvider _provider = _newProvider();
  Timer? _deadline;
  int _loadAttempt = 0;
  bool _hasImage = false;
  bool _failed = false;
  bool _retrying = false;
  bool _rebuildScheduled = false;

  @override
  void initState() {
    super.initState();
    _startDeadline();
  }

  void _startDeadline() {
    _deadline?.cancel();
    _deadline = Timer(const Duration(seconds: 12), _onFailure);
  }

  void _onFailure() {
    if (_hasImage || _failed) return;
    _deadline?.cancel();
    _failed = true;
    _retrying = false;
    _scheduleNoticeUpdate();
  }

  Widget _buildTile(BuildContext context, Widget child, TileImage tile) {
    if (!_hasImage && tile.imageInfo != null && !tile.loadError) {
      _hasImage = true;
      _deadline?.cancel();
      if (_failed || _retrying) {
        _failed = false;
        _retrying = false;
        _scheduleNoticeUpdate();
      }
    }
    return child;
  }

  // Tile callbacks can run while the map is building.
  void _scheduleNoticeUpdate() {
    if (_rebuildScheduled) return;
    _rebuildScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _rebuildScheduled = false;
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _retry() {
    setState(() {
      _failed = false;
      _retrying = true;
      _loadAttempt++;
      _provider = _newProvider();
    });
    _startDeadline();
  }

  TileProvider _newProvider() =>
      widget.tileProvider ??
      NetworkTileProvider(httpClient: createOsmTileHttpClient());

  @override
  void dispose() {
    _deadline?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      TileLayer(
        // Flutter Map 7.0.2 does not subscribe to its reset stream while
        // mounted. Recreate only the tiles and keep the existing map camera.
        key: ValueKey(_loadAttempt),
        tileProvider: _provider,
        urlTemplate: _tileUrl,
        userAgentPackageName: 'com.datn.giaohang',
        maxNativeZoom: 19,
        evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
        errorTileCallback: (_, _, _) => _onFailure(),
        tileBuilder: _buildTile,
      ),
      if (_failed || _retrying)
        Align(
          alignment: widget.noticeAlignment,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Material(
              color: AppColors.bgCard,
              elevation: 2,
              borderRadius: AppRadius.md,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Semantics(
                  liveRegion: true,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: Text(
                          _failed ? _failedLabel : _retryingLabel,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (_failed)
                        TextButton(
                          onPressed: _retry,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            foregroundColor: AppColors.primary,
                          ),
                          child: const Text(_retryLabel),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
