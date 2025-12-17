import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('À propos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Icon(Icons.apple, size: 80, color: Colors.green),
                  SizedBox(height: 16),
                  Text(
                    'SmartFruit',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('Version 1.0.0'),
                ],
              ),
            ),
          ),
          SizedBox(height: 24),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Description',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'SmartFruit est une application mobile intelligente qui permet de classifier des fruits à partir d\'images, détecter leur maturité, obtenir des informations nutritionnelles, des recettes de smoothie et des conseils de conservation.',
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fonctionnalités',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  _FeatureItem(icon: Icons.camera_alt, text: 'Classification de fruits'),
                  _FeatureItem(icon: Icons.eco, text: 'Détection de maturité'),
                  _FeatureItem(icon: Icons.mic, text: 'Assistant vocal intelligent'),
                  _FeatureItem(icon: Icons.restaurant, text: 'Informations nutritionnelles'),
                  _FeatureItem(icon: Icons.local_drink, text: 'Recettes de smoothie'),
                  _FeatureItem(icon: Icons.storage, text: 'Conseils de conservation'),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Technologies',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('• Flutter (Multi-plateforme)'),
                  Text('• TensorFlow Lite (Deep Learning)'),
                  Text('• Firebase (Authentification)'),
                  Text('• OpenAI/Gemini (Assistant vocal)'),
                  Text('• USDA API (Nutrition)'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.green),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }
}

