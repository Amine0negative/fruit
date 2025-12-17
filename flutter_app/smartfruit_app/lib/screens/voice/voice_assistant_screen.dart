import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/voice_service.dart';
import '../../services/app_state_service.dart';
import '../../theme/premium_theme.dart';
import '../../widgets/premium/glass_card.dart';

class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final VoiceService _voiceService = VoiceService();
  final TextEditingController _textController = TextEditingController();
  final List<Message> _messages = [];
  bool _isListening = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeVoice();
    // Listen to classification results
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppStateService>(context, listen: false);
      appState.addListener(_onClassificationResult);
      // Check if there's already a classification result
      if (appState.currentFruit != null && _messages.isEmpty) {
        _addClassificationMessage(appState);
      }
    });
  }

  void _onClassificationResult() {
    final appState = Provider.of<AppStateService>(context, listen: false);
    if (appState.currentFruit != null && appState.lastClassificationResult != null) {
      _addClassificationMessage(appState);
    }
  }

  void _addClassificationMessage(AppStateService appState) {
    if (mounted && appState.lastClassificationResult != null) {
      final fruitName = appState.currentFruit!;
      final confidence = (appState.lastClassificationResult!['confidence'] * 100).toStringAsFixed(0);
      
      // Check if this message already exists to avoid duplicates
      final existingMessage = _messages.any((m) => 
        m.isSystem && m.text.contains('Classification: $fruitName'));
      
      if (!existingMessage) {
        // Add classification result message
        setState(() {
          _messages.add(Message(
            text: '🍎 Classification: $fruitName ($confidence% de confiance)',
            isUser: false,
            isSystem: true,
          ));
          
          // Add AI response if available
          if (appState.lastAIResponse != null && appState.lastAIResponse!.isNotEmpty) {
            _messages.add(Message(
              text: appState.lastAIResponse!,
              isUser: false,
              isSystem: false,
            ));
          }
        });
      }
    }
  }

  @override
  void dispose() {
    final appState = Provider.of<AppStateService>(context, listen: false);
    appState.removeListener(_onClassificationResult);
    _voiceService.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _initializeVoice() async {
    try {
      await _voiceService.initialize();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur initialisation: $e')),
        );
      }
    }
  }

  Future<void> _startListening() async {
    if (_isListening) return;

    setState(() => _isListening = true);
    
    try {
      final recognizedText = await _voiceService.startListening();
      
      if (recognizedText.isNotEmpty) {
        setState(() {
          _messages.add(Message(text: recognizedText, isUser: true));
          _textController.clear();
        });
        
        await _getAIResponse(recognizedText);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      setState(() => _isListening = false);
    }
  }

  Future<void> _stopListening() async {
    await _voiceService.stopListening();
    setState(() => _isListening = false);
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(Message(text: text, isUser: true));
      _textController.clear();
    });

    await _getAIResponse(text);
  }

  Future<void> _getAIResponse(String userMessage) async {
    setState(() => _isLoading = true);

    try {
      // Add fruit context if available
      final appState = Provider.of<AppStateService>(context, listen: false);
      String messageWithContext = userMessage;
      if (appState.currentFruit != null) {
        messageWithContext = '${appState.getFruitContext()}\n\nQuestion: $userMessage';
      }
      
      final response = await _voiceService.getAIResponse(messageWithContext);
      
      setState(() {
        _messages.add(Message(text: response, isUser: false));
        _isLoading = false;
      });

      // Speak the response
      await _voiceService.speak(response);
    } catch (e) {
      setState(() {
        _messages.add(Message(text: 'Erreur: $e', isUser: false));
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.backgroundLight,
            Colors.white,
          ],
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppTheme.spacingXL),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            shape: BoxShape.circle,
                            boxShadow: AppTheme.elevatedShadow,
                          ),
                          child: const Icon(
                            Icons.mic_rounded,
                            size: 80,
                            color: Colors.white,
                          ),
                        )
                            .animate(onPlay: (controller) => controller.repeat())
                            .scale(delay: 1000.ms, duration: 1000.ms, begin: const Offset(1.0, 1.0), end: const Offset(1.1, 1.1))
                            .then()
                            .scale(delay: 1000.ms, duration: 1000.ms, begin: const Offset(1.1, 1.1), end: const Offset(1.0, 1.0)),
                        const SizedBox(height: AppTheme.spacingXL),
                        Text(
                          'Appuyez sur le micro pour parler',
                          style: AppTheme.heading3,
                        )
                            .animate()
                            .fadeIn(delay: 200.ms)
                            .slideY(begin: 0.2),
                        const SizedBox(height: AppTheme.spacingS),
                        Text(
                          'ou tapez votre message ci-dessous',
                          style: AppTheme.bodyMedium,
                        )
                            .animate()
                            .fadeIn(delay: 300.ms)
                            .slideY(begin: 0.2),
                      ],
                    ),
                  )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length && _isLoading) {
                      return _buildLoadingMessage();
                    }
                    final message = _messages[index];
                    return _buildMessageBubble(message);
                  },
                ),
          ),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundLight,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: TextField(
                          controller: _textController,
                          decoration: InputDecoration(
                            hintText: 'Tapez votre message...',
                            hintStyle: AppTheme.bodyMedium,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingL,
                              vertical: AppTheme.spacingM,
                            ),
                          ),
                          style: AppTheme.bodyLarge,
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Container(
                      decoration: BoxDecoration(
                        gradient: _isListening
                            ? AppTheme.dangerGradient
                            : LinearGradient(
                                colors: [Colors.grey[400]!, Colors.grey[500]!],
                              ),
                        shape: BoxShape.circle,
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _isListening ? _stopListening : _startListening,
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.all(AppTheme.spacingM),
                            child: Icon(
                              _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Container(
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _sendMessage,
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.all(AppTheme.spacingM),
                            child: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          gradient: message.isSystem
              ? LinearGradient(
                  colors: [AppTheme.accentBlue.withOpacity(0.2), AppTheme.accentBlue.withOpacity(0.1)],
                )
              : message.isUser
                  ? AppTheme.primaryGradient
                  : null,
          color: message.isSystem || message.isUser
              ? null
              : AppTheme.backgroundLight,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppTheme.radiusLarge),
            topRight: const Radius.circular(AppTheme.radiusLarge),
            bottomLeft: message.isUser ? const Radius.circular(AppTheme.radiusLarge) : const Radius.circular(AppTheme.radiusSmall),
            bottomRight: message.isUser ? const Radius.circular(AppTheme.radiusSmall) : const Radius.circular(AppTheme.radiusLarge),
          ),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: AppTheme.bodyLarge.copyWith(
                color: message.isUser ? Colors.white : AppTheme.textPrimary,
              ),
            ),
            if (!message.isUser && !message.isSystem)
              Padding(
                padding: const EdgeInsets.only(top: AppTheme.spacingS),
                child: IconButton(
                  icon: Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: Colors.grey[600],
                  ),
                  onPressed: () => _voiceService.speak(message.text),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
          ],
        ),
      )
          .animate()
          .fadeIn()
          .slideX(begin: message.isUser ? 0.2 : -0.2),
    );
  }

  Widget _buildLoadingMessage() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: AppTheme.backgroundLight,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Text(
              'Réflexion...',
              style: AppTheme.bodyMedium.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      )
          .animate(onPlay: (controller) => controller.repeat())
          .shimmer(duration: 1500.ms, color: Colors.white70),
    );
  }

}

class Message {
  final String text;
  final bool isUser;
  final bool isSystem;

  Message({required this.text, required this.isUser, this.isSystem = false});
}

