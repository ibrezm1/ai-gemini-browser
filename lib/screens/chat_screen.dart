import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../models/chat_message.dart';
import '../utils/gemini_api.dart';

class ChatScreen extends StatefulWidget {
  final String selectedText;
  final String pageContext;
  final String apiKey;
  final String selectedModel;
  final String? initialResponse;

  const ChatScreen({
    Key? key,
    required this.selectedText,
    required this.pageContext,
    required this.apiKey,
    required this.selectedModel,
    this.initialResponse,
  }) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _chatMessages = [];
  final TextEditingController _chatController = TextEditingController();
  bool _isSendingMessage = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialResponse != null && widget.initialResponse!.isNotEmpty) {
      _chatMessages.add(ChatMessage(text: widget.initialResponse!, isUser: false));
    }
  }

  Future<void> _sendChatMessage(String message) async {
    if (message.trim().isEmpty) return;

    setState(() {
      _chatMessages.add(ChatMessage(text: message, isUser: true));
      _isSendingMessage = true;
    });

    _chatController.clear();

    final prompt = '''You are a helpful assistant a web page's content.

Selected text: "${widget.selectedText}"\nPage context: ${widget.pageContext}

Previous conversation:
${_chatMessages.where((m) => !m.isUser).take(5).map((m) => 'Assistant: ${m.text}').join('\n')}

User question: $message

Please provide a helpful and contextual response.''';

    final response = await callGeminiAPI(prompt, widget.apiKey, widget.selectedModel);

    setState(() {
      _chatMessages.add(response);
      _isSendingMessage = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final lastMessage = _chatMessages.isNotEmpty ? _chatMessages.last : null;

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
                          ? (isDarkMode ? Colors.blue.shade900 : Colors.blue.shade600)
                          : (isDarkMode ? Colors.grey.shade800 : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: message.isUser
                        ? Text(
                            message.text,
                            style: const TextStyle(color: Colors.white),
                          )
                        : MarkdownBody(
                            data: message.text,
                            styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                                p: theme.textTheme.bodyMedium?.copyWith(
                                    color: isDarkMode ? Colors.white : Colors.black))),
                  ),
                );
              },
            ),
          ),
          if (lastMessage != null &&
              !lastMessage.isUser &&
              lastMessage.suggestedQuestions != null &&
              lastMessage.suggestedQuestions!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Wrap(
                spacing: 8.0,
                runSpacing: 4.0,
                children: lastMessage.suggestedQuestions!.map((question) {
                  return ActionChip(
                    label: Text(question),
                    onPressed: () => _sendChatMessage(question),
                  );
                }).toList(),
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
