import 'package:flutter/material.dart';
import 'screens/chat_screen.dart';

void main() {
  runApp(const OmniRouteChatApp());
}

class OmniRouteChatApp extends StatelessWidget {
  const OmniRouteChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OmniRoute Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}
