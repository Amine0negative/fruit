import 'package:flutter/material.dart';
import '../services/nutrition_service.dart';
import 'dart:convert';
import 'package:flutter/services.dart';

class FruitResultCard extends StatefulWidget {
  final String fruitName;
  final double confidence;
  final String? ripeness;
  final Map<String, dynamic>? disease;
  final String imagePath;
  final int? processingTime;

  const FruitResultCard({
    super.key,
    required this.fruitName,
    required this.confidence,
    this.ripeness,
    this.disease,
    required this.imagePath,
    this.processingTime,
  });

  @override
  State<FruitResultCard> createState() => _FruitResultCardState();
}

class _FruitResultCardState extends State<FruitResultCard> {
  Map<String, dynamic>? _nutritionData;
  List<Map<String, dynamic>>? _smoothieRecipes;
  Map<String, dynamic>? _storageTips;
  bool _loadingNutrition = false;
  bool _loadingRecipes = false;
  bool _loadingStorage = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    _loadNutrition();
    _loadSmoothieRecipes();
    _loadStorageTips();
  }

  Future<void> _loadNutrition() async {
    setState(() => _loadingNutrition = true);
    try {
      // Always try local data first (more reliable)
      final nutritionService = NutritionService();
      var data = nutritionService.getLocalNutritionInfo(widget.fruitName);
      
      // If local data has error, try USDA API
      if (data.containsKey('error')) {
        try {
          final apiData = await nutritionService.getNutritionInfo(widget.fruitName);
          if (!apiData.containsKey('error')) {
            data = apiData;
          }
        } catch (e) {
          print('USDA API error: $e');
        }
      }
      
      // Convert nutrients format if from API
      if (data.containsKey('nutrients') && data['nutrients'] is Map) {
        final nutrients = data['nutrients'] as Map<String, dynamic>;
        // Convert to simple format
        data = {
          ...data,
          'calories': nutrients['Energy']?['value'] ?? nutrients['Calories']?['value'] ?? 0,
          'vitaminC': nutrients['Vitamin C, total ascorbic acid']?['value'] ?? nutrients['Vitamin C']?['value'] ?? 0,
          'fiber': nutrients['Fiber, total dietary']?['value'] ?? nutrients['Fiber']?['value'] ?? 0,
          'sugar': nutrients['Sugars, total including NLEA']?['value'] ?? nutrients['Sugar']?['value'] ?? 0,
          'protein': nutrients['Protein']?['value'] ?? 0,
          'fat': nutrients['Total lipid (fat)']?['value'] ?? nutrients['Fat']?['value'] ?? 0,
          'carbs': nutrients['Carbohydrate, by difference']?['value'] ?? nutrients['Carbs']?['value'] ?? 0,
        };
      }
      
      setState(() {
        _nutritionData = data;
        _loadingNutrition = false;
      });
    } catch (e) {
      print('Nutrition loading error: $e');
      // Fallback to basic local data
      final nutritionService = NutritionService();
      final localData = nutritionService.getLocalNutritionInfo(widget.fruitName);
      setState(() {
        _nutritionData = localData;
        _loadingNutrition = false;
      });
    }
  }

  Future<void> _loadSmoothieRecipes() async {
    setState(() => _loadingRecipes = true);
    try {
      final String jsonString = await rootBundle.loadString('data/smoothie_recipes.json');
      final Map<String, dynamic> recipes = json.decode(jsonString);
      
      // Find recipes for this fruit (normalize name)
      final normalizedName = widget.fruitName.toLowerCase().split(' ')[0];
      if (recipes.containsKey(normalizedName)) {
        setState(() {
          _smoothieRecipes = List<Map<String, dynamic>>.from(recipes[normalizedName]);
          _loadingRecipes = false;
        });
      } else {
        setState(() => _loadingRecipes = false);
      }
    } catch (e) {
      setState(() => _loadingRecipes = false);
    }
  }

  Future<void> _loadStorageTips() async {
    setState(() => _loadingStorage = true);
    try {
      final String jsonString = await rootBundle.loadString('data/storage_tips.json');
      final Map<String, dynamic> tips = json.decode(jsonString);
      
      final normalizedName = widget.fruitName.toLowerCase().split(' ')[0];
      if (tips.containsKey(normalizedName)) {
        setState(() {
          _storageTips = tips[normalizedName];
          _loadingStorage = false;
        });
      } else {
        setState(() => _loadingStorage = false);
      }
    } catch (e) {
      setState(() => _loadingStorage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.green[50]!,
                Colors.white,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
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
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.apple, size: 32, color: Colors.green),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.fruitName,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.trending_up, size: 16, color: Colors.green[700]),
                            const SizedBox(width: 4),
                            Text(
                              'Confiance: ${(widget.confidence * 100).toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (widget.processingTime != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.timer, size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                'Temps de traitement: ${widget.processingTime}ms',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (widget.ripeness != null && widget.ripeness != 'unknown') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.ripeness == "fresh" 
                        ? Colors.green[100] 
                        : Colors.orange[100],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: widget.ripeness == "fresh" 
                          ? Colors.green[300]! 
                          : Colors.orange[300]!,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.ripeness == "fresh" ? Icons.check_circle : Icons.warning,
                        size: 18,
                        color: widget.ripeness == "fresh" 
                            ? Colors.green[700] 
                            : Colors.orange[700],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'État: ${widget.ripeness == "fresh" ? "Fraîche" : "Périmée"}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: widget.ripeness == "fresh" 
                              ? Colors.green[900] 
                              : Colors.orange[900],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (widget.disease != null && widget.disease!['disease'] != 'unknown' && !widget.disease!.containsKey('error')) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                        ? Colors.green[100] 
                        : Colors.red[100],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                          ? Colors.green[300]! 
                          : Colors.red[300]!,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                            ? Icons.check_circle 
                            : Icons.warning,
                        size: 18,
                        color: widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                            ? Colors.green[700] 
                            : Colors.red[700],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Maladie: ${widget.disease!['disease']} (${(widget.disease!['confidence'] * 100).toStringAsFixed(1)}%)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                              ? Colors.green[900] 
                              : Colors.red[900],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Nutrition Information - Modern Design
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: ExpansionTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.restaurant_menu, color: Colors.orange),
            ),
            title: const Text(
              'Informations nutritionnelles',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            children: [
              if (_loadingNutrition)
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_nutritionData != null && !_nutritionData!.containsKey('error'))
                Container(
                  padding: const EdgeInsets.all(20.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.orange[50]!,
                        Colors.white,
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Show description if available
                      if (_nutritionData!.containsKey('description'))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            '${_nutritionData!['description']} (per 100g)',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      // Grid layout for nutrition facts
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 2.5,
                        children: [
                          // Check both direct keys and nested nutrients
                          if (_nutritionData!.containsKey('calories') || 
                              (_nutritionData!.containsKey('nutrients') && 
                               _nutritionData!['nutrients'] is Map &&
                               (_nutritionData!['nutrients'] as Map).containsKey('Energy')))
                            _buildModernNutritionCard(
                              'Calories',
                              _nutritionData!.containsKey('calories') 
                                  ? '${_nutritionData!['calories']}'
                                  : '${(_nutritionData!['nutrients'] as Map)['Energy']?['value'] ?? 0}',
                              'kcal',
                              Icons.local_fire_department,
                              Colors.red[400]!,
                            ),
                          if (_nutritionData!.containsKey('vitaminC') ||
                              (_nutritionData!.containsKey('nutrients') && 
                               _nutritionData!['nutrients'] is Map &&
                               (_nutritionData!['nutrients'] as Map).containsKey('Vitamin C, total ascorbic acid')))
                            _buildModernNutritionCard(
                              'Vitamine C',
                              _nutritionData!.containsKey('vitaminC')
                                  ? '${_nutritionData!['vitaminC']}'
                                  : '${(_nutritionData!['nutrients'] as Map)['Vitamin C, total ascorbic acid']?['value'] ?? 0}',
                              'mg',
                              Icons.eco,
                              Colors.green[400]!,
                            ),
                          if (_nutritionData!.containsKey('fiber') ||
                              (_nutritionData!.containsKey('nutrients') && 
                               _nutritionData!['nutrients'] is Map &&
                               (_nutritionData!['nutrients'] as Map).containsKey('Fiber, total dietary')))
                            _buildModernNutritionCard(
                              'Fibres',
                              _nutritionData!.containsKey('fiber')
                                  ? '${_nutritionData!['fiber']}'
                                  : '${(_nutritionData!['nutrients'] as Map)['Fiber, total dietary']?['value'] ?? 0}',
                              'g',
                              Icons.grass,
                              Colors.brown[400]!,
                            ),
                          if (_nutritionData!.containsKey('sugar') ||
                              (_nutritionData!.containsKey('nutrients') && 
                               _nutritionData!['nutrients'] is Map &&
                               (_nutritionData!['nutrients'] as Map).containsKey('Sugars, total including NLEA')))
                            _buildModernNutritionCard(
                              'Sucre',
                              _nutritionData!.containsKey('sugar')
                                  ? '${_nutritionData!['sugar']}'
                                  : '${(_nutritionData!['nutrients'] as Map)['Sugars, total including NLEA']?['value'] ?? 0}',
                              'g',
                              Icons.cake,
                              Colors.pink[300]!,
                            ),
                        ],
                      ),
                      // Additional nutrition info if available
                      if (_nutritionData!.containsKey('protein') ||
                          _nutritionData!.containsKey('fat') ||
                          _nutritionData!.containsKey('carbs') ||
                          (_nutritionData!.containsKey('nutrients') && _nutritionData!['nutrients'] is Map))
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (_nutritionData!.containsKey('protein'))
                                _buildNutritionChip('Protéines', '${_nutritionData!['protein']} g', Colors.blue),
                              if (_nutritionData!.containsKey('fat'))
                                _buildNutritionChip('Lipides', '${_nutritionData!['fat']} g', Colors.amber),
                              if (_nutritionData!.containsKey('carbs'))
                                _buildNutritionChip('Glucides', '${_nutritionData!['carbs']} g', Colors.purple),
                            ],
                          ),
                        ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Icon(Icons.info_outline, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text(
                        'Données nutritionnelles non disponibles',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Smoothie Recipes
        if (_smoothieRecipes != null && _smoothieRecipes!.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ExpansionTile(
              leading: const Icon(Icons.local_drink),
              title: const Text('Recettes de smoothie'),
              children: [
                ..._smoothieRecipes!.map((recipe) => ListTile(
                      title: Text(recipe['name'] ?? ''),
                      subtitle: Text('${recipe['prep_time'] ?? ''} • ${recipe['calories'] ?? ''} kcal'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => _showRecipeDetails(recipe),
                    )),
              ],
            ),
          ),
        const SizedBox(height: 8),
        // Disease Information (only show if disease detection is enabled)
        if (widget.disease != null && widget.disease!['disease'] != 'unknown' && !widget.disease!.containsKey('error'))
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ExpansionTile(
              leading: Icon(
                widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                    ? Icons.check_circle 
                    : Icons.warning,
                color: widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                    ? Colors.green 
                    : Colors.red,
              ),
              title: Text(
                widget.disease!['disease'].toString().toLowerCase().contains('healthy') 
                    ? 'Plante saine' 
                    : 'Détection de maladie',
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Maladie détectée: ${widget.disease!['disease']}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Confiance: ${(widget.disease!['confidence'] * 100).toStringAsFixed(1)}%',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      if (widget.disease!['top3'] != null) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Top 3 prédictions:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...(widget.disease!['top3'] as List).map((pred) => Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(pred['class'] ?? ''),
                                  Text(
                                    '${(pred['confidence'] * 100).toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        // Storage Tips
        if (_storageTips != null)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ExpansionTile(
              leading: const Icon(Icons.storage),
              title: const Text('Conseils de conservation'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_storageTips!.containsKey('storage_method'))
                        _buildInfoRow('Méthode', _storageTips!['storage_method']),
                      if (_storageTips!.containsKey('temperature'))
                        _buildInfoRow('Température', _storageTips!['temperature']),
                      if (_storageTips!.containsKey('shelf_life'))
                        _buildInfoRow('Durée de conservation', _storageTips!['shelf_life']),
                      if (_storageTips!.containsKey('tips'))
                        ...(_storageTips!['tips'] as List).map((tip) => Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.check_circle, size: 16, color: Colors.green),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(tip)),
                                ],
                              ),
                            )),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildNutritionRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildModernNutritionCard(String label, String value, String unit, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              children: [
                TextSpan(text: value),
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _showRecipeDetails(Map<String, dynamic> recipe) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(recipe['name'] ?? ''),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (recipe['ingredients'] != null) ...[
                const Text('Ingrédients:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...(recipe['ingredients'] as List).map((ing) => Text('• $ing')),
                const SizedBox(height: 16),
              ],
              if (recipe['instructions'] != null) ...[
                const Text('Instructions:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(recipe['instructions'] ?? ''),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}

