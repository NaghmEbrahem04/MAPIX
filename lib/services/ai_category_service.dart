import 'dart:io';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

/// AI-powered category detection service using Google ML Kit
/// Completely FREE - runs on device, works offline
class AICategoryService {
  static final AICategoryService _instance = AICategoryService._internal();
  factory AICategoryService() => _instance;
  AICategoryService._internal();

  ImageLabeler? _labeler;
  bool _isInitialized = false;

  /// Municipal report categories in Hebrew
  static const Map<String, CategoryInfo> categories = {
    'infrastructure': CategoryInfo(
      id: 'infrastructure',
      name: 'תשתיות',
      icon: '🚧',
      color: 0xFFFF6B6B,
    ),
    'cleanliness': CategoryInfo(
      id: 'cleanliness',
      name: 'ניקיון',
      icon: '🧹',
      color: 0xFF00A86B,
    ),
    'lighting': CategoryInfo(
      id: 'lighting',
      name: 'תאורה',
      icon: '💡',
      color: 0xFFFFB347,
    ),
    'vegetation': CategoryInfo(
      id: 'vegetation',
      name: 'צמחייה',
      icon: '🌳',
      color: 0xFF20B2AA,
    ),
    'abandoned_vehicle': CategoryInfo(
      id: 'abandoned_vehicle',
      name: 'רכב נטוש',
      icon: '🚗',
      color: 0xFF9B6DFF,
    ),
    'graffiti': CategoryInfo(
      id: 'graffiti',
      name: 'גרפיטי',
      icon: '🎨',
      color: 0xFFFF6B8A,
    ),
    'safety': CategoryInfo(
      id: 'safety',
      name: 'בטיחות',
      icon: '⚠️',
      color: 0xFFE74C3C,
    ),
    'other': CategoryInfo(
      id: 'other',
      name: 'אחר',
      icon: '📋',
      color: 0xFF8E8E93,
    ),
  };

  /// Mapping from ML Kit labels to municipal categories
  static const Map<String, String> _labelToCategoryMap = {
    // Infrastructure - תשתיות (expanded with damage indicators)
    'road': 'infrastructure',
    'street': 'infrastructure',
    'asphalt': 'infrastructure',
    'pavement': 'infrastructure',
    'sidewalk': 'infrastructure',
    'pothole': 'infrastructure',
    'crack': 'infrastructure',
    'concrete': 'infrastructure',
    'construction': 'infrastructure',
    'building': 'infrastructure',
    'wall': 'infrastructure',
    'fence': 'infrastructure',
    'bridge': 'infrastructure',
    'pipe': 'infrastructure',
    'manhole': 'infrastructure',
    'drain': 'infrastructure',
    'sewer': 'infrastructure',
    // Damage indicators for infrastructure
    'hole': 'infrastructure',
    'damage': 'infrastructure',
    'collapse': 'infrastructure',
    'foundation': 'infrastructure',
    'brick': 'infrastructure',
    'erosion': 'infrastructure',
    'sinkhole': 'infrastructure',
    'flood': 'infrastructure',
    'water damage': 'infrastructure',
    
    // Cleanliness - ניקיון (expanded)
    'garbage': 'cleanliness',
    'trash': 'cleanliness',
    'waste': 'cleanliness',
    'litter': 'cleanliness',
    'bin': 'cleanliness',
    'container': 'cleanliness',
    'debris': 'cleanliness',
    'dirt': 'cleanliness',
    'pollution': 'cleanliness',
    'plastic': 'cleanliness',
    'bottle': 'cleanliness',
    'bag': 'cleanliness',
    // New cleanliness indicators
    'spill': 'cleanliness',
    'oil': 'cleanliness',
    'stain': 'cleanliness',
    'dump': 'cleanliness',
    'mess': 'cleanliness',
    'refuse': 'cleanliness',
    'rubbish': 'cleanliness',
    'junk': 'cleanliness',
    
    // Lighting - תאורה (expanded)
    'light': 'lighting',
    'lamp': 'lighting',
    'streetlight': 'lighting',
    'pole': 'lighting',
    'bulb': 'lighting',
    'electric': 'lighting',
    'electricity': 'lighting',
    'wire': 'lighting',
    'cable': 'lighting',
    // New lighting indicators
    'dark': 'lighting',
    'shadow': 'lighting',
    'illumination': 'lighting',
    'lantern': 'lighting',
    'neon': 'lighting',
    'fixture': 'lighting',
    
    // Vegetation - צמחייה (expanded)
    'tree': 'vegetation',
    'plant': 'vegetation',
    'grass': 'vegetation',
    'garden': 'vegetation',
    'leaf': 'vegetation',
    'branch': 'vegetation',
    'bush': 'vegetation',
    'flower': 'vegetation',
    'hedge': 'vegetation',
    'park': 'vegetation',
    'green': 'vegetation',
    'nature': 'vegetation',
    // New vegetation indicators
    'overgrown': 'vegetation',
    'weed': 'vegetation',
    'root': 'vegetation',
    'fallen tree': 'vegetation',
    'dead tree': 'vegetation',
    'dry': 'vegetation',
    'foliage': 'vegetation',
    
    // Abandoned Vehicle - רכב נטוש (expanded)
    'car': 'abandoned_vehicle',
    'vehicle': 'abandoned_vehicle',
    'automobile': 'abandoned_vehicle',
    'truck': 'abandoned_vehicle',
    'motorcycle': 'abandoned_vehicle',
    'wheel': 'abandoned_vehicle',
    'tire': 'abandoned_vehicle',
    'parking': 'abandoned_vehicle',
    // New vehicle indicators
    'rust': 'abandoned_vehicle',
    'wreck': 'abandoned_vehicle',
    'scooter': 'abandoned_vehicle',
    'bicycle': 'abandoned_vehicle',
    'bike': 'abandoned_vehicle',
    'trailer': 'abandoned_vehicle',
    
    // Graffiti - גרפיטי (expanded)
    'graffiti': 'graffiti',
    'paint': 'graffiti',
    'spray': 'graffiti',
    'art': 'graffiti',
    'drawing': 'graffiti',
    'mural': 'graffiti',
    'vandalism': 'graffiti',
    'writing': 'graffiti',
    'text': 'graffiti',
    // New graffiti indicators
    'tag': 'graffiti',
    'marker': 'graffiti',
    'scribble': 'graffiti',
    'defacement': 'graffiti',
    
    // Safety - בטיחות (expanded with severity indicators)
    'danger': 'safety',
    'hazard': 'safety',
    'warning': 'safety',
    'sign': 'safety',
    'broken': 'safety',
    'damaged': 'safety',
    'sharp': 'safety',
    'glass': 'safety',
    'metal': 'safety',
    // New safety indicators
    'exposed': 'safety',
    'unstable': 'safety',
    'falling': 'safety',
    'loose': 'safety',
    'barrier': 'safety',
    'railing': 'safety',
    'stairs': 'safety',
    'step': 'safety',
    'obstacle': 'safety',
    'blockage': 'safety',
  };

  /// Initialize the image labeler
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    final options = ImageLabelerOptions(confidenceThreshold: 0.5);
    _labeler = ImageLabeler(options: options);
    _isInitialized = true;
  }

  /// Analyze image and return category suggestions
  Future<List<CategorySuggestion>> analyzeImage(File imageFile) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      final inputImage = InputImage.fromFile(imageFile);
      final labels = await _labeler!.processImage(inputImage);

      // Map labels to categories and aggregate confidence
      final Map<String, double> categoryScores = {};
      final Map<String, List<String>> categoryLabels = {};

      for (final label in labels) {
        final labelText = label.label.toLowerCase();
        final categoryId = _findCategory(labelText);
        
        if (categoryId != null) {
          categoryScores[categoryId] = 
              (categoryScores[categoryId] ?? 0) + label.confidence;
          categoryLabels[categoryId] ??= [];
          categoryLabels[categoryId]!.add(label.label);
        }
      }

      // Sort by confidence and return top suggestions
      final suggestions = categoryScores.entries
          .map((entry) {
            final confidence = (entry.value * 100).clamp(0.0, 99.0);
            return CategorySuggestion(
              category: categories[entry.key]!,
              confidence: confidence,
              detectedLabels: categoryLabels[entry.key] ?? [],
            );
          })
          .toList()
        ..sort((a, b) => b.confidence.compareTo(a.confidence));

      // Return top 3 suggestions, or add "other" if empty
      if (suggestions.isEmpty) {
        return [
          CategorySuggestion(
            category: categories['other']!,
            confidence: 50.0,
            detectedLabels: [],
          ),
        ];
      }

      return suggestions.take(3).toList();
    } catch (e) {
      print('AI Analysis Error: $e');
      // Return default suggestion on error
      return [
        CategorySuggestion(
          category: categories['other']!,
          confidence: 50.0,
          detectedLabels: [],
        ),
      ];
    }
  }

  /// Find category from label using fuzzy matching
  String? _findCategory(String label) {
    // Direct match
    if (_labelToCategoryMap.containsKey(label)) {
      return _labelToCategoryMap[label];
    }

    // Partial match
    for (final entry in _labelToCategoryMap.entries) {
      if (label.contains(entry.key) || entry.key.contains(label)) {
        return entry.value;
      }
    }

    return null;
  }

  /// Clean up resources
  void dispose() {
    _labeler?.close();
    _isInitialized = false;
  }
}

/// Category information
class CategoryInfo {
  final String id;
  final String name;
  final String icon;
  final int color;

  const CategoryInfo({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

/// Category suggestion with confidence score
class CategorySuggestion {
  final CategoryInfo category;
  final double confidence;
  final List<String> detectedLabels;

  const CategorySuggestion({
    required this.category,
    required this.confidence,
    required this.detectedLabels,
  });
}

