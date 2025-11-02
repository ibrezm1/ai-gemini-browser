import 'package:aiassistedbrowser/screens/chat_screen.dart';
import 'package:aiassistedbrowser/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/gemini_api.dart';

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({Key? key}) : super(key: key);

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  late WebViewController _webViewController;
  final TextEditingController _urlController = TextEditingController(text: 'https://flutter.dev');

  String _apiKey = '';
  String _selectedModel = 'gemini-1.5-flash';

  String _selectedText = '';
  String _pageContext = '';
  bool _isAnalysisPanelVisible = false;
  bool _isAnalyzing = false;
  String _analysisResult = '';
  bool _showSelectionMenu = false;
  bool _isAddressBarVisible = false; // Address bar hidden by default

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _initializeWebView();
  }

  void _initializeWebView() {
    final WebViewController controller = WebViewController();
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            _extractPageContext();
            _injectSelectionScript();
          },
        ),
      )
      ..addJavaScriptChannel(
        'TextSelection',
        onMessageReceived: (JavaScriptMessage message) {
          final text = message.message;
          if (text.isNotEmpty) {
            setState(() {
              _selectedText = text;
              _showSelectionMenu = true;
            });
          }
        },
      )
      ..loadRequest(Uri.parse(_urlController.text));
    _webViewController = controller;
  }

  Future<void> _injectSelectionScript() async {
    const script = '''
      document.addEventListener('mouseup', function() {
        const selectedText = window.getSelection().toString().trim();
        if (selectedText.length > 0) {
          TextSelection.postMessage(selectedText);
        }
      });
      
      document.addEventListener('touchend', function() {
        setTimeout(function() {
          const selectedText = window.getSelection().toString().trim();
          if (selectedText.length > 0) {
            TextSelection.postMessage(selectedText);
          }
        }, 100);
      });
    ''';

    try {
      await _webViewController.runJavaScript(script);
    } catch (e) {
      print('Error injecting selection script: $e');
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _apiKey = prefs.getString('gemini_api_key') ?? '';
      _selectedModel = prefs.getString('selected_model') ?? 'gemini-1.5-flash';
    });
  }

  Future<void> _extractPageContext() async {
    try {
      final title = await _webViewController.getTitle();
      final url = await _webViewController.currentUrl();
      setState(() {
        _pageContext = 'Page: $title\nURL: $url';
      });
    } catch (e) {
      print('Error extracting page context: $e');
    }
  }

  Future<void> _analyzeText() async {
    if (_selectedText.isEmpty) return;

    setState(() {
      _isAnalyzing = true;
      _analysisResult = 'Analyzing...';
      _isAnalysisPanelVisible = true;
      _showSelectionMenu = false;
    });

    final prompt = '''Analyze the following text in detail:
    
Text: "$_selectedText"

Context: $_pageContext

Please provide:
1. Definition/Meaning
2. Etymology (if applicable)
3. Usage in context
4. Related concepts or terms
5. Any relevant additional information

Keep the response concise but informative.''';

    final result = await callGeminiAPI(prompt, _apiKey, _selectedModel);

    setState(() {
      _analysisResult = result.text;
      _isAnalyzing = false;
    });
  }

  void _openChat() {
    final initialResponse = _isAnalysisPanelVisible ? _analysisResult : '';
    setState(() {
      _showSelectionMenu = false;
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          selectedText: _selectedText,
          pageContext: _pageContext,
          apiKey: _apiKey,
          selectedModel: _selectedModel,
          initialResponse: initialResponse,
        ),
      ),
    );
  }

  Future<void> _copySelectedText() async {
    await Clipboard.setData(ClipboardData(text: _selectedText));
    setState(() {
      _showSelectionMenu = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Text copied to clipboard'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey.shade900 : null,
      appBar: AppBar(
        title: const Text('Gemini Browser'),
        backgroundColor: isDark ? Colors.grey.shade900 : Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isAddressBarVisible ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
            onPressed: () {
              setState(() {
                _isAddressBarVisible = !_isAddressBarVisible;
              });
            },
            tooltip: _isAddressBarVisible ? 'Hide Address Bar' : 'Show Address Bar',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              ).then((_) => _loadSettings());
            },
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // URL Bar with Animation
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: _isAddressBarVisible ? null : 0,
                curve: Curves.easeInOut,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: _isAddressBarVisible ? 1.0 : 0.0,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _urlController,
                            decoration: const InputDecoration(
                              hintText: 'Enter URL',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.language),
                            ),
                            onSubmitted: (value) {
                              if (!value.startsWith('http')) {
                                value = 'https://$value';
                              }
                              _webViewController.loadRequest(Uri.parse(value));
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.search),
                          label: const Text('Go'),
                          onPressed: () {
                            String url = _urlController.text;
                            if (!url.startsWith('http')) {
                              url = 'https://$url';
                            }
                            _webViewController.loadRequest(Uri.parse(url));
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // WebView
              Expanded(
                child: WebViewWidget(
                  controller: _webViewController,
                ),
              ),
              // Analysis Panel
              if (_isAnalysisPanelVisible)
                Container(
                  height: 250,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade900 : Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        color: isDark ? Colors.blue.shade900 : Colors.blue.shade700,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.analytics, color: Colors.white),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Analysis: "$_selectedText"',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chat, color: Colors.white),
                              onPressed: _openChat,
                              tooltip: 'Open Chat',
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () {
                                setState(() {
                                  _isAnalysisPanelVisible = false;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _isAnalyzing
                            ? const Center(child: CircularProgressIndicator())
                            : SingleChildScrollView(
                                padding: const EdgeInsets.all(16),
                                child: MarkdownBody(
                                  data: _analysisResult,
                                  styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                                    p: Theme.of(context).textTheme.bodyMedium!.copyWith(color: isDark ? Colors.white : Colors.black),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          // Floating Action Button for Text Selection Menu
          if (_showSelectionMenu && _selectedText.isNotEmpty)
            Positioned(
              bottom: _isAnalysisPanelVisible ? 270 : 20,
              right: 20,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(12),
                color: isDark ? Colors.grey.shade800 : Colors.white,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.content_copy),
                        onPressed: _copySelectedText,
                        tooltip: 'Copy',
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      const Divider(height: 1),
                      IconButton(
                        icon: const Icon(Icons.analytics),
                        onPressed: _analyzeText,
                        tooltip: 'Analyze',
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      const Divider(height: 1),
                      IconButton(
                        icon: const Icon(Icons.chat),
                        onPressed: _openChat,
                        tooltip: 'Chat',
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      const Divider(height: 1),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () {
                          setState(() {
                            _showSelectionMenu = false;
                          });
                        },
                        tooltip: 'Close',
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
