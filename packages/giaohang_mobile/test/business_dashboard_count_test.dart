import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/features/customer/business/business_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'today count uses exact HEAD count across pages and Vietnamese day boundaries',
    () async {
      var requests = 0;
      final client = SupabaseClient(
        'https://example.invalid',
        'test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          requests++;
          expect(request.method, 'HEAD');
          expect(request.url.path, '/rest/v1/orders');
          expect(request.headers['Prefer'], contains('count=exact'));
          expect(request.url.queryParameters['business_owner_id'], 'eq.owner');
          expect(request.url.queryParametersAll['created_at'], [
            'gte.2026-11-20T17:00:00.000Z',
            'lt.2026-11-21T17:00:00.000Z',
          ]);
          return http.Response(
            '',
            200,
            request: request,
            headers: {'content-range': '*/137'},
          );
        }),
      );
      addTearDown(client.dispose);
      final result = await BusinessRepository(client).orderCount(
        ownerId: 'owner',
        start: businessReportBoundary(DateTime(2026, 11, 21)),
        end: businessReportBoundary(DateTime(2026, 11, 22)),
      );
      expect(result, 137);
      expect(requests, 1);
    },
  );
}
