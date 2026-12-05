import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'customer_support_rag_knowledge.dart';

const _handoff = {
  'answer': 'Bạn có thể chat với CSKH để được kiểm tra trường hợp này.',
  'sources': <Object>[],
  'needsSupport': true,
};

const _systemPrompt =
    '''Bạn là trợ lý hướng dẫn ứng dụng GiaoHang dành cho khách hàng.
Trả lời bằng tiếng Việt có dấu, tối đa 2 câu khoảng 50 từ, chỉ dùng nội dung trong documents.
Giữ các điều kiện và ngoại lệ trong nguồn. Bạn không tra cứu đơn, giao dịch hay thao tác trên hệ thống. Không suy đoán giá, thời hạn hoặc hứa kết quả.
Nếu người dùng muốn biết tình trạng của một đơn/giao dịch cụ thể hoặc tài liệu không đủ, trả về {"answer":"","source_ids":[]}.
Trả về đúng một JSON object có answer (văn bản, không Markdown) và source_ids (mảng ID nguồn thực sự sử dụng).''';

Future<Map<String, Object>> answerCustomerQuestion(
  String question,
  Future<Map<String, dynamic>> Function(List<Map<String, String>>) generate,
) async {
  final topics = retrieveHelpTopics(question);
  if (topics.isEmpty) return _handoff;

  final sources = {
    for (final topic in topics)
      topic.id: {
        'id': topic.id,
        'title': topic.question,
        'excerpt': topic.answer,
      },
  };
  final result = await generate([
    {'role': 'system', 'content': _systemPrompt},
    {
      'role': 'user',
      'content': jsonEncode({
        'question': question,
        'documents': sources.values.toList(),
      }),
    },
  ]);

  final answer = result['answer'];
  final ids = result['source_ids'];
  if (answer is! String ||
      answer.trim().isEmpty ||
      ids is! List ||
      ids.isEmpty ||
      ids.any((id) => !sources.containsKey(id))) {
    return _handoff;
  }
  return {
    'answer': answer.trim(),
    'sources': [for (final id in ids.toSet()) sources[id]!],
    'needsSupport': false,
  };
}

class LocalLanguageModel {
  LocalLanguageModel(this.client, this.endpoint, this.model);

  final HttpClient client;
  final Uri endpoint;
  final String model;

  Future<Map<String, dynamic>> generate(
    List<Map<String, String>> messages,
  ) async {
    final request = await client.postUrl(endpoint);
    request.headers.contentType = ContentType.json;
    request.write(
      jsonEncode({
        'model': model,
        'messages': messages,
        'temperature': 0.1,
        'max_tokens': 200,
        'chat_template_kwargs': {'enable_thinking': false},
        'response_format': {'type': 'json_object'},
      }),
    );
    HttpClientResponse response;
    try {
      response = await request.close().timeout(const Duration(seconds: 45));
    } on TimeoutException {
      request.abort();
      rethrow;
    }
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Model HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final choice = (decoded['choices'] as List).first as Map<String, dynamic>;
    final message = choice['message'] as Map<String, dynamic>;
    return jsonDecode(message['content'] as String) as Map<String, dynamic>;
  }
}
