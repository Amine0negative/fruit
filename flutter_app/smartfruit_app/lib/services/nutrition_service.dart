import 'package:http/http.dart' as http;
import 'dart:convert';

class NutritionService {
  // USDA FoodData Central API
  final String baseUrl = 'https://api.nal.usda.gov/fdc/v1';
  final String? apiKey; // Optional - can work without API key for basic searches

  NutritionService({this.apiKey});

  // Get API key from environment or use default
  // Default API key provided by user
  String get _apiKey => apiKey ?? 'wG9vGfphiorcdO0gg3QQnafJJ928E4BjLwcN5rkb';

  Future<Map<String, dynamic>> getNutritionInfo(String foodName) async {
    try {
      // Try USDA API first (API key is set by default)
      if (_apiKey.isNotEmpty && _apiKey != 'DEMO_KEY') {
        try {
          final searchUrl = Uri.parse('$baseUrl/foods/search?query=$foodName&api_key=$_apiKey&pageSize=5');
          final searchResponse = await http.get(searchUrl);

          if (searchResponse.statusCode == 200) {
            final searchData = json.decode(searchResponse.body);
            if (searchData['foods'] != null && (searchData['foods'] as List).isNotEmpty) {
              // Get first result's FDC ID
              final fdcId = searchData['foods'][0]['fdcId'];

              // Get detailed nutrition info
              final detailUrl = Uri.parse('$baseUrl/food/$fdcId?api_key=$_apiKey');
              final detailResponse = await http.get(detailUrl);

              if (detailResponse.statusCode == 200) {
                final detailData = json.decode(detailResponse.body);
                return _parseNutritionData(detailData);
              }
            }
          }
        } catch (e) {
          print('USDA API error: $e');
          // Fall through to local data
        }
      }

      // Fallback to local data
      return getLocalNutritionInfo(foodName);
    } catch (e) {
      return {'error': 'Error: $e'};
    }
  }

  Map<String, dynamic> _parseNutritionData(Map<String, dynamic> data) {
    final nutrients = <String, dynamic>{};

    if (data['foodNutrients'] != null) {
      for (var nutrient in data['foodNutrients']) {
        final name = nutrient['nutrient']?['name'];
        final value = nutrient['amount'];
        final unit = nutrient['nutrient']?['unitName'];

        if (name != null && value != null) {
          nutrients[name] = {'value': value, 'unit': unit ?? ''};
        }
      }
    }

    return {
      'description': data['description'] ?? 'Unknown',
      'nutrients': nutrients,
      'servingSize': data['servingSize'] ?? 100,
      'servingSizeUnit': data['servingSizeUnit'] ?? 'g',
    };
  }

  // Fallback: Use local data if API fails
  Map<String, dynamic> getLocalNutritionInfo(String fruitName) {
    final normalizedName = fruitName.toLowerCase().replaceAll('_', ' ').split(' ')[0];
    
    final localData = {
      'apple': {
        'description': 'Apple',
        'calories': 52,
        'vitaminC': 4.6,
        'fiber': 2.4,
        'sugar': 10.4,
        'vitaminA': 54,
        'potassium': 107,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'banana': {
        'description': 'Banana',
        'calories': 89,
        'vitaminC': 8.7,
        'fiber': 2.6,
        'sugar': 12.2,
        'vitaminA': 64,
        'potassium': 358,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'orange': {
        'description': 'Orange',
        'calories': 47,
        'vitaminC': 53.2,
        'fiber': 2.4,
        'sugar': 9.4,
        'vitaminA': 225,
        'potassium': 181,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'tomato': {
        'description': 'Tomato',
        'calories': 18,
        'vitaminC': 13.7,
        'fiber': 1.2,
        'sugar': 2.6,
        'vitaminA': 833,
        'potassium': 237,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'grape': {
        'description': 'Grapes',
        'calories': 69,
        'vitaminC': 3.2,
        'fiber': 0.9,
        'sugar': 16.3,
        'vitaminA': 66,
        'potassium': 191,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'mango': {
        'description': 'Mango',
        'calories': 60,
        'vitaminC': 36.4,
        'fiber': 1.6,
        'sugar': 13.7,
        'vitaminA': 1082,
        'potassium': 168,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'strawberry': {
        'description': 'Strawberry',
        'calories': 32,
        'vitaminC': 58.8,
        'fiber': 2.0,
        'sugar': 4.9,
        'vitaminA': 12,
        'potassium': 153,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'watermelon': {
        'description': 'Watermelon',
        'calories': 30,
        'vitaminC': 8.1,
        'fiber': 0.4,
        'sugar': 6.2,
        'vitaminA': 569,
        'potassium': 112,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'pineapple': {
        'description': 'Pineapple',
        'calories': 50,
        'vitaminC': 47.8,
        'fiber': 1.4,
        'sugar': 9.9,
        'vitaminA': 58,
        'potassium': 109,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
      'kiwi': {
        'description': 'Kiwi',
        'calories': 61,
        'vitaminC': 92.7,
        'fiber': 3.0,
        'sugar': 9.0,
        'vitaminA': 87,
        'potassium': 312,
        'servingSize': 100,
        'servingSizeUnit': 'g',
      },
    };

    final data = localData[normalizedName];
    if (data != null) {
      return {
        'description': data['description'],
        'nutrients': {
          'Energy': {'value': data['calories'], 'unit': 'kcal'},
          'Vitamin C, total ascorbic acid': {'value': data['vitaminC'], 'unit': 'mg'},
          'Fiber, total dietary': {'value': data['fiber'], 'unit': 'g'},
          'Sugars, total including NLEA': {'value': data['sugar'], 'unit': 'g'},
          'Vitamin A, RAE': {'value': data['vitaminA'], 'unit': 'µg'},
          'Potassium, K': {'value': data['potassium'], 'unit': 'mg'},
        },
        'servingSize': data['servingSize'],
        'servingSizeUnit': data['servingSizeUnit'],
      };
    }
    
    return {'error': 'Nutrition data not available for $fruitName'};
  }
}

