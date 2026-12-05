import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/router.dart';

void main() {
  test('support defaults to overview and keeps monitoring, work, risk and order routes', () {
    expect(createOperationsRouter, isNotNull);
    final source = File('lib/router.dart').readAsStringSync();

    expect(
      source,
      contains("role == 'admin' ? '/admin-home' : '/support-overview'"),
    );
    expect(source, contains("return '/support-overview';"));
    expect(source, contains("path: '/support-overview'"));
    expect(source, contains("path: '/support-home'"));
    expect(source, contains("path: '/support-monitoring'"));
    expect(source, contains("path: '/support-risk'"));
    expect(source, contains("path: '/support-orders'"));
  });
}
