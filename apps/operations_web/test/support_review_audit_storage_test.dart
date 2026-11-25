import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/risk_reports/widgets/support_risk_workspace.dart';
import 'package:operations_web/features/support_reviews/review_case_panels.dart';

import 'helpers/admin_test_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAdminTestFonts);

  testWidgets('audit reason renders inside a keyed scroll view', (
    tester,
  ) async {
    const title = 'Bằng chứng và lịch sử';
    const reason = 'Đã đối chiếu mốc và bằng chứng bàn giao.';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            key: const PageStorageKey('review-detail'),
            children: const [
              SupportRiskDetailsSection(
                title: title,
                icon: Icons.fact_check_outlined,
                child: ReviewCaseEvent({
                  'action': 'conclude',
                  'actor_name': 'Chăm sóc khách hàng',
                  'created_at': '2026-11-25T05:47:00Z',
                  'detail': {
                    'reason': reason,
                    'from_state': 'investigating',
                    'to_state': 'closed',
                    'to_points': 2,
                  },
                }),
              ),
            ],
          ),
        ),
      ),
    );

    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.widgetWithText(SelectableText, reason), findsOneWidget);
      expect(find.text('Điểm: — → 2'), findsOneWidget);
      expect(find.text('Đang xác minh → Đã kết luận'), findsOneWidget);

      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text(reason), findsNothing);
    }
  });
}
