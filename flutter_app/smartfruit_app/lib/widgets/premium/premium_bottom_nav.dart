import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/premium_theme.dart';

class PremiumBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const PremiumBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(PremiumTheme.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(PremiumTheme.radiusXL),
        boxShadow: PremiumTheme.elevatedShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PremiumTheme.radiusXL),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: PremiumTheme.primaryGreen,
          unselectedItemColor: PremiumTheme.textHint,
          selectedLabelStyle: PremiumTheme.caption.copyWith(
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: PremiumTheme.caption,
          items: [
            _buildNavItem(Icons.camera_alt_rounded, 'Scan', 0),
            _buildNavItem(Icons.chat_bubble_rounded, 'Assistant', 1),
            _buildNavItem(Icons.history_rounded, 'Historique', 2),
            _buildNavItem(Icons.person_rounded, 'Profil', 3),
          ],
        ),
      ),
    )
        .animate()
        .slideY(
          begin: 1.0,
          end: 0.0,
          duration: 400.ms,
          curve: Curves.easeOutCubic,
        );
  }

  BottomNavigationBarItem _buildNavItem(IconData icon, String label, int index) {
    final isSelected = currentIndex == index;
    return BottomNavigationBarItem(
      icon: Container(
        padding: const EdgeInsets.all(PremiumTheme.spacingS),
        decoration: BoxDecoration(
          gradient: isSelected ? PremiumTheme.primaryGradient : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
        ),
        child: Icon(
          icon,
          size: isSelected ? 26 : 22,
        )
            .animate(target: isSelected ? 1 : 0)
            .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0)),
      ),
      label: label,
    );
  }
}

