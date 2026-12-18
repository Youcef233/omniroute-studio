import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_message.dart';
import '../services/omniroute_stream_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final OmniRouteStreamService _streamService = OmniRouteStreamService();

  final List<ChatMessage> _messages = [];
  StreamSubscription<String>? _subscription;

  String _baseUrl = 'http://192.168.1.50:4000/v1';
  String _apiKey = '';
  String _model = 'auto';
  bool _isStreaming = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _baseUrl = prefs.getString('omniroute_base_url') ?? _baseUrl;
      _apiKey = prefs.getString('omniroute_api_key') ?? '';
      _model = prefs.getString('omniroute_model') ?? 'auto';
    });
  }

  Future<void> _saveSettings(String baseUrl, String apiKey, String model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('omniroute_base_url', baseUrl);
    await prefs.setString('omniroute_api_key', apiKey);
    await prefs.setString('omniroute_model', model);

    if (!mounted) return;
    setState(() {
      _baseUrl = baseUrl;
      _apiKey = apiKey;
      _model = model;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isStreaming) return;

    _inputController.clear();
    final assistantId = DateTime.now().microsecondsSinceEpoch.toString();

    setState(() {
      _messages.add(ChatMessage(id: 'u_$assistantId', role: MessageRole.user, content: text));
      _messages.add(ChatMessage(id: 'a_$assistantId', role: MessageRole.assistant, content: '', isStreaming: true));
      _isStreaming = true;
    });

    _scrollToBottom();

    final assistantMsg = _messages.last;
    final history = _messages
        .where((m) => m.id != assistantMsg.id && m.content.isNotEmpty)
        .map((m) => {'role': m.role == MessageRole.user ? 'user' : 'assistant', 'content': m.content})
        .toList();

    _subscription = _streamService
        .streamCompletion(baseUrl: _baseUrl, apiKey: _apiKey, messages: history, model: _model)
        .listen(
      (token) {
        if (!mounted) return;
        setState(() => assistantMsg.content += token);
        _scrollToBottom();
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          assistantMsg.content = assistantMsg.content.isEmpty
              ? 'تعذّر إكمال الطلب:\n$error'
              : '${assistantMsg.content}\n\n[توقف بسبب خطأ: $error]';
          assistantMsg.isStreaming = false;
          _isStreaming = false;
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() {
          assistantMsg.isStreaming = false;
          _isStreaming = false;
        });
      },
      cancelOnError: true,
    );
  }

  void _stopStreaming() {
    _subscription?.cancel();
    _subscription = null;
    _streamService.cancel();

    setState(() {
      _isStreaming = false;
      if (_messages.isNotEmpty && _messages.last.role == MessageRole.assistant) {
        _messages.last.isStreaming = false;
      }
    });
  }

  Future<void> _openSettingsDialog() async {
    final urlCtrl = TextEditingController(text: _baseUrl);
    final keyCtrl = TextEditingController(text: _apiKey);
    final modelCtrl = TextEditingController(text: _model);

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('إعدادات OmniRoute'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الخادم (Base URL)', hintText: 'http://192.168.1.50:4000/v1'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'اسم النموذج أو المسار (Model)', hintText: 'auto'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: keyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'مفتاح الوصول (API Key - اختياري)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                await _saveSettings(urlCtrl.text, keyCtrl.text, modelCtrl.text);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );

    urlCtrl.dispose();
    keyCtrl.dispose();
    modelCtrl.dispose();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _streamService.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('OmniRoute Chat'),
          actions: [
            IconButton(
              tooltip: 'مسح المحادثة',
              onPressed: _isStreaming ? null : () => setState(() => _messages.clear()),
              icon: const Icon(Icons.delete_outline),
            ),
            IconButton(
              tooltip: 'الإعدادات',
              onPressed: _isStreaming ? null : _openSettingsDialog,
              icon: const Icon(Icons.settings),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? const Center(child: Text('ابدأ محادثتك الآن مع نماذجك عبر OmniRoute', style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        final isUser = msg.role == MessageRole.user;

                        return Align(
                          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(12),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              msg.content.isEmpty && msg.isStreaming ? 'جاري التفكير...' : msg.content,
                              style: TextStyle(
                                color: isUser
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالتك هنا...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_isStreaming)
                      IconButton.filledTonal(
                        tooltip: 'إيقاف التوليد',
                        onPressed: _stopStreaming,
                        icon: const Icon(Icons.stop),
                      )
                    else
                      IconButton.filled(
                        tooltip: 'إرسال',
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
