import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/mobile_app_role.dart';
import 'package:giaohang_mobile/features/help_center/data/support_rag_client.dart';
import 'package:giaohang_mobile/features/help_center/help_center_strings.dart';
import 'package:giaohang_mobile/features/help_center/screens/help_center_screen.dart';
import 'package:giaohang_mobile/features/help_center/screens/support_rag_screen.dart';

void main() {
  testWidgets(
    'opens the assistant from Customer Web help',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: HelpCenterScreen(role: MobileAppRole.customer)),
      );
      await tester.tap(find.text(HelpCenterStrings.assistant));
      await tester.pumpAndSettle();
      expect(find.byType(SupportRagScreen), findsOneWidget);
      expect(
        find.text(HelpCenterStrings.assistantPrompts.first),
        findsOneWidget,
      );
    },
    skip: !kIsWeb || !const bool.fromEnvironment('GIAOHANG_LOCAL_RAG'),
  );

  testWidgets('shows pending feedback, response and source at narrow width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final response = Completer<SupportRagReply>();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: SupportRagScreen(ask: (_) => response.future, onSupport: () {}),
      ),
    );
    await tester.tap(find.text(HelpCenterStrings.assistantPrompts.last));
    await tester.pump();
    expect(find.text(HelpCenterStrings.assistantLoading), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    response.complete(
      const SupportRagReply(
        answer: 'Xem số tiền COD trong chi tiết đơn.',
        needsSupport: false,
        sources: [
          SupportRagSource(
            title: 'Tiền COD',
            excerpt: 'Hướng dẫn kiểm tra COD.',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Xem số tiền COD trong chi tiết đơn.'), findsOneWidget);
    await tester.tap(find.text('Tiền COD'));
    await tester.pumpAndSettle();
    expect(find.text('Hướng dẫn kiểm tra COD.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('retries the same question and can hand off to CSKH', (
    tester,
  ) async {
    var attempts = 0;
    var handoffs = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SupportRagScreen(
          onSupport: () => handoffs++,
          ask: (question) async {
            expect(question, HelpCenterStrings.assistantPrompts.first);
            if (++attempts == 1) throw StateError('Temporary failure');
            return const SupportRagReply(
              answer: 'Chat với CSKH để kiểm tra.',
              needsSupport: true,
              sources: [],
            );
          },
        ),
      ),
    );
    await tester.tap(find.text(HelpCenterStrings.assistantPrompts.first));
    await tester.pumpAndSettle();
    expect(find.text(HelpCenterStrings.assistantUnavailable), findsOneWidget);
    await tester.tap(find.text(HelpCenterStrings.retry));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text(HelpCenterStrings.assistantPrompts.first), findsOneWidget);
    await tester.tap(find.text(HelpCenterStrings.chat));
    expect(handoffs, 1);
  });
}
