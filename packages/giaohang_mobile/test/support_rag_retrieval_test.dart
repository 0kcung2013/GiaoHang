@TestOn('vm')
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/customer_support_rag_assistant.dart';
import '../../../tool/customer_support_rag_knowledge.dart';

void main() {
  test('retrieves the refund policy even with an unaccented question', () {
    expect(
      retrieveHelpTopics('Huy don tra truoc thi hoan tien o dau?').first.id,
      'customer-refund',
    );
    expect(retrieveHelpTopics('Thời tiết Đà Lạt thế nào?'), isEmpty);
  });

  test(
    'passes retrieved context and publishes only verified sources',
    () async {
      final reply = await answerCustomerQuestion(
        'Hủy đơn trả trước thì hoàn tiền ở đâu?',
        (messages) async {
          final prompt = jsonDecode(messages.last['content']!) as Map;
          expect((prompt['documents'] as List).first['id'], 'customer-refund');
          return {
            'answer': 'Phí đã thu được hoàn vào ví của đơn.',
            'source_ids': ['customer-refund'],
          };
        },
      );
      expect(reply['needsSupport'], isFalse);
      expect((reply['sources'] as List).single['id'], 'customer-refund');

      final unsupported = await answerCustomerQuestion(
        'Kiểm tra tiền COD ở đâu?',
        (_) async {
          return {
            'answer': 'Một câu trả lời thiếu nguồn.',
            'source_ids': ['invented'],
          };
        },
      );
      expect(unsupported['needsSupport'], isTrue);
      expect(unsupported['sources'], isEmpty);
    },
  );

  test('hands off an order lookup before calling the model', () async {
    final reply = await answerCustomerQuestion('GH-12567 đã hoàn tiền chưa?', (
      _,
    ) async {
      fail('Order-specific questions should go to support.');
    });
    expect(reply['needsSupport'], isTrue);
  });
}
