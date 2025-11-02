import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/chat_message.dart';

Future<ChatMessage> callGeminiAPI(String prompt, String apiKey, String model) async {
  if (apiKey.isEmpty) {
    return ChatMessage(text: 'Please set your Gemini API key in settings.', isUser: false);
  }

  final url = 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';

  final generationConfig = {
    'temperature': 0.9,
    'topK': 1,
    'topP': 1,
    'maxOutputTokens': 4048,
    'response_mime_type': 'application/json',
    'response_schema': {
      'type': 'OBJECT',
      'properties': {
        'response': {
          'type': 'STRING',
          'description': 'The main answer to the user\'s prompt. in markdown format'
        },
        'suggestedQuestions': {
          'type': 'ARRAY',
          'description': 'Three suggested follow-up questions the user could ask.',
          'items': {'type': 'STRING'}
        }
      },
      'required': ['response', 'suggestedQuestions']
    }
  };

  final safetySettings = [
    {'category': 'HARM_CATEGORY_HARASSMENT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
    {'category': 'HARM_CATEGORY_HATE_SPEECH', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
    {'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
    {'category': 'HARM_CATEGORY_DANGEROUS_CONTENT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
  ];

  // With a schema, the prompt can be more direct.
  final fullPrompt = '''$prompt

Provide a response and also suggest 3 follow-up questions.''';

  final requestBody = {
    'contents': [
      {
        'parts': [
          {'text': fullPrompt}
        ]
      }
    ],
    'generationConfig': generationConfig,
    'safetySettings': safetySettings,
  };

  try {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final modelResponseText = data['candidates'][0]['content']['parts'][0]['text'];
      final modelResponseJson = jsonDecode(modelResponseText);

      final mainResponse = modelResponseJson['response'] as String;
      final suggestedQuestions = (modelResponseJson['suggestedQuestions'] as List<dynamic>)
          .map((q) => q as String)
          .toList();

      return ChatMessage(
        text: mainResponse,
        isUser: false,
        suggestedQuestions: suggestedQuestions,
      );
    } else {
      // The body might contain a more detailed error message from the API.
      return ChatMessage(text: 'Error: ${response.statusCode} - ${response.body}', isUser: false);
    }
  } catch (e) {
    return ChatMessage(text: 'Error calling Gemini API: $e', isUser: false);
  }
}
