import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

const orderLabelBrowserCanPrint = true;

Uri? orderLabelBrowserScanBase() {
  final base = Uri.parse(web.document.baseURI);
  if (!const {'http', 'https'}.contains(base.scheme) ||
      base.host.isEmpty ||
      const {'localhost', '0.0.0.0', '::', '::1'}.contains(base.host) ||
      base.host.endsWith('.localhost') ||
      base.host.startsWith('127.')) {
    return null;
  }
  return base;
}

Future<void> printOrderLabelInBrowser(String document) async {
  final body = web.document.body;
  if (body == null) throw StateError('Print document is unavailable');
  final frame = web.HTMLIFrameElement()
    ..setAttribute('aria-hidden', 'true')
    ..tabIndex = -1
    ..style.cssText =
        'position:fixed;width:1px;height:1px;border:0;right:0;bottom:0;opacity:0'
    ..srcdoc = document.toJS;
  final loaded = Completer<void>();
  frame.addEventListener(
    'load',
    ((web.Event _) => loaded.complete()).toJS,
    web.AddEventListenerOptions(once: true),
  );
  body.appendChild(frame);
  try {
    await loaded.future.timeout(const Duration(seconds: 5));
    final target = frame.contentWindow;
    if (target == null) throw StateError('Print window is unavailable');
    target.addEventListener(
      'afterprint',
      ((web.Event _) => frame.remove()).toJS,
      web.AddEventListenerOptions(once: true),
    );
    target.print();
  } catch (_) {
    frame.remove();
    rethrow;
  }
}
