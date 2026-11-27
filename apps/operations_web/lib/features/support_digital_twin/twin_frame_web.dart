import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

import 'twin_work_data.dart';

class TwinFrame extends StatefulWidget {
  const TwinFrame({
    this.workData,
    this.onCaseSelected,
    this.onWorkRefresh,
    super.key,
  });

  final TwinWorkData? workData;
  final ValueChanged<String>? onCaseSelected;
  final VoidCallback? onWorkRefresh;

  @override
  State<TwinFrame> createState() => _TwinFrameState();
}

class _TwinFrameState extends State<TwinFrame> {
  web.HTMLIFrameElement? _frame;
  late final JSFunction _listener;
  Timer? _timer;
  bool _loading = false;
  bool _ready = false;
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
          _timer?.cancel();
          _timer = Timer.periodic(
            const Duration(seconds: 30),
            (_) => _refresh(),
          );
          unawaited(_refresh());
        case 'refresh':
          widget.onWorkRefresh?.call();
          unawaited(_refresh());
        case 'case':
          if (id is String && _uuid.hasMatch(id)) {
            final onSelect = widget.onCaseSelected;
            if (onSelect != null) {
              onSelect(id);
            } else {
              context.push('/support-ticket/$id');
            }
          }
        case 'journey':
          if (id is String && _uuid.hasMatch(id)) {
            context.push('/support-monitoring?order=$id');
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

  Future<void> _refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final data = await Supabase.instance.client.rpc(
        'support_digital_twin_snapshot',
      );
      final mapSnapshot = widget.workData != null && data is Map
          ? {'at': data['at'], 'orders': data['orders'], 'cases': data['cases']}
          : data;
      _post({'type': 'snapshot', 'data': mapSnapshot});
    } on PostgrestException catch (error) {
      _post({'type': error.code == '42501' ? 'denied' : 'error'});
    } catch (_) {
      _post({'type': 'error'});
    } finally {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    web.window.removeEventListener('message', _listener);
    _frame = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
    tagName: 'iframe',
    onElementCreated: (element) {
      final frame = element as web.HTMLIFrameElement;
      _frame = frame;
      frame
        ..title = widget.workData == null
            ? 'Digital Twin · Giám sát vận hành'
            : 'Digital Twin · Toàn cảnh công việc'
        ..src = Uri.parse(web.document.baseURI)
            .resolve(
              widget.workData == null
                  ? 'digital_twin/index.html'
                  : 'digital_twin/work.html',
            )
            .toString();
      frame.style
        ..width = '100%'
        ..height = '100%'
        ..border = '0';
    },
  );
}
