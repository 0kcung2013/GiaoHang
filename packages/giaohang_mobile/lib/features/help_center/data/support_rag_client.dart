import 'dart:convert';

import 'package:http/http.dart' as http;

class SupportRagSource {
  const SupportRagSource({required this.title, required this.excerpt});

  final String title;
  final String excerpt;
}

class SupportRagReply {
  const SupportRagReply({
    required this.answer,
    required this.sources,
    required this.needsSupport,
  });

  final String answer;
  final List<SupportRagSource> sources;
  final bool needsSupport;
}

class SupportRagClient {
  const SupportRagClient(this._client);

  final http.Client _client;

  Future<SupportRagReply> ask(String question) async {
    final response = await _client
        .post(
          Uri.http('127.0.0.1:8794', '/ask'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'question': question}),
        )
        .timeout(const Duration(seconds: 52));
    if (response.statusCode != 200) {
      throw const FormatException('Assistant unavailable');
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final sources = (data['sources'] as List).cast<Map<String, dynamic>>();
    return SupportRagReply(
      answer: data['answer'] as String,
      needsSupport: data['needsSupport'] as bool,
      sources: [
        for (final item in sources)
          SupportRagSource(
            title: item['title'] as String,
            excerpt: item['excerpt'] as String,
          ),
      ],
    );
  }
}
