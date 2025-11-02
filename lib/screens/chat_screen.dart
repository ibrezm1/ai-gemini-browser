import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../models/chat_message.dart';
import '../utils/gemini_api.dart';

class ChatScreen extends StatefulWidget {
  final String selectedText;
  final String pageContext;
  final String apiKey;
  final String selectedModel;

  const ChatScreen({
    Key? key,
    required this.selectedText,
    required this.pageContext,
    required this.apiKey,
    required this.selectedModel,
  }) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _chatMessages = [];
  final TextEditingController _chatController = TextEditingController();
  bool _isSendingMessage = false;

  Future<void> _sendChatMessage(String message) async {
    if (message.trim().isEmpty) return;

    setState(() {
      _chatMessages.add(ChatMessage(text: message, isUser: true));
      _isSendingMessage = true;
    });

    _chatController.clear();

    final prompt = '''You are a helpful assistant discussing content from a web page.

Selected text: "${widget.selectedText}"
Page context: ${widget.pageContext}

Previous conversation:
${_chatMessages.where((m) => !m.isUser).take(5).map((m) => 'Assistant: ${m.text}').join('\n')}

User question: $message

Please provide a helpful and contextual response.''';

    final response = await callGeminiAPI(prompt, widget.apiKey, widget.selectedModel);

    setState(() {
      _chatMessages.add(ChatMessage(text: response, isUser: false));
      _isSendingMessage = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat with Gemini'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _chatMessages.length,
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final message = _chatMessages[index];
                return Align(
                  alignment: message.isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: message.isUser
                          ? Colors.blue.shade600
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: message.isUser
                        ? Text(
                      message.text,
                      style: const TextStyle(color: Colors.white),
                    )
                        : MarkdownBody(data: message.text),
                  ),
                );
              },
            ),
          ),
          if (_isSendingMessage)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatController,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: _sendChatMessage,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () =>
                      _sendChatMessage(_chatController.text),
                  tooltip: 'Send',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
