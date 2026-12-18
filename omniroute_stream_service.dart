import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class OmniRouteStreamService {
  http.Client? _activeClient;

  Stream<String> streamCompletion({
    required String baseUrl,
    required String apiKey,
    required List<Map<String, String>> messages,
    String model = 'auto',
  }) async* {
    cancel();

    final cleanBaseUrl = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final endpoint = cleanBaseUrl.endsWith('/v1')
        ? '$cleanBaseUrl/chat/completions'
        : '$cleanBaseUrl/v1/chat/completions';

    final uri = Uri.parse(endpoint);
    final client = http.Client();
    _activeClient = client;

    try {
      final request = http.Request('POST', uri)
        ..headers.addAll({
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
          if (apiKey.trim().isNotEmpty)
            'Authorization': 'Bearer ${apiKey.trim()}',
        })
        ..body = jsonEncode({
          'model': model.trim().isEmpty ? 'auto' : model.trim(),
          'stream': true,
          'messages': messages,
        });

      final response = await client.send(request);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errorText = await response.stream.bytesToString();
        throw Exception('خطأ من الخادم (${response.statusCode}): $errorText');
      }

      String buffer = '';

      await for (final chunk in response.stream.transform(utf8.decoder)) {
        buffer += chunk;
        final parts = buffer.split('\n');
        buffer = parts.removeLast();

        for (final rawLine in parts) {
          final line = rawLine.trim();
          if (line.isEmpty || !line.startsWith('data:')) continue;

          final payload = line.substring(5).trim();
          if (payload == '[DONE]') {
            return;
          }

          try {
            final jsonMap = jsonDecode(payload) as Map<String, dynamic>;
            final choices = jsonMap['choices'] as List<dynamic>?;
            if (choices != null && choices.isNotEmpty) {
              final firstChoice = choices.first as Map<String, dynamic>;
              final delta = firstChoice['delta'] as Map<String, dynamic>?;
              final token = delta?['content'] as String?;
              if (token != null && token.isNotEmpty) {
                yield token;
              }
            }
          } catch (_) {}
        }
      }
    } finally {
      if (identical(_activeClient, client)) {
        _activeClient = null;
      }
      client.close();
    }
  }

  void cancel() {
    _activeClient?.close();
    _activeClient = null;
  }
}
