import 'package:supabase_flutter/supabase_flutter.dart';

typedef ReviewRow = Map<String, dynamic>;
typedef ReviewPage = ({
  List<ReviewRow> items,
  int total,
  Map<String, int> scopes,
});

class SupportReviewRepository {
  SupportReviewRepository(this.client);

  final SupabaseClient client;

  Future<ReviewPage> list(ReviewRow filters) async {
    final result =
        await client.rpc('list_support_review_cases', params: filters) as Map;
    return (
      items: reviewRows(result['items']),
      total: result['total'] as int,
      scopes: Map<String, int>.from(result['scopes'] as Map),
    );
  }

  Future<ReviewRow?> fetch(String id) async {
    final result = await client.rpc(
      'get_support_review_case',
      params: {'p_review': id},
    );
    return result == null ? null : ReviewRow.from(result as Map);
  }

  Future<void> update(
    ReviewRow item,
    String action, [
    ReviewRow values = const {},
  ]) async {
    await client.rpc(
      'update_support_review_case',
      params: {
        'p_review': item['review_id'],
        'p_version': item['review_version'],
        'p_action': action,
        ...values,
      },
    );
  }
}

List<ReviewRow> reviewRows(Object? value) => [
  for (final row in (value as List? ?? const [])) ReviewRow.from(row as Map),
];
