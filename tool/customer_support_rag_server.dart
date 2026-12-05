import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../packages/giaohang_mobile/lib/features/help_center/help_center_strings.dart';
import 'customer_support_rag_assistant.dart';

const _port = 8794;
const _origins = {'http://localhost:8075', 'http://127.0.0.1:8075'};
const _maxQuestionLength = 500;
final _demoReplies = <String, Map<String, Object>>{};

Future<void> main() async {
  final modelPort = int.parse(
    Platform.environment['GIAOHANG_RAG_MODEL_PORT'] ?? '8795',
  );
  final model = LocalLanguageModel(
    HttpClient()..connectionTimeout = const Duration(seconds: 3),
    Uri.http('127.0.0.1:$modelPort', '/v1/chat/completions'),
    Platform.environment['GIAOHANG_RAG_MODEL'] ?? 'giaohang-rag',
  );
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
  server.idleTimeout = const Duration(seconds: 60);
  stdout.writeln('GiaoHang RAG: http://127.0.0.1:$_port');
  await for (final request in server) {
    unawaited(_handle(request, model));
  }
}

Future<void> _handle(HttpRequest request, LocalLanguageModel model) async {
  final response = request.response;
  final origin = request.headers.value('origin');
  response.headers.set('cache-control', 'no-store');
  response.headers.set('vary', 'Origin');

  try {
    if (origin != null && !_origins.contains(origin)) {
      return _json(response, HttpStatus.forbidden, {
        'error': 'origin_forbidden',
      });
    }
    if (origin != null) {
      response.headers.set('access-control-allow-origin', origin);
    }
    if (request.uri.path == '/health' && request.method == 'GET') {
      return _json(response, HttpStatus.ok, {'status': 'ok'});
    }
    if (request.uri.path != '/ask') {
      return _json(response, HttpStatus.notFound, {'error': 'not_found'});
    }
    if (request.method == 'OPTIONS') {
      response.headers.set('access-control-allow-methods', 'POST');
      response.headers.set('access-control-allow-headers', 'Content-Type');
      response.statusCode = HttpStatus.noContent;
      return;
    }
    if (request.method != 'POST' ||
        request.headers.contentType?.mimeType != 'application/json') {
      return _json(response, HttpStatus.unsupportedMediaType, {
        'error': 'json_required',
      });
    }

    final question = await _readQuestion(request);
    if (question == null) {
      return _json(response, HttpStatus.badRequest, {
        'error': 'invalid_question',
      });
    }
    final answer =
        _demoReplies[question] ??
        await answerCustomerQuestion(question, model.generate);
    if (HelpCenterStrings.assistantPrompts.contains(question) &&
        answer['needsSupport'] == false) {
      _demoReplies[question] = answer;
    }
    _json(response, HttpStatus.ok, answer);
  } catch (error) {
    stderr.writeln('GiaoHang RAG request failed (${error.runtimeType}).');
    _json(response, HttpStatus.serviceUnavailable, {
      'error': 'assistant_unavailable',
    });
  } finally {
    await response.close();
  }
}

Future<String?> _readQuestion(HttpRequest request) async {
  final bytes = <int>[];
  await for (final chunk in request.timeout(const Duration(seconds: 5))) {
    if (bytes.length + chunk.length > 4096) return null;
    bytes.addAll(chunk);
  }
  try {
    final data = jsonDecode(utf8.decode(bytes));
    final question = data is Map ? data['question'] : null;
    if (question is String &&
        question.trim().isNotEmpty &&
        question.length <= _maxQuestionLength) {
      return question.trim();
    }
  } on FormatException {
    return null;
  }
  return null;
}

void _json(HttpResponse response, int status, Map<String, Object> body) {
  response.statusCode = status;
  response.headers.contentType = ContentType.json;
  response.write(jsonEncode(body));
}
