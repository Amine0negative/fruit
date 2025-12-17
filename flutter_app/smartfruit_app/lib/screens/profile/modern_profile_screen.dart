import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/auth_service.dart';
import '../../services/firebase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/modern_card.dart';

class ModernProfileScreen extends StatelessWidget {
  const ModernProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final firebaseService = Provider.of<FirebaseService>(context);
    final user = authService.user;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primaryGreen.withOpacity(0.1),
            AppTheme.backgroundLight,
            Colors.white,
          ],
        ),
      ),
      child: StreamBuilder<List<ClassificationHistory>>(
        stream: firebaseService.getClassifications(),
        builder: (context, snapshot) {
          final classifications = snapshot.data ?? [];
          final totalScans = classifications.length;
          final healthyCount = classifications.where((c) =>
            c.ripeness == "fresh" &&
            (c.disease == null || 
             c.disease!['disease'] == null ||
             c.disease!['disease'].toString().toLowerCase().contains('healthy'))
          ).length;
          final diseasedCount = classifications.where((c) =>
            c.disease != null &&
            c.disease!['disease'] != null &&
            c.disease!['disease'] != 'unknown' &&
            !c.disease!.containsKey('error') &&
            !c.disease!['disease'].toString().toLowerCase().contains('healthy')
          ).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            child: Column(
              children: [
                const SizedBox(height: AppTheme.spacingL),
                _buildProfileHeader(user?.email ?? 'Non connecté')
                    .animate()
                    .fadeIn()
                    .scale(begin: const Offset(0.9, 0.9)),
                const SizedBox(height: AppTheme.spacingXL),
                _buildStatsSection(totalScans, healthyCount, diseasedCount)
                    .animate()
                    .fadeIn(delay: 100.ms)
                    .slideY(begin: 0.2),
                const SizedBox(height: AppTheme.spacingL),
                _buildUserInfoCard(user)
                    .animate()
                    .fadeIn(delay: 200.ms)
                    .slideY(begin: 0.2),
                const SizedBox(height: AppTheme.spacingL),
                _buildLogoutButton(context, authService)
                    .animate()
                    .fadeIn(delay: 300.ms)
                    .slideY(begin: 0.2),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(String email) {
    return ModernCard(
      gradient: AppTheme.primaryGradient,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 60,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            email,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection(int totalScans, int healthyCount, int diseasedCount) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Total Scans',
            totalScans.toString(),
            Icons.camera_alt_rounded,
            AppTheme.accentBlue,
          ),
        ),
        const SizedBox(width: AppTheme.spacingM),
        Expanded(
          child: _buildStatCard(
            'Sains',
            healthyCount.toString(),
            Icons.check_circle_rounded,
            AppTheme.primaryGreen,
          ),
        ),
        const SizedBox(width: AppTheme.spacingM),
        Expanded(
          child: _buildStatCard(
            'Malades',
            diseasedCount.toString(),
            Icons.warning_rounded,
            AppTheme.accentRed,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return ModernCard(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      margin: EdgeInsets.zero,
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingS),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            value,
            style: AppTheme.heading2.copyWith(color: color),
          ),
          const SizedBox(height: AppTheme.spacingXS),
          Text(
            label,
            style: AppTheme.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildUserInfoCard(user) {
    return ModernCard(
      child: Column(
        children: [
          _buildInfoRow(
            Icons.email_rounded,
            'Email',
            user?.email ?? 'N/A',
            AppTheme.accentBlue,
          ),
          const Divider(height: AppTheme.spacingXL),
          _buildInfoRow(
            Icons.verified_user_rounded,
            'Email vérifié',
            user?.emailVerified == true ? 'Oui' : 'Non',
            user?.emailVerified == true ? AppTheme.primaryGreen : AppTheme.accentOrange,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(AppTheme.spacingS),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: AppTheme.spacingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTheme.caption),
              const SizedBox(height: AppTheme.spacingXS),
              Text(value, style: AppTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthService authService) {
    return ModernCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showLogoutDialog(context, authService),
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          child: Container(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            decoration: BoxDecoration(
              gradient: AppTheme.dangerGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.logout_rounded, color: Colors.white),
                const SizedBox(width: AppTheme.spacingS),
                Text(
                  'Se déconnecter',
                  style: AppTheme.bodyLarge.copyWith(
                    color: Colors.white,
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

  void _showLogoutDialog(BuildContext context, AuthService authService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        ),
        title: const Text('Déconnexion', style: AppTheme.heading3),
        content: const Text(
          'Êtes-vous sûr de vouloir vous déconnecter?',
          style: AppTheme.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler', style: AppTheme.bodyLarge),
          ),
          TextButton(
            onPressed: () async {
              await authService.signOut();
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            child: Text(
              'Déconnexion',
              style: AppTheme.bodyLarge.copyWith(color: AppTheme.accentRed),
            ),
          ),
        ],
      ),
    );
  }
}

