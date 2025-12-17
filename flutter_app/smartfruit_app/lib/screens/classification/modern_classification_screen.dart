import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/ml_service.dart';
import '../../services/firebase_service.dart';
import '../../services/app_state_service.dart';
import '../../widgets/fruit_result_card.dart';
import '../../theme/app_theme.dart';
import '../../widgets/modern_card.dart';
import '../../widgets/confidence_gauge.dart';

class ModernClassificationScreen extends StatefulWidget {
  const ModernClassificationScreen({super.key});

  @override
  State<ModernClassificationScreen> createState() => _ModernClassificationScreenState();
}

class _ModernClassificationScreenState extends State<ModernClassificationScreen> with SingleTickerProviderStateMixin {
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
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _initializeML();
  }

  @override
  void dispose() {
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
            backgroundColor: AppTheme.accentRed,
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
            backgroundColor: AppTheme.accentRed,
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
            imagePath: _selectedImage?.path, // Store image path for history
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
            backgroundColor: AppTheme.accentRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.backgroundLight,
            Colors.white,
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_mlInitialized) _buildLoadingCard(),
            const SizedBox(height: AppTheme.spacingM),
            _buildImageSection(),
            const SizedBox(height: AppTheme.spacingL),
            _buildActionButtons(),
            if (_isLoading) ...[
              const SizedBox(height: AppTheme.spacingXL),
              _buildLoadingIndicator(),
            ],
            if (_fruitResult != null) ...[
              const SizedBox(height: AppTheme.spacingXL),
              _buildModelComparison(),
              const SizedBox(height: AppTheme.spacingL),
              _buildResultsSection(),
              const SizedBox(height: AppTheme.spacingL),
              _buildDiseaseToggle(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return const ModernCard(
      backgroundColor: Colors.white,
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
            ),
          ),
          SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Text(
              'Initialisation des modèles...',
              style: AppTheme.bodyLarge,
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.2);
  }

  Widget _buildImageSection() {
    return ModernCard(
      padding: EdgeInsets.zero,
      borderRadius: AppTheme.radiusLarge,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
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
                    ).animate(onPlay: (controller) => controller.repeat())
                        .shimmer(duration: 2000.ms, color: Colors.white70),
                    const SizedBox(height: AppTheme.spacingM),
                    Text(
                      'Aucune image sélectionnée',
                      style: AppTheme.bodyLarge.copyWith(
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
                    bottom: AppTheme.spacingS,
                    right: AppTheme.spacingS,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingS,
                        vertical: AppTheme.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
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
    ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _buildModernButton(
            icon: Icons.camera_alt_rounded,
            label: 'Caméra',
            gradient: AppTheme.primaryGradient,
            onPressed: () => _pickImage(ImageSource.camera),
          ),
        ),
        const SizedBox(width: AppTheme.spacingM),
        Expanded(
          child: _buildModernButton(
            icon: Icons.photo_library_rounded,
            label: 'Galerie',
            gradient: AppTheme.accentGradient,
            onPressed: () => _pickImage(ImageSource.gallery),
          ),
        ),
      ],
    ).animate().fadeIn().slideY(begin: 0.2, delay: 100.ms);
  }

  Widget _buildModernButton({
    required IconData icon,
    required String label,
    required Gradient gradient,
    required VoidCallback onPressed,
  }) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(width: AppTheme.spacingS),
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
    );
  }

  Widget _buildLoadingIndicator() {
    return const ModernCard(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
                ),
              ),
              Icon(
                Icons.auto_awesome_rounded,
                color: AppTheme.primaryGreen,
                size: 32,
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingM),
          Text(
            'Analyse en cours...',
            style: AppTheme.heading3,
          ),
          SizedBox(height: AppTheme.spacingXS),
          Text(
            'Classification avec CNN et ANN',
            style: AppTheme.bodyMedium,
          ),
        ],
      ),
    ).animate().fadeIn().scale();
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

    return ModernCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppTheme.accentBlue.withOpacity(0.1),
          AppTheme.primaryGreen.withOpacity(0.1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.compare_arrows_rounded, color: AppTheme.primaryGreen, size: 28),
              SizedBox(width: AppTheme.spacingS),
              Text(
                'Comparaison CNN vs ANN',
                style: AppTheme.heading3,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingL),
          Row(
            children: [
              Expanded(
                child: _buildModelCard(
                  'CNN',
                  cnn['fruitName'] as String,
                  cnnConfidence,
                  cnn['time'] as int,
                  AppTheme.accentBlue,
                  bestModel == 'CNN',
                ),
              ),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: _buildModelCard(
                  'ANN',
                  ann['fruitName'] as String,
                  annConfidence,
                  ann['time'] as int,
                  Colors.purple,
                  bestModel == 'ANN',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: AppTheme.primaryGreen, size: 20),
                const SizedBox(width: AppTheme.spacingS),
                Expanded(
                  child: Text(
                    'Meilleur modèle: $bestModel (${bestModel == 'CNN' ? (cnnConfidence * 100).toStringAsFixed(1) : (annConfidence * 100).toStringAsFixed(1)}% de confiance)',
                    style: AppTheme.bodyLarge.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreenDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.2);
  }

  Widget _buildModelCard(String modelName, String fruitName, double confidence, int time, Color color, bool isBest) {
    return ModernCard(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      margin: EdgeInsets.zero,
      backgroundColor: Colors.white,
      borderRadius: AppTheme.radiusMedium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingS,
                  vertical: AppTheme.spacingXS,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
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
                const SizedBox(width: AppTheme.spacingXS),
                const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
              ],
            ],
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            fruitName,
            style: AppTheme.heading3,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppTheme.spacingS),
          ConfidenceGauge(
            confidence: confidence,
            size: 60,
            color: color,
            showLabel: false,
          ),
          const SizedBox(height: AppTheme.spacingXS),
          Row(
            children: [
              Icon(Icons.timer_rounded, size: 14, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                '${time}ms',
                style: AppTheme.caption,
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
    ).animate().fadeIn().slideY(begin: 0.2, delay: 200.ms);
  }

  Widget _buildDiseaseToggle() {
    return ModernCard(
      backgroundColor: Colors.orange[50],
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingS),
            decoration: BoxDecoration(
              color: Colors.orange[100],
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Icon(Icons.local_florist_rounded, color: Colors.orange[700]),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Détection de maladie des plantes',
                  style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppTheme.spacingXS),
                const Text(
                  'Activez pour analyser les maladies',
                  style: AppTheme.bodyMedium,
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
            activeThumbColor: Colors.orange[700],
          ),
        ],
      ),
    ).animate().fadeIn().slideX(begin: -0.2);
  }
}

