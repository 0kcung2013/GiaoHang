import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/assistant_models.dart';

typedef AssistantFunctionInvoker =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

class AssistantServiceException implements Exception {
  const AssistantServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AssistantService {
  AssistantService({SupabaseClient? client, AssistantFunctionInvoker? invoker})
    : _invoker = invoker ?? _defaultInvoker(client);

  final AssistantFunctionInvoker _invoker;

  static AssistantFunctionInvoker _defaultInvoker(SupabaseClient? client) {
    final supabase = client ?? Supabase.instance.client;
    return (body) async {
      final response = await supabase.functions.invoke('assistant', body: body);
      if (response.status != 200 || response.data is! Map) {
        throw const AssistantServiceException('ASSISTANT_UNAVAILABLE');
      }
      return Map<String, dynamic>.from(response.data as Map);
    };
  }

  Future<AssistantReply> ask({
    required String message,
    List<Map<String, String>> history = const [],
    String? screenContext,
  }) async {
    final data = await _invoker({
      'action': 'chat',
      'message': message,
      'history': history,
      if (screenContext != null && screenContext.isNotEmpty)
        'screen_context': screenContext,
    });
    return AssistantReply.fromJson(data);
  }

  Future<AssistantHandoffResult> handoffToSupport({
    required String summary,
    String? orderId,
  }) async {
    final data = await _invoker({
      'action': 'handoff',
      'summary': summary,
      if (orderId != null && orderId.isNotEmpty) 'order_id': orderId,
    });
    final ticketId = data['ticket_id']?.toString() ?? '';
    if (ticketId.isEmpty) {
      throw const AssistantServiceException('HANDOFF_FAILED');
    }
    return AssistantHandoffResult(
      ticketId: ticketId,
      subject: data['subject']?.toString() ?? 'Yêu cầu hỗ trợ từ Trợ lý AI',
    );
  }
}
