import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/router.dart';

void main() {
  test('support defaults to the work queue and keeps the risk route', () {
    expect(createOperationsRouter, isNotNull);
    final source = File('lib/router.dart').readAsStringSync();

    expect(
      source,
      contains("role == 'admin' ? '/admin-home' : '/support-home'"),
    );
    expect(source, contains("return '/support-home';"));
    expect(source, contains("path: '/support-risk'"));
    expect(source, contains("path: '/support-orders'"));
  });
}
