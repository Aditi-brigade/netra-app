import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const NetraApp());
}

class NetraApp extends StatefulWidget {
  const NetraApp({super.key});

  @override
  State<NetraApp> createState() => _NetraAppState();
}

class _NetraAppState extends State<NetraApp> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _text = '';
  FlutterTts _flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initTTS();
    _startListeningSafe(); // start listening safely
  }

  void _initTTS() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
  }

  void _startListeningSafe() async {
    if (_isListening) return; // prevent double start

    bool available = await _speech.initialize(
      onStatus: (status) async {
        if (status == "done" || status == "notListening") {
          _isListening = false;
          await Future.delayed(const Duration(milliseconds: 200));
          _startListeningSafe(); // restart safely
        }
      },
      onError: (error) async {
        print("Speech error: $error");
        _isListening = false;
        await Future.delayed(const Duration(milliseconds: 500));
        _startListeningSafe(); // restart safely
      },
    );

    if (available) {
      _speech.listen(
        listenMode: stt.ListenMode.dictation,
        onResult: (result) {
          _text = result.recognizedWords;
          print("Detected: $_text");

          if (_text.toLowerCase().contains("hello")) {
            String prompt = _text.toLowerCase().replaceAll("hello", "").trim();
            if (prompt.isNotEmpty) sendToGemini(prompt);
          }
        },
      );
      setState(() => _isListening = true);
    } else {
      print("Speech recognition not available");
    }
  }

  Future<void> sendToGemini(String prompt) async {
    var url = Uri.parse(
      "https://generativelanguage.googleapis.com/v1beta2/models/text-bison-001:generateMessage?key=AIzaSyDO7ztvZlB2sMKMjRb_K7Rj_4vn8k2TrKA",
    );

    var body = jsonEncode({"prompt": {"text": prompt}});

    try {
      var response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        String reply = data['candidates'][0]['content'];
        speak(reply);
      } else {
        print("Error from Gemini API: ${response.body}");
      }
    } catch (e) {
      print("Request error: $e");
    }
  }

  void speak(String text) async {
    await _flutterTts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Hello is listening...',
                style: TextStyle(fontSize: 24, color: Colors.white),
              ),
              const SizedBox(height: 20),
              Text(
                'Detected: $_text',
                style: const TextStyle(fontSize: 18, color: Colors.greenAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}