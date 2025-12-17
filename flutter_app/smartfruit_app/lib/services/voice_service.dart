import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class VoiceService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _isListening = false;
  bool _isInitialized = false;

  // API Keys - Replace with your actual keys
  final String openaiApiKey = 'YOUR_OPENAI_API_KEY'; // Or use Gemini
  final String geminiApiKey = 'AIzaSyAs8cBpOMyXL6oJDNoPlQBR7AZfoQVZq0k';
  final bool useGemini = true; // Set to true to use Gemini instead

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize Speech-to-Text
    final available = await _speech.initialize();
    if (!available) {
      throw Exception('Speech recognition not available');
    }

    // Initialize Text-to-Speech
    await _tts.setLanguage('fr-FR'); // French, change to 'en-US' for English
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _isInitialized = true;
  }

  Future<String> startListening() async {
    if (!_isInitialized) await initialize();
    if (_isListening) return '';

    String recognizedText = '';
    bool isFinal = false;

    await _speech.listen(
      onResult: (result) {
        recognizedText = result.recognizedWords;
        isFinal = result.finalResult;
        if (isFinal) {
          _isListening = false;
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      localeId: 'fr_FR', // Change to 'en_US' for English
      listenOptions: stt.SpeechListenOptions(
        cancelOnError: false,
        partialResults: true,
      ),
    );

    _isListening = true;
    
    // Wait for final result or timeout
    await Future.delayed(const Duration(seconds: 1));
    while (_isListening && !isFinal) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    return recognizedText;
  }

  Future<void> stopListening() async {
    await _speech.stop();
    _isListening = false;
  }

  bool get isListening => _isListening;

  Future<String> getAIResponse(String userMessage) async {
    if (useGemini) {
      return await _getGeminiResponse(userMessage);
    } else {
      return await _getOpenAIResponse(userMessage);
    }
  }

  Future<String> _getOpenAIResponse(String message) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $openaiApiKey',
        },
        body: json.encode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content': 'Tu es un assistant intelligent spécialisé dans les fruits. Réponds en français de manière concise et utile.',
            },
            {
              'role': 'user',
              'content': message,
            },
          ],
          'max_tokens': 150,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['choices'][0]['message']['content'];
      } else {
        return 'Erreur: ${response.statusCode}';
      }
    } catch (e) {
      return 'Erreur de connexion à l\'API: $e';
    }
  }

  Future<String> _getGeminiResponse(String message) async {
    try {
      // Try the most common working endpoints first
      final endpoints = [
        // Try v1beta with gemini-1.5-flash (most common)
        {
          'url': 'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$geminiApiKey',
          'name': 'v1beta-gemini-1.5-flash',
        },
        // Try v1 with gemini-pro
        {
          'url': 'https://generativelanguage.googleapis.com/v1/models/gemini-pro:generateContent?key=$geminiApiKey',
          'name': 'v1-gemini-pro',
        },
        // Try v1beta with gemini-pro
        {
          'url': 'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=$geminiApiKey',
          'name': 'v1beta-gemini-pro',
        },
        // Try v1 with gemini-1.5-flash
        {
          'url': 'https://generativelanguage.googleapis.com/v1/models/gemini-1.5-flash:generateContent?key=$geminiApiKey',
          'name': 'v1-gemini-1.5-flash',
        },
      ];

      for (final endpoint in endpoints) {
        try {
          final response = await http.post(
            Uri.parse(endpoint['url']!),
            headers: {
              'Content-Type': 'application/json',
            },
            body: json.encode({
              'contents': [{
                'parts': [{
                  'text': 'Tu es un assistant intelligent spécialisé dans les fruits et légumes. Réponds en français de manière concise, utile et amicale.\n\nQuestion: $message'
                }]
              }],
              'generationConfig': {
                'maxOutputTokens': 300,
                'temperature': 0.7,
                'topP': 0.8,
                'topK': 40,
              },
              'safetySettings': [
                {
                  'category': 'HARM_CATEGORY_HARASSMENT',
                  'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
                },
                {
                  'category': 'HARM_CATEGORY_HATE_SPEECH',
                  'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
                },
                {
                  'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
                  'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
                },
                {
                  'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
                  'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
                },
              ],
            }),
          ).timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final data = json.decode(response.body);
            
            // Check for errors in response
            if (data['error'] != null) {
              print('Gemini API error: ${data['error']}');
              continue; // Try next endpoint
            }
            
            if (data['candidates'] != null && data['candidates'].isNotEmpty) {
              final candidate = data['candidates'][0];
              if (candidate['content'] != null && 
                  candidate['content']['parts'] != null && 
                  candidate['content']['parts'].isNotEmpty) {
                final text = candidate['content']['parts'][0]['text'];
                if (text != null && text.toString().isNotEmpty) {
                  return text.toString().trim();
                }
              }
            }
          } else {
            final errorData = json.decode(response.body);
            print('Gemini API ${endpoint['name']} failed: ${response.statusCode} - ${errorData['error']}');
            // Continue to next endpoint
            continue;
          }
        } catch (e) {
          print('Error with ${endpoint['name']}: $e');
          continue; // Try next endpoint
        }
      }
      
      // If all endpoints fail, provide a helpful fallback response
      return _getFallbackResponse(message);
    } catch (e) {
      print('Gemini API connection error: $e');
      return _getFallbackResponse(message);
    }
  }

  String _getFallbackResponse(String message) {
    // Provide intelligent fallback responses based on keywords
    final lowerMessage = message.toLowerCase();
    
    if (lowerMessage.contains('fruit') || lowerMessage.contains('pomme') || lowerMessage.contains('banane')) {
      return 'Je suis désolé, je ne peux pas me connecter à l\'API Gemini en ce moment. Pour les informations sur les fruits, je recommande de vérifier votre connexion internet et votre clé API Gemini. En attendant, vous pouvez utiliser les informations nutritionnelles affichées dans les résultats de classification.';
    }
    
    if (lowerMessage.contains('maladie') || lowerMessage.contains('disease')) {
      return 'Je ne peux pas accéder à l\'API Gemini actuellement. Pour les informations sur les maladies des plantes, consultez les résultats de détection de maladie dans la section Classification.';
    }
    
    return 'Je suis désolé, je ne peux pas me connecter à l\'API Gemini. Veuillez vérifier votre clé API (dans lib/services/voice_service.dart) et votre connexion internet. Code d\'erreur: API non disponible.';
  }

  Future<void> speak(String text) async {
    if (!_isInitialized) await initialize();
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  void dispose() {
    _speech.cancel();
    _tts.stop();
  }
}

