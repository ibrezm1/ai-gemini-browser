class ChatMessage {
  final String text;
  final bool isUser;
  final List<String>? suggestedQuestions;

  ChatMessage({
    required this.text, 
    required this.isUser,
    this.suggestedQuestions,
  });
}
