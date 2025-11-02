import 'dart:convert';
import 'package:http/http.dart' as http;

Future<String> callGeminiAPI(String prompt, String apiKey, String model) async {
  if (apiKey.isEmpty) {
    return 'Please set your Gemini API key in settings.';
  }

  final url = 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';

  try {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['candidates'][0]['content']['parts'][0]['text'];
    } else {
      return 'Error: ${response.statusCode} - ${response.body}';
    }
  } catch (e) {
    return 'Error calling Gemini API: $e';
  }
}
