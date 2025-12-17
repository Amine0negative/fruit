import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:confetti/confetti.dart';
import '../../services/ml_service.dart';
import '../../services/firebase_service.dart';
import '../../services/app_state_service.dart';
import '../../widgets/fruit_result_card.dart';
import '../../theme/premium_theme.dart';
import '../../widgets/premium/glass_card.dart';
import '../../widgets/premium/gradient_button.dart';
import '../../widgets/confidence_gauge.dart';

class PremiumClassificationScreen extends StatefulWidget {
  const PremiumClassificationScreen({super.key});

  @override
  State<PremiumClassificationScreen> createState() => _PremiumClassificationScreenState();
}

class _PremiumClassificationScreenState extends State<PremiumClassificationScreen> with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  final MLService _mlService = MLService();
  File? _selectedImage;
  Map<String, dynamic>? _fruitResult;
  String? _ripenessResult;
  Map<String, dynamic>? _diseaseResult;
  bool _isLoading = false;
  bool _mlInitialized = false;
  bool _showDiseaseDetection = false;
  int? _processingTime;
  late ConfettiController _confettiController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _initializeML();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _pulseController.dispose();
    _mlService.dispose();
    super.dispose();
  }

  Future<void> _initializeML() async {
    try {
      await _mlService.initialize();
      setState(() => _mlInitialized = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur initialisation: $e'),
            backgroundColor: PremiumTheme.accentRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
            ),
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
            backgroundColor: PremiumTheme.accentRed,
            behavior: SnackBarBehavior.floating,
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
      final fruitResult = await _mlService.classifyFruit(_selectedImage!.path);
      final ripeness = await _mlService.detectRipeness(_selectedImage!.path);
      
      Map<String, dynamic>? diseaseResult;
      if (_showDiseaseDetection) {
        try {
          diseaseResult = await _mlService.detectDisease(_selectedImage!.path);
        } catch (e) {
          print('Disease detection error: $e');
        }
      }

      stopwatch.stop();

      setState(() {
        _fruitResult = fruitResult;
        _ripenessResult = ripeness;
        _diseaseResult = diseaseResult;
        _isLoading = false;
        _processingTime = stopwatch.elapsedMilliseconds;
      });

      // Confetti for healthy fruits
      if (ripeness == "fresh" && (diseaseResult == null || diseaseResult['disease']?.toString().toLowerCase().contains('healthy') == true)) {
        _confettiController.play();
      }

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
            imagePath: _selectedImage!.path,
          ),
        );

        final appState = Provider.of<AppStateService>(context, listen: false);
        appState.setClassificationResult(
          fruitName: fruitResult['fruitName'],
          result: fruitResult,
          ripeness: ripeness,
          diseaseResult: diseaseResult,
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: PremiumTheme.accentRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: PremiumTheme.backgroundGradient,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              PremiumTheme.spacingM,
              PremiumTheme.spacingM,
              PremiumTheme.spacingM,
              100, // Space for bottom nav
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero Section
                _buildHeroSection(),
                const SizedBox(height: PremiumTheme.spacingXL),
                // Image Section
                _buildImageSection(),
                const SizedBox(height: PremiumTheme.spacingL),
                // Action Buttons
                _buildActionButtons(),
                if (_isLoading) ...[
                  const SizedBox(height: PremiumTheme.spacingXL),
                  _buildLoadingIndicator(),
                ],
                if (_fruitResult != null) ...[
                  const SizedBox(height: PremiumTheme.spacingXL),
                  _buildModelComparison(),
                  const SizedBox(height: PremiumTheme.spacingL),
                  _buildResultsSection(),
                  const SizedBox(height: PremiumTheme.spacingL),
                  _buildDiseaseToggle(),
                ],
              ],
            ),
          ),
        ),
        // Confetti
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirection: 3.14 / 2,
            emissionFrequency: 0.05,
            numberOfParticles: 20,
            gravity: 0.1,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroSection() {
    return Column(
      children: [
        Text(
          'SmartFruit',
          style: PremiumTheme.heading1.copyWith(
            foreground: Paint()
              ..shader = PremiumTheme.primaryGradient.createShader(
                const Rect.fromLTWH(0, 0, 200, 70),
              ),
          ),
        )
            .animate()
            .fadeIn(duration: 400.ms)
            .slideY(begin: -0.2, end: 0),
        const SizedBox(height: PremiumTheme.spacingS),
        Text(
          'Scan. Analyze. Protect your harvest.',
          style: PremiumTheme.bodyMedium,
          textAlign: TextAlign.center,
        )
            .animate()
            .fadeIn(delay: 200.ms)
            .slideY(begin: 0.2, end: 0),
      ],
    );
  }

  Widget _buildImageSection() {
    return GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: PremiumTheme.radiusXL,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PremiumTheme.radiusXL),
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
                    Icon(
                      Icons.camera_alt_rounded,
                      size: 80,
                      color: Colors.grey[400],
                    )
                        .animate(onPlay: (controller) => controller.repeat())
                        .shimmer(duration: 2000.ms, color: Colors.white70),
                    const SizedBox(height: PremiumTheme.spacingM),
                    Text(
                      'Aucune image sélectionnée',
                      style: PremiumTheme.bodyLarge.copyWith(
                        color: Colors.grey[600],
                      ),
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
                    bottom: PremiumTheme.spacingS,
                    right: PremiumTheme.spacingS,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: PremiumTheme.spacingS,
                        vertical: PremiumTheme.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(PremiumTheme.radiusS),
                      ),
                      child: Text(
                        _selectedImage!.path.split('/').last,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    )
        .animate()
        .fadeIn()
        .scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: GradientButton(
            icon: Icons.camera_alt_rounded,
            label: 'Caméra',
            gradient: PremiumTheme.blueGradient,
            onPressed: () => _pickImage(ImageSource.camera),
          ),
        ),
        const SizedBox(width: PremiumTheme.spacingM),
        Expanded(
          child: GradientButton(
            icon: Icons.photo_library_rounded,
            label: 'Galerie',
            gradient: PremiumTheme.primaryGradient,
            onPressed: () => _pickImage(ImageSource.gallery),
          ),
        ),
      ],
    )
        .animate()
        .fadeIn()
        .slideY(begin: 0.2, delay: 100.ms);
  }

  Widget _buildLoadingIndicator() {
    return GlassCard(
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              const SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.primaryGreen),
                ),
              ),
              const Icon(
                Icons.auto_awesome_rounded,
                color: PremiumTheme.primaryGreen,
                size: 32,
              )
                  .animate(onPlay: (controller) => controller.repeat())
                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.2, 1.2), duration: 1000.ms)
                  .then()
                  .scale(begin: const Offset(1.2, 1.2), end: const Offset(0.8, 0.8), duration: 1000.ms),
            ],
          ),
          const SizedBox(height: PremiumTheme.spacingM),
          Text(
            'Analyse en cours...',
            style: PremiumTheme.heading3,
          ),
          const SizedBox(height: PremiumTheme.spacingXS),
          Text(
            'Classification avec CNN et ANN',
            style: PremiumTheme.bodyMedium,
          ),
        ],
      ),
    )
        .animate()
        .fadeIn()
        .scale();
  }

  Widget _buildModelComparison() {
    if (_fruitResult == null || !_fruitResult!.containsKey('cnn') || !_fruitResult!.containsKey('ann')) {
      return const SizedBox.shrink();
    }

    final cnn = _fruitResult!['cnn'] as Map<String, dynamic>;
    final ann = _fruitResult!['ann'] as Map<String, dynamic>;
    final cnnConfidence = cnn['confidence'] as double;
    final annConfidence = ann['confidence'] as double;
    final bestModel = cnnConfidence > annConfidence ? 'CNN' : 'ANN';

    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          PremiumTheme.accentBlue.withOpacity(0.1),
          PremiumTheme.primaryGreen.withOpacity(0.1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.compare_arrows_rounded, color: PremiumTheme.primaryGreen, size: 28),
              const SizedBox(width: PremiumTheme.spacingS),
              Text(
                'Comparaison CNN vs ANN',
                style: PremiumTheme.heading3,
              ),
            ],
          ),
          const SizedBox(height: PremiumTheme.spacingL),
          Row(
            children: [
              Expanded(
                child: _buildModelCard(
                  'CNN',
                  cnn['fruitName'] as String,
                  cnnConfidence,
                  cnn['time'] as int,
                  PremiumTheme.accentBlue,
                  bestModel == 'CNN',
                ),
              ),
              const SizedBox(width: PremiumTheme.spacingS),
              Expanded(
                child: _buildModelCard(
                  'ANN',
                  ann['fruitName'] as String,
                  annConfidence,
                  ann['time'] as int,
                  PremiumTheme.accentPurple,
                  bestModel == 'ANN',
                ),
              ),
            ],
          ),
          const SizedBox(height: PremiumTheme.spacingM),
          Container(
            padding: const EdgeInsets.all(PremiumTheme.spacingM),
            decoration: BoxDecoration(
              gradient: PremiumTheme.successGradient,
              borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
            ),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: Colors.white, size: 20),
                const SizedBox(width: PremiumTheme.spacingS),
                Expanded(
                  child: Text(
                    'Meilleur modèle: $bestModel (${bestModel == 'CNN' ? (cnnConfidence * 100).toStringAsFixed(1) : (annConfidence * 100).toStringAsFixed(1)}% de confiance)',
                    style: PremiumTheme.bodyLarge.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn()
        .slideY(begin: 0.2);
  }

  Widget _buildModelCard(String modelName, String fruitName, double confidence, int time, Color color, bool isBest) {
    return GlassCard(
      padding: const EdgeInsets.all(PremiumTheme.spacingM),
      margin: EdgeInsets.zero,
      backgroundColor: Colors.white,
      borderRadius: PremiumTheme.radiusM,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: PremiumTheme.spacingS,
                  vertical: PremiumTheme.spacingXS,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(PremiumTheme.radiusS),
                ),
                child: Text(
                  modelName,
                  style: PremiumTheme.caption.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              if (isBest) ...[
                const SizedBox(width: PremiumTheme.spacingXS),
                const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
              ],
            ],
          ),
          const SizedBox(height: PremiumTheme.spacingS),
          Text(
            fruitName,
            style: PremiumTheme.heading3,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: PremiumTheme.spacingS),
          ConfidenceGauge(
            confidence: confidence,
            size: 60,
            color: color,
            showLabel: false,
          ),
          const SizedBox(height: PremiumTheme.spacingXS),
          Row(
            children: [
              Icon(Icons.timer_rounded, size: 14, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                '${time}ms',
                style: PremiumTheme.caption,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection() {
    return FruitResultCard(
      fruitName: _fruitResult!['fruitName'],
      confidence: _fruitResult!['confidence'],
      ripeness: _ripenessResult,
      disease: _showDiseaseDetection ? _diseaseResult : null,
      imagePath: _selectedImage!.path,
      processingTime: _processingTime,
    )
        .animate()
        .fadeIn()
        .slideY(begin: 0.2, delay: 200.ms);
  }

  Widget _buildDiseaseToggle() {
    return GlassCard(
      backgroundColor: Colors.orange[50],
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(PremiumTheme.spacingS),
            decoration: BoxDecoration(
              gradient: PremiumTheme.warningGradient,
              borderRadius: BorderRadius.circular(PremiumTheme.radiusS),
            ),
            child: const Icon(Icons.local_florist_rounded, color: Colors.white),
          ),
          const SizedBox(width: PremiumTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Détection de maladie des plantes',
                  style: PremiumTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: PremiumTheme.spacingXS),
                Text(
                  'Activez pour analyser les maladies',
                  style: PremiumTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Switch(
            value: _showDiseaseDetection,
            onChanged: (value) {
              setState(() => _showDiseaseDetection = value);
              if (value && _selectedImage != null) {
                _classifyImage();
              }
            },
            activeThumbColor: PremiumTheme.accentOrange,
          ),
        ],
      ),
    )
        .animate()
        .fadeIn()
        .slideX(begin: -0.2);
  }
}

