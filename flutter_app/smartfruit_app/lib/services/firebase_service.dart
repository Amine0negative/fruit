import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ClassificationHistory {
  final String id;
  final String fruitName;
  final double confidence;
  final String? ripeness;
  final Map<String, dynamic>? disease;
  final DateTime timestamp;
  final String? imageUrl;
  final String? imagePath; // Local file path for displaying images

  ClassificationHistory({
    required this.id,
    required this.fruitName,
    required this.confidence,
    this.ripeness,
    this.disease,
    required this.timestamp,
    this.imageUrl,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      'fruitName': fruitName,
      'confidence': confidence,
      'ripeness': ripeness,
      'disease': disease,
      'timestamp': timestamp.toIso8601String(),
      'imageUrl': imageUrl,
      'imagePath': imagePath,
    };
  }

  factory ClassificationHistory.fromMap(String id, Map<String, dynamic> map) {
    return ClassificationHistory(
      id: id,
      fruitName: map['fruitName'] ?? '',
      confidence: (map['confidence'] ?? 0.0).toDouble(),
      ripeness: map['ripeness'],
      disease: map['disease'] != null ? Map<String, dynamic>.from(map['disease']) : null,
      timestamp: DateTime.parse(map['timestamp']),
      imageUrl: map['imageUrl'],
      imagePath: map['imagePath'],
    );
  }
}

class FirebaseService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> saveClassification(ClassificationHistory history) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('classifications')
        .add(history.toMap());
  }

  Stream<List<ClassificationHistory>> getClassifications() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('classifications')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ClassificationHistory.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<void> deleteClassification(String id) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('classifications')
        .doc(id)
        .delete();
  }
}

