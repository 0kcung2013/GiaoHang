import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

import 'twin_order_detail_loader.dart';
import 'twin_work_data.dart';

class TwinFrame extends StatefulWidget {
  const TwinFrame({
    this.workData,
    this.commandCenter = false,
    this.onCaseSelected,
    this.onWorkRefresh,
    super.key,
  });

  final TwinWorkData? workData;
  final bool commandCenter;
  final ValueChanged<String>? onCaseSelected;
  final VoidCallback? onWorkRefresh;

  @override
  State<TwinFrame> createState() => _TwinFrameState();
}

class _TwinFrameState extends State<TwinFrame> {
  static const _validRanges = {'today', '7d', '30d', 'all'};
  static const _realtimeTables = [
    'orders',
    'support_tickets',
    'risk_reports',
    'case_messages',
  ];

  web.HTMLIFrameElement? _frame;
  late final JSFunction _listener;
  Timer? _pollTimer;
  Timer? _debounceTimer;
  RealtimeChannel? _realtimeChannel;
  bool _loading = false;
  bool _pendingRefetch = false;
  bool _ready = false;
  String _range = 'all';
  final _origin = web.window.location.origin;
  final _uuid = RegExp(
    r'^[a-fA-F0-9]{8}-(?:[a-fA-F0-9]{4}-){3}[a-fA-F0-9]{12}$',
  );

  @override
  void initState() {
    super.initState();
    _listener = ((web.MessageEvent event) {
      if (event.origin != _origin ||
          _frame == null ||
          event.source != _frame!.contentWindow) {
        return;
      }
      final raw = event.data;
      if (raw == null || !raw.isA<JSString>()) return;
      final Object? msg;
      try {
        msg = jsonDecode((raw as JSString).toDart);
      } on FormatException {
        return;
      }
      if (msg is! Map || msg['channel'] != 'gh-twin') return;
      final id = msg['id'];
      switch (msg['type']) {
        case 'ready':
          _ready = true;
          _postWork();
          _startPolling();
          if (widget.commandCenter) _subscribeRealtime();
          unawaited(_refresh());
        case 'range':
          final nextRange = msg['range'];
          if (widget.commandCenter &&
              nextRange is String &&
              _validRanges.contains(nextRange)) {
            _range = nextRange;
            unawaited(_refresh());
          }
        case 'refresh':
          widget.onWorkRefresh?.call();
          if (widget.commandCenter && _realtimeChannel == null) {
            _subscribeRealtime();
          }
          unawaited(_refresh());
        case 'reconnect':
          if (widget.commandCenter) {
            _subscribeRealtime();
            unawaited(_refresh());
          }
        case 'case':
          if (id is String && _uuid.hasMatch(id)) {
            final onSelect = widget.onCaseSelected;
            if (onSelect != null) {
              onSelect(id);
            } else {
              context.push('/support-ticket/$id');
            }
          }
        case 'risk':
          if (id is String && _uuid.hasMatch(id)) {
            context.push('/support-case/$id');
          }
        case 'journey':
          if (id is String && _uuid.hasMatch(id)) {
            context.push('/support-monitoring?order=$id');
          }
        case 'order_detail':
          if (widget.commandCenter && id is String && _uuid.hasMatch(id)) {
            unawaited(_loadOrderDetail(id));
          }
        case 'search_orders':
          final q = msg['query'];
          if (widget.commandCenter && q is String && q.trim().length >= 2) {
            unawaited(_searchOrders(q.trim()));
          }
        case 'archives':
          context.push('/support-monitoring?view=archives');
      }
    }).toJS;
    web.window.addEventListener('message', _listener);
  }

  @override
  void didUpdateWidget(covariant TwinFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ready && widget.workData?.sameReadAs(oldWidget.workData) == false) {
      _postWork();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_refresh()),
    );
  }

  void _subscribeRealtime() {
    final client = Supabase.instance.client;
    if (_realtimeChannel != null) {
      unawaited(client.removeChannel(_realtimeChannel!));
      _realtimeChannel = null;
    }
    _post({'type': 'realtime', 'status': 'connecting'});
    final channel = client.channel(
      'cskh-command-center-${DateTime.now().millisecondsSinceEpoch}',
    );
    for (final table in _realtimeTables) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => _scheduleDebouncedRefresh(),
      );
    }
    channel.subscribe((status, [error]) {
      if (!mounted) return;
      final state = switch (status) {
        RealtimeSubscribeStatus.subscribed => 'connected',
        RealtimeSubscribeStatus.channelError ||
        RealtimeSubscribeStatus.timedOut ||
        RealtimeSubscribeStatus.closed => 'disconnected',
      };
      _post({'type': 'realtime', 'status': state});
    });
    _realtimeChannel = channel;
  }

  void _scheduleDebouncedRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) unawaited(_refresh());
    });
  }

  void _postWork() {
    final data = widget.workData;
    if (data != null) _post({'type': 'work', 'data': data.toJson()});
  }

  void _post(Map<String, dynamic> message) {
    if (!mounted) return;
    _frame?.contentWindow?.postMessage(
      jsonEncode({'channel': 'gh-twin', ...message}).toJS,
      _origin.toJS,
    );
  }

  Future<void> _loadOrderDetail(String orderId) async {
    try {
      final detail = await loadTwinOrderDetail(
        Supabase.instance.client,
        orderId,
      );
      if (!mounted) return;
      _post({'type': 'order_detail', 'id': orderId, 'data': detail});
    } catch (_) {
      if (!mounted) return;
      _post({'type': 'order_detail', 'id': orderId, 'error': true});
    }
  }

  Future<void> _searchOrders(String query) async {
    try {
      final items = await searchTwinOrders(Supabase.instance.client, query);
      if (!mounted) return;
      _post({'type': 'search_orders', 'query': query, 'items': items});
    } catch (_) {
      if (!mounted) return;
      _post({'type': 'search_orders', 'query': query, 'items': const []});
    }
  }

  Future<void> _refresh() async {
    if (_loading) {
      _pendingRefetch = true;
      return;
    }
    _loading = true;
    final requestedRange = _range;
    try {
      final client = Supabase.instance.client;
      if (widget.commandCenter) {
        final data = await client.rpc(
          'support_dashboard_snapshot',
          params: {'p_range': requestedRange},
        );
        _post({'type': 'snapshot', 'data': data});
      } else {
        final data = await client.rpc('support_digital_twin_snapshot');
        final mapSnapshot = widget.workData != null && data is Map
            ? {
                'at': data['at'],
                'orders': data['orders'],
                'cases': data['cases'],
              }
            : data;
        _post({'type': 'snapshot', 'data': mapSnapshot});
      }
    } on PostgrestException catch (error) {
      _post({'type': error.code == '42501' ? 'denied' : 'error'});
    } catch (_) {
      _post({'type': 'error'});
    } finally {
      _loading = false;
      if (_pendingRefetch && mounted) {
        _pendingRefetch = false;
        unawaited(_refresh());
      }
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _debounceTimer?.cancel();
    if (_realtimeChannel != null) {
      unawaited(Supabase.instance.client.removeChannel(_realtimeChannel!));
      _realtimeChannel = null;
    }
    web.window.removeEventListener('message', _listener);
    _frame = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targetPath = widget.commandCenter
        ? 'digital_twin/command_center.html'
        : widget.workData == null
        ? 'digital_twin/index.html'
        : 'digital_twin/work.html';
    final title = widget.commandCenter
        ? 'Trung tâm điều hành CSKH'
        : widget.workData == null
        ? 'Digital Twin · Giám sát vận hành'
        : 'Digital Twin · Toàn cảnh công việc';

    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (element) {
        final frame = element as web.HTMLIFrameElement;
        _frame = frame;
        frame
          ..title = title
          ..allow = 'fullscreen'
          ..src = Uri.parse(
            web.document.baseURI,
          ).resolve(targetPath).toString();
        frame.style
          ..width = '100%'
          ..height = '100%'
          ..border = '0';
      },
    );
  }
}
