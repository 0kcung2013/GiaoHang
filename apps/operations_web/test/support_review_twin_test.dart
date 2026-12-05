import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:operations_web/features/support_reviews/support_review_repository.dart';
import 'package:operations_web/features/support_reviews/support_reviews_screen.dart';
import 'package:operations_web/features/support_reviews/twin/review_twin_data.dart';
import 'package:operations_web/features/support_reviews/twin/review_twin_models.dart';
import 'package:operations_web/features/support_reviews/twin/review_twin_scene.dart';
import 'package:operations_web/features/support_reviews/twin/review_twin_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/admin_test_fixtures.dart';

class _TwinRepository extends SupportReviewRepository {
  _TwinRepository()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient(
            (_) async => http.Response(
              '[]',
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
      );

  final calls = <ReviewRow>[];

  @override
  Future<ReviewPage> list(ReviewRow filters) async {
    calls.add(filters);
    final rating = filters['p_rating'] as int?;
    final scopes = {
      'active': rating == 1 ? 4 : 1,
      'new': rating == 1 ? 2 : 0,
      'closed': 1,
      'mine': 0,
      'appeals': 0,
    };
    final items = filters['p_scope'] == 'new'
        ? [
            for (var i = 0; i < 2; i++)
              {
                'review_id': 'review-$i',
                'rating': rating ?? 1,
                'tracking_code': 'GH-100$i',
                'state': 'new',
                'category': i == 0 ? 'late' : 'missing_goods',
                'created_at': '2026-11-20T02:30:00Z',
              },
          ]
        : <ReviewRow>[];
    return (items: items, total: items.length, scopes: scopes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAdminTestFonts);

  test('hologram projection hit-test finds floating crystal beacon', () {
    final projector = TwinProjector(
      size: const Size(900, 600),
      yaw: reviewTwinInitialYaw,
      zoom: 1,
      extent: reviewTwinOverviewExtent,
    );
    const node = TwinNode(
      id: 'star:1:new',
      kind: TwinNodeKind.beacon,
      x: 0,
      z: 0,
      color: Colors.red,
    );
    final items = projectNodes([node], projector);
    expect(
      items.single.contains(projector.project(0, node.elevation, 0)),
      isTrue,
    );
    expect(items.single.contains(const Offset(5, 5)), isFalse);
  });

  test(
    'detail hologram groups gems by category and lifts older cases higher',
    () {
      final model = buildReviewDetailModel(
        [
          {
            'review_id': 'a',
            'state': 'new',
            'category': 'late',
            'created_at': '2026-11-20T00:00:00Z',
          },
          {
            'review_id': 'b',
            'state': 'closed',
            'category': 'unknown-reason',
            'created_at': '2026-11-26T00:00:00Z',
          },
        ],
        rating: 1,
        now: DateTime.utc(2026, 11, 27),
      );
      final gems = model.nodes
          .where((n) => n.kind == TwinNodeKind.gem)
          .toList();
      final clusters = model.nodes.where((n) => n.kind == TwinNodeKind.cluster);
      expect(gems, hasLength(2));
      expect(clusters, hasLength(2));
      final waited = gems.firstWhere((n) => n.id == 'case:a');
      final recent = gems.firstWhere((n) => n.id == 'case:b');
      expect(waited.elevation, greaterThan(recent.elevation));
    },
  );

  testWidgets('tapping a 1-star crystal beacon drills into its star rating', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = (await tester.runAsync(() async => _TwinRepository()))!;
    addTearDown(repository.client.dispose);
    String? opened;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            height: 640,
            child: ReviewTwinView(
              repository: repository,
              onOpenCase: (id) => opened = id,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tổng quan đánh giá 1–3★'), findsOneWidget);
    expect(repository.calls.map((c) => c['p_rating']), [1, 2, 3]);

    final canvas = find.byKey(const Key('review-twin-canvas'));
    final projector = TwinProjector(
      size: tester.getSize(canvas),
      yaw: reviewTwinInitialYaw,
      zoom: 1,
      extent: reviewTwinOverviewExtent,
    );
    final (star1X, star1Z) = reviewTwinStarPosition(1);
    final local = projector.project(star1X, 1.1, star1Z);
    await tester.tapAt(tester.getTopLeft(canvas) + local);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('review-twin-back')), findsOneWidget);
    expect(repository.calls.last['p_rating'], 1);
    expect(repository.calls.last['p_scope'], 'new');
    expect(opened, isNull);

    final overview = buildReviewOverviewModel([
      for (final rating in [1, 2, 3])
        ReviewStarStats(
          rating: rating,
          fresh: 0,
          active: 0,
          closed: rating == 2 ? 1 : 0,
          appeals: 0,
        ),
    ]);
    final beacons = overview.nodes
        .where((n) => n.kind == TwinNodeKind.beacon)
        .toList();
    expect(beacons.map((b) => b.starCount), [1, 2, 3]);
    expect(beacons.map((b) => b.badge), ['★', '★★', '★★★']);
  });

  testWidgets('SupportReviewsScreen renders dark HUD hologram in 3D mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = (await tester.runAsync(() async => _TwinRepository()))!;
    addTearDown(repository.client.dispose);

    await tester.pumpWidget(
      MaterialApp(home: SupportReviewsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('TRUNG TÂM KIỂM DUYỆT ĐÁNH GIÁ XẤU'), findsOneWidget);
    expect(find.text('CHỌN KHỐI HỒ SƠ ĐỂ XỬ LÝ'), findsOneWidget);
    expect(find.text('CHÚ THÍCH TRẠNG THÁI'), findsOneWidget);
    expect(find.text('Tổng 1–3★'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
