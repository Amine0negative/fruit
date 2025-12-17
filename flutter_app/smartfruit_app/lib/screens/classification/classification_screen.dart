import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/ml_service.dart';
import '../../services/firebase_service.dart';
import '../../services/nutrition_service.dart';
import '../../services/voice_service.dart';
import '../../services/app_state_service.dart';
import '../../widgets/fruit_result_card.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';

class ClassificationScreen extends StatefulWidget {
  const ClassificationScreen({super.key});

  @override
  State<ClassificationScreen> createState() => _ClassificationScreenState();
}

class _ClassificationScreenState extends State<ClassificationScreen> with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  final MLService _mlService = MLService();
  final VoiceService _voiceService = VoiceService();
  File? _selectedImage;
  Map<String, dynamic>? _fruitResult;
  String? _ripenessResult;
  Map<String, dynamic>? _diseaseResult;
  bool _isLoading = false;
  bool _mlInitialized = false;
  bool _showDiseaseDetection = false; // Only show if user explicitly requests
  int? _processingTime;
  late AnimationController _loadingController;
  late Animation<double> _loadingAnimation;

  @override
  void initState() {
    super.initState();
    _loadingController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _loadingAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _loadingController, curve: Curves.easeInOut),
    );
    _initializeML();
    _initializeVoice();
  }

  @override
  void dispose() {
    _loadingController.dispose();
    _mlService.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _initializeVoice() async {
    try {
      await _voiceService.initialize();
    } catch (e) {
      print('Voice service initialization error: $e');
    }
  }

  Future<void> _initializeML() async {
    try {
      await _mlService.initialize();
      setState(() => _mlInitialized = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur initialisation ML: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _fruitResult = null;
          _ripenessResult = null;
          _diseaseResult = null;
          _showDiseaseDetection = false;
          _processingTime = null;
        });
        await _classifyImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _classifyImage() async {
    if (_selectedImage == null || !_mlInitialized) return;

    setState(() => _isLoading = true);
    final stopwatch = Stopwatch()..start();

    try {
      // Classify fruit (returns both CNN and ANN results)
      final fruitResult = await _mlService.classifyFruit(_selectedImage!.path);
      
      // Detect ripeness
      final ripeness = await _mlService.detectRipeness(_selectedImage!.path);
      
      // Only detect disease if user explicitly requested it
      Map<String, dynamic>? diseaseResult;
      if (_showDiseaseDetection) {
        try {
          diseaseResult = await _mlService.detectDisease(_selectedImage!.path);
        } catch (e) {
          print('Disease detection not available: $e');
        }
      }

      stopwatch.stop();
      final totalTime = stopwatch.elapsedMilliseconds;

      setState(() {
        _fruitResult = fruitResult;
        _ripenessResult = ripeness;
        _diseaseResult = diseaseResult;
        _isLoading = false;
        _processingTime = totalTime;
      });

      // Save to history
      if (mounted) {
        final firebaseService = Provider.of<FirebaseService>(context, listen: false);
        await firebaseService.saveClassification(
          ClassificationHistory(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            fruitName: fruitResult['fruitName'],
            confidence: fruitResult['confidence'],
            ripeness: ripeness,
            disease: diseaseResult,
            timestamp: DateTime.now(),
          ),
        );
      }

      // Send classification result to voice assistant and speak it
      final aiResponse = await _announceClassification(fruitResult, ripeness, diseaseResult);

      // Store classification result in app state for voice assistant (with AI response)
      if (mounted) {
        final appState = Provider.of<AppStateService>(context, listen: false);
        appState.setClassificationResult(
          fruitName: fruitResult['fruitName'],
          result: fruitResult,
          ripeness: ripeness,
          diseaseResult: diseaseResult,
          aiResponse: aiResponse,
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur classification: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _toggleDiseaseDetection() {
    setState(() {
      _showDiseaseDetection = !_showDiseaseDetection;
      if (_showDiseaseDetection && _selectedImage != null && _diseaseResult == null) {
        // Trigger disease detection if image is already classified
        _detectDiseaseOnly();
      }
    });
  }

  Future<void> _detectDiseaseOnly() async {
    if (_selectedImage == null || !_mlInitialized) return;
    
    try {
      final diseaseResult = await _mlService.detectDisease(_selectedImage!.path);
      setState(() {
        _diseaseResult = diseaseResult;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur détection maladie: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_mlInitialized)
            _buildModernLoadingCard('Initialisation des modèles...'),
          const SizedBox(height: 16),
          _buildImageCard(),
          const SizedBox(height: 16),
          _buildActionButtons(),
          if (_isLoading) ...[
            const SizedBox(height: 24),
            _buildModernLoadingIndicator(),
          ],
          if (_fruitResult != null) ...[
            const SizedBox(height: 24),
            _buildModelComparisonCard(),
            const SizedBox(height: 16),
            FruitResultCard(
              fruitName: _fruitResult!['fruitName'],
              confidence: _fruitResult!['confidence'],
              ripeness: _ripenessResult,
              disease: _showDiseaseDetection ? _diseaseResult : null,
              imagePath: _selectedImage!.path,
              processingTime: _processingTime,
            ),
            const SizedBox(height: 16),
            _buildDiseaseToggleButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildImageCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: _selectedImage == null
            ? Container(
                height: 300,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.grey[100]!,
                      Colors.grey[200]!,
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_alt, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'Aucune image sélectionnée',
                      style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
            : Stack(
                children: [
                  Image.file(
                    _selectedImage!,
                    height: 300,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _selectedImage!.path.split('/').last,
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _buildModernButton(
            icon: Icons.camera_alt,
            label: 'Caméra',
            color: Colors.blue,
            onPressed: () => _pickImage(ImageSource.camera),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildModernButton(
            icon: Icons.photo_library,
            label: 'Galerie',
            color: Colors.green,
            onPressed: () => _pickImage(ImageSource.gallery),
          ),
        ),
      ],
    );
  }

  Widget _buildModernButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [color, color.withOpacity(0.8)],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernLoadingIndicator() {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _loadingAnimation,
          builder: (context, child) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.1),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: CircularProgressIndicator(
                          strokeWidth: 4,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.green[700]!),
                          value: _loadingAnimation.value,
                        ),
                      ),
                      Icon(
                        Icons.auto_awesome,
                        color: Colors.green[700],
                        size: 24,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Analyse en cours...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Classification avec CNN et ANN',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModelComparisonCard() {
    if (_fruitResult == null || !_fruitResult!.containsKey('cnn') || !_fruitResult!.containsKey('ann')) {
      return const SizedBox.shrink();
    }

    final cnn = _fruitResult!['cnn'] as Map<String, dynamic>;
    final ann = _fruitResult!['ann'] as Map<String, dynamic>;
    final cnnTime = cnn['time'] as int;
    final annTime = ann['time'] as int;
    final cnnConfidence = cnn['confidence'] as double;
    final annConfidence = ann['confidence'] as double;
    final bestModel = cnnConfidence > annConfidence ? 'CNN' : 'ANN';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue[50]!,
            Colors.green[50]!,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green[200]!, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.1),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.compare_arrows, color: Colors.green[700], size: 28),
              const SizedBox(width: 12),
              Text(
                'Comparaison CNN vs ANN',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildModelCard(
                  'CNN',
                  cnn['fruitName'] as String,
                  cnnConfidence,
                  cnnTime,
                  Colors.blue,
                  bestModel == 'CNN',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildModelCard(
                  'ANN',
                  ann['fruitName'] as String,
                  annConfidence,
                  annTime,
                  Colors.purple,
                  bestModel == 'ANN',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.star, color: Colors.green[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Meilleur modèle: $bestModel (${bestModel == 'CNN' ? (cnnConfidence * 100).toStringAsFixed(1) : (annConfidence * 100).toStringAsFixed(1)}% de confiance)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green[900],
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

  Widget _buildModelCard(String modelName, String fruitName, double confidence, int time, Color color, bool isBest) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isBest ? color : Colors.grey[300]!,
          width: isBest ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isBest ? color : Colors.grey).withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  modelName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 12,
                  ),
                ),
              ),
              if (isBest) ...[
                const SizedBox(width: 8),
                const Icon(Icons.star, color: Colors.amber, size: 16),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            fruitName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.trending_up, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                '${(confidence * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.timer, size: 14, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                '${time}ms',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiseaseToggleButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.local_florist, color: Colors.orange[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Détection de maladie des plantes',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Activez pour analyser les maladies des plantes',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _showDiseaseDetection,
            onChanged: (_) => _toggleDiseaseDetection(),
            activeThumbColor: Colors.orange[700],
          ),
        ],
      ),
    );
  }

  Widget _buildModernLoadingCard(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green[700]!),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<String> _announceClassification(
    Map<String, dynamic> fruitResult,
    String? ripeness,
    Map<String, dynamic>? diseaseResult,
  ) async {
    try {
      String message = 'J\'ai classifié cette image. ';
      message += 'C\'est un ${fruitResult['fruitName']} avec une confiance de ${(fruitResult['confidence'] * 100).toStringAsFixed(0)}%. ';
      
      if (ripeness != null && ripeness != 'unknown') {
        message += 'L\'état est ${ripeness == "fresh" ? "fraîche" : "périmée"}. ';
      }
      
      if (diseaseResult != null && 
          diseaseResult['disease'] != null && 
          diseaseResult['disease'] != 'unknown' &&
          !diseaseResult.containsKey('error')) {
        final disease = diseaseResult['disease'];
        if (disease.toString().toLowerCase().contains('healthy')) {
          message += 'La plante semble saine. ';
        } else {
          message += 'Maladie détectée: $disease. ';
        }
      }

      final aiResponse = await _voiceService.getAIResponse(
        'Parle-moi du fruit ${fruitResult['fruitName']}. $message'
      );

      await _voiceService.speak(aiResponse);
      return aiResponse;
    } catch (e) {
      print('Error announcing classification: $e');
      final fallbackMessage = 'Classification terminée. C\'est un ${fruitResult['fruitName']} avec ${(fruitResult['confidence'] * 100).toStringAsFixed(0)}% de confiance.';
      try {
        await _voiceService.speak(fallbackMessage);
      } catch (e2) {
        print('Error speaking: $e2');
      }
      return fallbackMessage;
    }
  }
}
