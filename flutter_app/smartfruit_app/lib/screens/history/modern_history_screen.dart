import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../services/firebase_service.dart';
import '../../theme/premium_theme.dart';
import '../../widgets/premium/glass_card.dart';
import 'package:intl/intl.dart';

class ModernHistoryScreen extends StatelessWidget {
  const ModernHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseService = Provider.of<FirebaseService>(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: PremiumTheme.backgroundGradient,
      ),
      child: StreamBuilder<List<ClassificationHistory>>(
        stream: firebaseService.getClassifications(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }

          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          final classifications = snapshot.data ?? [];

          if (classifications.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(PremiumTheme.spacingM),
            itemCount: classifications.length,
            itemBuilder: (context, index) {
              final classification = classifications[index];
              return _buildHistoryCard(classification, context, firebaseService)
                  .animate()
                  .fadeIn(delay: (index * 50).ms)
                  .slideX(begin: -0.2);
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.primaryGreen),
              ),
              const SizedBox(height: PremiumTheme.spacingM),
              Text(
                'Chargement de l\'historique...',
                style: PremiumTheme.bodyLarge,
              ),
            ],
          ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64, color: PremiumTheme.accentRed),
            const SizedBox(height: PremiumTheme.spacingM),
            Text(
              'Erreur',
              style: PremiumTheme.heading2,
            ),
            const SizedBox(height: PremiumTheme.spacingS),
            Text(
              error,
              style: PremiumTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(PremiumTheme.spacingXL),
            decoration: BoxDecoration(
              gradient: PremiumTheme.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: PremiumTheme.glowShadow,
            ),
            child: const Icon(
              Icons.history_rounded,
              size: 80,
              color: Colors.white,
            ),
          ).animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 2000.ms, color: Colors.white70)
              .scale(delay: 1000.ms, duration: 1000.ms, begin: const Offset(1.0, 1.0), end: const Offset(1.1, 1.1))
              .then()
              .scale(delay: 1000.ms, duration: 1000.ms, begin: const Offset(1.1, 1.1), end: const Offset(1.0, 1.0)),
          const SizedBox(height: PremiumTheme.spacingXL),
          Text(
            'Aucun historique',
            style: PremiumTheme.heading2,
          ),
          const SizedBox(height: PremiumTheme.spacingS),
          Text(
            'Commencez à classifier des fruits pour voir\nvotre historique ici',
            style: PremiumTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ).animate().fadeIn().scale();
  }

  Widget _buildHistoryCard(
    ClassificationHistory classification,
    BuildContext context,
    FirebaseService firebaseService,
  ) {
    final isHealthy = classification.disease != null &&
        classification.disease!['disease'] != null &&
        classification.disease!['disease'].toString().toLowerCase().contains('healthy');
    final hasDisease = classification.disease != null &&
        classification.disease!['disease'] != null &&
        classification.disease!['disease'] != 'unknown' &&
        !classification.disease!.containsKey('error') &&
        !isHealthy;

    final hasImage = classification.imagePath != null && 
        classification.imagePath!.isNotEmpty &&
        File(classification.imagePath!).existsSync();

    return Slidable(
      endActionPane: ActionPane(
        motion: const StretchMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _showDeleteDialog(context, classification, firebaseService),
            backgroundColor: PremiumTheme.accentRed,
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Supprimer',
            borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
          ),
        ],
      ),
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: PremiumTheme.spacingM),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image or Icon
            if (hasImage)
              ClipRRect(
                borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
                child: Image.file(
                  File(classification.imagePath!),
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: PremiumTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
                ),
                child: const Icon(
                  Icons.apple_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            const SizedBox(width: PremiumTheme.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    classification.fruitName,
                    style: PremiumTheme.heading3,
                  ),
                  const SizedBox(height: PremiumTheme.spacingXS),
                  Text(
                    DateFormat('dd MMM yyyy • HH:mm').format(classification.timestamp),
                    style: PremiumTheme.caption,
                  ),
                  const SizedBox(height: PremiumTheme.spacingS),
                  Row(
                    children: [
                      _buildStatChip(
                        '${(classification.confidence * 100).toStringAsFixed(0)}%',
                        PremiumTheme.accentBlue,
                        Icons.trending_up_rounded,
                      ),
                      if (classification.ripeness != null && classification.ripeness != 'unknown') ...[
                        const SizedBox(width: PremiumTheme.spacingS),
                        _buildStatChip(
                          classification.ripeness == "fresh" ? "Fraîche" : "Périmée",
                          classification.ripeness == "fresh" ? PremiumTheme.primaryGreen : PremiumTheme.accentOrange,
                          classification.ripeness == "fresh" ? Icons.check_circle_rounded : Icons.warning_rounded,
                        ),
                      ],
                    ],
                  ),
                  if (hasDisease || isHealthy) ...[
                    const SizedBox(height: PremiumTheme.spacingS),
                    Container(
                      padding: const EdgeInsets.all(PremiumTheme.spacingS),
                      decoration: BoxDecoration(
                        gradient: isHealthy
                            ? PremiumTheme.successGradient
                            : PremiumTheme.dangerGradient,
                        borderRadius: BorderRadius.circular(PremiumTheme.radiusS),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isHealthy ? Icons.check_circle_rounded : Icons.warning_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: PremiumTheme.spacingXS),
                          Text(
                            isHealthy
                                ? 'Plante saine'
                                : 'Maladie: ${classification.disease!['disease']}',
                            style: PremiumTheme.caption.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PremiumTheme.spacingS,
        vertical: PremiumTheme.spacingXS,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(PremiumTheme.radiusS),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: PremiumTheme.spacingXS),
          Text(
            value,
            style: PremiumTheme.caption.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    ClassificationHistory classification,
    FirebaseService firebaseService,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PremiumTheme.radiusL),
        ),
        backgroundColor: Colors.white,
        title: Text('Supprimer', style: PremiumTheme.heading3),
        content: Text(
          'Êtes-vous sûr de vouloir supprimer cette classification?',
          style: PremiumTheme.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler', style: PremiumTheme.bodyLarge),
          ),
          TextButton(
            onPressed: () async {
              await firebaseService.deleteClassification(classification.id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Classification supprimée'),
                    backgroundColor: PremiumTheme.primaryGreen,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
                    ),
                  ),
                );
              }
            },
            child: Text(
              'Supprimer',
              style: PremiumTheme.bodyLarge.copyWith(color: PremiumTheme.accentRed),
            ),
          ),
        ],
      ),
    );
  }
}

