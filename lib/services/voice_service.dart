import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  String _lastWords = '';
  
  bool get isListening => _isListening;
  String get lastWords => _lastWords;

  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          print('🎤 Speech status: $status');
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
          }
        },
        onError: (error) {
          print('🎤 Speech error: $error');
          _isListening = false;
        },
      );
      return _isInitialized;
    } catch (e) {
      print('🎤 Speech init error: $e');
      return false;
    }
  }

  Future<void> startListening({
    required Function(String) onResult,
    required VoidCallback onComplete,
    String localeId = 'he_IL',
  }) async {
    if (!_isInitialized) {
      final success = await initialize();
      if (!success) return;
    }

    if (_isListening) return;

    _isListening = true;
    _lastWords = '';

    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        _lastWords = result.recognizedWords;
        onResult(_lastWords);
        
        if (result.finalResult) {
          _isListening = false;
          onComplete();
        }
      },
      localeId: localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      cancelOnError: true,
      listenMode: stt.ListenMode.dictation,
    );
  }

  Future<void> stopListening() async {
    if (_isListening) {
      await _speech.stop();
      _isListening = false;
    }
  }

  Future<void> cancelListening() async {
    if (_isListening) {
      await _speech.cancel();
      _isListening = false;
      _lastWords = '';
    }
  }

  Future<List<stt.LocaleName>> getAvailableLocales() async {
    if (!_isInitialized) {
      await initialize();
    }
    return await _speech.locales();
  }

  void dispose() {
    _speech.stop();
    _speech.cancel();
  }
}

// Voice Input Widget
class VoiceInputButton extends StatefulWidget {
  final Function(String) onResult;
  final VoidCallback? onListeningStarted;
  final VoidCallback? onListeningStopped;

  const VoiceInputButton({
    super.key,
    required this.onResult,
    this.onListeningStarted,
    this.onListeningStopped,
  });

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton>
    with SingleTickerProviderStateMixin {
  final VoiceService _voiceService = VoiceService();
  bool _isListening = false;
  
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _voiceService.stopListening();
      setState(() => _isListening = false);
      _animationController.stop();
      _animationController.reset();
      widget.onListeningStopped?.call();
    } else {
      final success = await _voiceService.initialize();
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('לא ניתן להפעיל מיקרופון')),
        );
        return;
      }

      setState(() => _isListening = true);
      _animationController.repeat(reverse: true);
      widget.onListeningStarted?.call();

      await _voiceService.startListening(
        onResult: (text) {
          widget.onResult(text);
        },
        onComplete: () {
          setState(() => _isListening = false);
          _animationController.stop();
          _animationController.reset();
          widget.onListeningStopped?.call();
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _isListening ? _scaleAnimation.value : 1.0,
              child: GestureDetector(
                onTap: _toggleListening,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _isListening ? Colors.red : const Color(0xFF5B8A72),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isListening ? Colors.red : const Color(0xFF5B8A72))
                            .withOpacity(0.4),
                        blurRadius: 15,
                        spreadRadius: _isListening ? 5 : 0,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            );
          },
        ),
        if (_isListening) ...[
          const SizedBox(height: 8),
          Text(
            'מקשיב...',
            style: TextStyle(
              color: Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

