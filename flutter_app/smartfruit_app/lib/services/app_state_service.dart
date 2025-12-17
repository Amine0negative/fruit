import 'package:flutter/foundation.dart';

class AppStateService extends ChangeNotifier {
  String? _currentFruit;
  Map<String, dynamic>? _lastClassificationResult;
  String? _lastRipeness;
  Map<String, dynamic>? _lastDiseaseResult;
  String? _lastAIResponse;

  String? get currentFruit => _currentFruit;
  Map<String, dynamic>? get lastClassificationResult => _lastClassificationResult;
  String? get lastRipeness => _lastRipeness;
  Map<String, dynamic>? get lastDiseaseResult => _lastDiseaseResult;
  String? get lastAIResponse => _lastAIResponse;

  void setClassificationResult({
    required String fruitName,
    required Map<String, dynamic> result,
    String? ripeness,
    Map<String, dynamic>? diseaseResult,
    String? aiResponse,
  }) {
    _currentFruit = fruitName;
    _lastClassificationResult = result;
    _lastRipeness = ripeness;
    _lastDiseaseResult = diseaseResult;
    if (aiResponse != null) {
      _lastAIResponse = aiResponse;
    }
    notifyListeners();
  }

  void clearClassificationResult() {
    _currentFruit = null;
    _lastClassificationResult = null;
    _lastRipeness = null;
    _lastDiseaseResult = null;
    notifyListeners();
  }

  // Get context for AI queries
  String getFruitContext() {
    if (_currentFruit == null) return '';
    String context = 'Contexte actuel: Nous parlons du fruit "$_currentFruit". ';
    if (_lastRipeness != null && _lastRipeness != 'unknown') {
      context += 'État: ${_lastRipeness == "fresh" ? "fraîche" : "périmée"}. ';
    }
    if (_lastDiseaseResult != null && 
        _lastDiseaseResult!['disease'] != null && 
        _lastDiseaseResult!['disease'] != 'unknown' &&
        !_lastDiseaseResult!.containsKey('error')) {
      context += 'Maladie détectée: ${_lastDiseaseResult!['disease']}. ';
    }
    return context;
  }
}

