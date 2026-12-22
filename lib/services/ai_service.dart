import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  static const String _workerUrl =
      'https://migraine-mate-ai.2502345.workers.dev';

  Future<String> ask(String question) async {
    try {
      final response = await http
          .post(
            Uri.parse(_workerUrl),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'question': question,
            }),
          )
          .timeout(const Duration(seconds: 45));

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200) {
        throw Exception(
          data['error']?.toString() ?? 'AI request failed.',
        );
      }

      return (data['answer'] ?? 'No response received.').toString();
    } catch (e) {
      throw Exception('Unable to connect to MigraineMate AI: $e');
    }
  }
}
