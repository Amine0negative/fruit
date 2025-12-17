import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firebase_service.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseService = Provider.of<FirebaseService>(context);

    return StreamBuilder<List<ClassificationHistory>>(
      stream: firebaseService.getClassifications(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Erreur: ${snapshot.error}'));
        }

        final classifications = snapshot.data ?? [];

        if (classifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 80, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'Aucun historique',
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: classifications.length,
          itemBuilder: (context, index) {
            final classification = classifications[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const Icon(Icons.apple, color: Colors.green),
                title: Text(
                  classification.fruitName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Confiance: ${(classification.confidence * 100).toStringAsFixed(1)}%',
                    ),
                    if (classification.ripeness != null)
                      Text(
                        'État: ${classification.ripeness == "fresh" ? "Fraîche" : "Périmée"}',
                      ),
                    if (classification.disease != null && 
                        classification.disease!['disease'] != 'unknown' && 
                        !classification.disease!.containsKey('error'))
                      Text(
                        'Maladie: ${classification.disease!['disease']}',
                        style: TextStyle(
                          color: classification.disease!['disease'].toString().toLowerCase().contains('healthy') 
                              ? Colors.green 
                              : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(classification.timestamp),
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    await firebaseService.deleteClassification(classification.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Supprimé')),
                      );
                    }
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}

