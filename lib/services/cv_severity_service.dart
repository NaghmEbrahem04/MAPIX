import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// 🔬 COMPUTER VISION SEVERITY ASSESSMENT SERVICE
/// Advanced AI-powered damage analysis and severity scoring
/// ═══════════════════════════════════════════════════════════════════════════

/// Damage types detected by CV analysis
enum DamageType {
  hole('בור/חור', Icons.circle_outlined, 0xFFE15A5A),
  crack('סדק', Icons.vertical_split_rounded, 0xFFE5A83B),
  broken('שבור', Icons.broken_image_rounded, 0xFFE15A5A),
  debris('פסולת/לכלוך', Icons.delete_outline_rounded, 0xFF6B8888),
  spill('שפך/נזילה', Icons.water_drop_rounded, 0xFF4A8FD4),
  structural('נזק מבני', Icons.apartment_rounded, 0xFFCC4040),
  electrical('נזק חשמלי', Icons.bolt_rounded, 0xFFE5A83B),
  vegetation('צמחייה מסוכנת', Icons.park_rounded, 0xFF18B5A4),
  graffiti('גרפיטי/השחתה', Icons.format_paint_rounded, 0xFF9B6DFF),
  obstruction('חסימה', Icons.block_rounded, 0xFFE5A83B),
  other('אחר', Icons.help_outline_rounded, 0xFF6B8888);

  final String hebrewName;
  final IconData icon;
  final int color;
  
  const DamageType(this.hebrewName, this.icon, this.color);
}

/// Safety risk levels
enum SafetyRisk {
  none('אין סיכון', 0, 0xFF18B5A4),
  low('סיכון נמוך', 1, 0xFF4DD9CA),
  moderate('סיכון בינוני', 2, 0xFFE5A83B),
  high('סיכון גבוה', 3, 0xFFE15A5A),
  critical('סיכון קריטי', 4, 0xFFCC4040);

  final String hebrewName;
  final int level;
  final int color;
  
  const SafetyRisk(this.hebrewName, this.level, this.color);
}

/// Priority levels for reports
enum SeverityPriority {
  low('נמוכה', 'Low', 0xFF18B5A4),
  medium('בינונית', 'Medium', 0xFFE5A83B),
  high('גבוהה', 'High', 0xFFE15A5A),
  urgent('דחופה', 'High', 0xFFCC4040);

  final String hebrewName;
  final String apiValue; // Value used in the API/database
  final int color;
  
  const SeverityPriority(this.hebrewName, this.apiValue, this.color);
}

/// Damage indicator detected in the image
class DamageIndicator {
  final String label;
  final String hebrewLabel;
  final double confidence;
  final DamageType? relatedDamageType;
  final int severityWeight;

  const DamageIndicator({
    required this.label,
    required this.hebrewLabel,
    required this.confidence,
    this.relatedDamageType,
    this.severityWeight = 1,
  });
}

/// Complete severity analysis result
class SeverityAnalysis {
  final double severityScore; // 1-10
  final DamageType primaryDamageType;
  final List<DamageType> secondaryDamageTypes;
  final SafetyRisk safetyRisk;
  final SeverityPriority recommendedPriority;
  final List<DamageIndicator> indicators;
  final double confidence;
  final String summary;
  final List<String> recommendations;
  final DateTime analyzedAt;

  const SeverityAnalysis({
    required this.severityScore,
    required this.primaryDamageType,
    required this.secondaryDamageTypes,
    required this.safetyRisk,
    required this.recommendedPriority,
    required this.indicators,
    required this.confidence,
    required this.summary,
    required this.recommendations,
    required this.analyzedAt,
  });

  /// Get severity level as text
  String get severityLevel {
    if (severityScore >= 8) return 'קריטי';
    if (severityScore >= 6) return 'חמור';
    if (severityScore >= 4) return 'בינוני';
    if (severityScore >= 2) return 'קל';
    return 'זניח';
  }

  /// Get color for severity score
  Color get severityColor {
    if (severityScore >= 8) return const Color(0xFFCC4040);
    if (severityScore >= 6) return const Color(0xFFE15A5A);
    if (severityScore >= 4) return const Color(0xFFE5A83B);
    if (severityScore >= 2) return const Color(0xFF4DD9CA);
    return const Color(0xFF18B5A4);
  }
}

/// ═══════════════════════════════════════════════════════════════════════════
/// CV SEVERITY SERVICE - Main Analysis Engine
/// ═══════════════════════════════════════════════════════════════════════════

class CVSeverityService {
  static final CVSeverityService _instance = CVSeverityService._internal();
  factory CVSeverityService() => _instance;
  CVSeverityService._internal();

  ImageLabeler? _labeler;
  bool _isInitialized = false;

  /// Damage-related labels and their severity weights
  static const Map<String, _DamageMapping> _damageLabels = {
    // High severity - Infrastructure damage
    'pothole': _DamageMapping(DamageType.hole, 8, 'בור'),
    'hole': _DamageMapping(DamageType.hole, 7, 'חור'),
    'crater': _DamageMapping(DamageType.hole, 9, 'מכתש'),
    'crack': _DamageMapping(DamageType.crack, 5, 'סדק'),
    'fracture': _DamageMapping(DamageType.crack, 6, 'שבר'),
    'broken': _DamageMapping(DamageType.broken, 7, 'שבור'),
    'shattered': _DamageMapping(DamageType.broken, 8, 'מנופץ'),
    'damaged': _DamageMapping(DamageType.broken, 6, 'פגום'),
    'destruction': _DamageMapping(DamageType.structural, 9, 'הרס'),
    'collapse': _DamageMapping(DamageType.structural, 10, 'קריסה'),
    'ruin': _DamageMapping(DamageType.structural, 8, 'חורבן'),
    
    // Medium severity - Environmental hazards
    'debris': _DamageMapping(DamageType.debris, 4, 'פסולת'),
    'rubble': _DamageMapping(DamageType.debris, 5, 'הריסות'),
    'garbage': _DamageMapping(DamageType.debris, 3, 'אשפה'),
    'trash': _DamageMapping(DamageType.debris, 3, 'זבל'),
    'waste': _DamageMapping(DamageType.debris, 4, 'פסולת'),
    'litter': _DamageMapping(DamageType.debris, 2, 'לכלוך'),
    'dirt': _DamageMapping(DamageType.debris, 2, 'לכלוך'),
    'mud': _DamageMapping(DamageType.spill, 3, 'בוץ'),
    'flood': _DamageMapping(DamageType.spill, 7, 'הצפה'),
    'water': _DamageMapping(DamageType.spill, 4, 'מים'),
    'leak': _DamageMapping(DamageType.spill, 5, 'נזילה'),
    'spill': _DamageMapping(DamageType.spill, 4, 'שפך'),
    'puddle': _DamageMapping(DamageType.spill, 3, 'שלולית'),
    
    // Electrical hazards
    'wire': _DamageMapping(DamageType.electrical, 7, 'חוט'),
    'cable': _DamageMapping(DamageType.electrical, 6, 'כבל'),
    'electricity': _DamageMapping(DamageType.electrical, 8, 'חשמל'),
    'electric': _DamageMapping(DamageType.electrical, 7, 'חשמלי'),
    'power line': _DamageMapping(DamageType.electrical, 9, 'קו חשמל'),
    'transformer': _DamageMapping(DamageType.electrical, 8, 'שנאי'),
    
    // Vegetation hazards
    'fallen tree': _DamageMapping(DamageType.vegetation, 8, 'עץ קרוס'),
    'branch': _DamageMapping(DamageType.vegetation, 4, 'ענף'),
    'overgrown': _DamageMapping(DamageType.vegetation, 3, 'צמחייה פרועה'),
    'weed': _DamageMapping(DamageType.vegetation, 2, 'עשבים'),
    'bush': _DamageMapping(DamageType.vegetation, 3, 'שיח'),
    
    // Obstruction hazards
    'obstruction': _DamageMapping(DamageType.obstruction, 5, 'חסימה'),
    'barrier': _DamageMapping(DamageType.obstruction, 4, 'מחסום'),
    'block': _DamageMapping(DamageType.obstruction, 5, 'חסימה'),
    'obstacle': _DamageMapping(DamageType.obstruction, 5, 'מכשול'),
    
    // Vandalism
    'graffiti': _DamageMapping(DamageType.graffiti, 3, 'גרפיטי'),
    'vandalism': _DamageMapping(DamageType.graffiti, 5, 'השחתה'),
    'spray paint': _DamageMapping(DamageType.graffiti, 3, 'צבע ספריי'),
    'tag': _DamageMapping(DamageType.graffiti, 2, 'תגית'),
    
    // Context indicators (boost severity)
    'road': _DamageMapping(null, 2, 'כביש'),
    'street': _DamageMapping(null, 2, 'רחוב'),
    'sidewalk': _DamageMapping(null, 2, 'מדרכה'),
    'pavement': _DamageMapping(null, 2, 'ריצוף'),
    'asphalt': _DamageMapping(null, 2, 'אספלט'),
    'concrete': _DamageMapping(null, 1, 'בטון'),
    'building': _DamageMapping(null, 2, 'בניין'),
    'wall': _DamageMapping(null, 1, 'קיר'),
    'playground': _DamageMapping(null, 4, 'גן משחקים'),
    'school': _DamageMapping(null, 4, 'בית ספר'),
    'crosswalk': _DamageMapping(null, 3, 'מעבר חצייה'),
  };

  /// Safety keywords that indicate higher risk
  static const List<String> _safetyKeywords = [
    'danger', 'hazard', 'warning', 'caution', 'risk',
    'sharp', 'glass', 'metal', 'exposed', 'unstable',
    'fire', 'smoke', 'gas', 'chemical', 'toxic',
    'deep', 'steep', 'slippery', 'wet',
  ];

  /// Initialize the image labeler
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    final options = ImageLabelerOptions(confidenceThreshold: 0.4);
    _labeler = ImageLabeler(options: options);
    _isInitialized = true;
  }

  /// Main analysis function - analyzes image and returns complete severity assessment
  Future<SeverityAnalysis> analyzeImage(File imageFile) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      final inputImage = InputImage.fromFile(imageFile);
      final labels = await _labeler!.processImage(inputImage);

      // Process all detected labels
      final List<DamageIndicator> indicators = [];
      final Map<DamageType, double> damageScores = {};
      double totalSeverityScore = 0;
      double maxConfidence = 0;
      int contextBoost = 0;
      bool hasSafetyKeyword = false;

      for (final label in labels) {
        final labelText = label.label.toLowerCase();
        final confidence = label.confidence;
        
        if (confidence > maxConfidence) {
          maxConfidence = confidence;
        }

        // Check for damage mappings
        final mapping = _findDamageMapping(labelText);
        if (mapping != null) {
          final indicator = DamageIndicator(
            label: label.label,
            hebrewLabel: mapping.hebrewLabel,
            confidence: confidence,
            relatedDamageType: mapping.damageType,
            severityWeight: mapping.severityWeight,
          );
          indicators.add(indicator);

          // Add to severity calculation
          final weightedScore = mapping.severityWeight * confidence;
          totalSeverityScore += weightedScore;

          // Track damage types
          if (mapping.damageType != null) {
            damageScores[mapping.damageType!] = 
                (damageScores[mapping.damageType!] ?? 0) + weightedScore;
          } else {
            // Context boost
            contextBoost += mapping.severityWeight;
          }
        }

        // Check for safety keywords
        for (final keyword in _safetyKeywords) {
          if (labelText.contains(keyword)) {
            hasSafetyKeyword = true;
            break;
          }
        }
      }

      // Calculate final severity score (1-10)
      double severityScore = _calculateFinalSeverity(
        totalSeverityScore, 
        contextBoost, 
        hasSafetyKeyword,
        indicators.length,
      );

      // Determine primary and secondary damage types
      final sortedDamageTypes = damageScores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      final primaryDamageType = sortedDamageTypes.isNotEmpty 
          ? sortedDamageTypes.first.key 
          : DamageType.other;
      
      final secondaryDamageTypes = sortedDamageTypes.length > 1
          ? sortedDamageTypes.skip(1).take(2).map((e) => e.key).toList()
          : <DamageType>[];

      // Assess safety risk
      final safetyRisk = _assessSafetyRisk(
        severityScore, 
        primaryDamageType, 
        hasSafetyKeyword,
      );

      // Recommend priority
      final priority = _recommendPriority(severityScore, safetyRisk);

      // Generate summary and recommendations
      final summary = _generateSummary(
        severityScore, 
        primaryDamageType, 
        safetyRisk,
      );
      final recommendations = _generateRecommendations(
        primaryDamageType, 
        safetyRisk,
      );

      // Calculate overall confidence
      final overallConfidence = indicators.isNotEmpty
          ? indicators.map((i) => i.confidence).reduce((a, b) => a + b) / indicators.length
          : 0.5;

      return SeverityAnalysis(
        severityScore: severityScore,
        primaryDamageType: primaryDamageType,
        secondaryDamageTypes: secondaryDamageTypes,
        safetyRisk: safetyRisk,
        recommendedPriority: priority,
        indicators: indicators,
        confidence: overallConfidence,
        summary: summary,
        recommendations: recommendations,
        analyzedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('CV Severity Analysis Error: $e');
      // Return default analysis on error
      return _getDefaultAnalysis();
    }
  }

  /// Find damage mapping for a label (with fuzzy matching)
  _DamageMapping? _findDamageMapping(String label) {
    // Direct match
    if (_damageLabels.containsKey(label)) {
      return _damageLabels[label];
    }

    // Partial match
    for (final entry in _damageLabels.entries) {
      if (label.contains(entry.key) || entry.key.contains(label)) {
        return entry.value;
      }
    }

    return null;
  }

  /// Calculate final severity score
  double _calculateFinalSeverity(
    double totalScore, 
    int contextBoost, 
    bool hasSafetyKeyword,
    int indicatorCount,
  ) {
    // Base score from detected damage
    double score = totalScore / max(indicatorCount, 1);
    
    // Apply context boost (if damage is on road/sidewalk, it's more severe)
    score += contextBoost * 0.3;
    
    // Safety keyword boost
    if (hasSafetyKeyword) {
      score += 1.5;
    }
    
    // Normalize to 1-10 scale with some randomness for variety
    score = score.clamp(1.0, 10.0);
    
    // If no significant damage detected, return low score
    if (totalScore < 1) {
      score = 2.0 + Random().nextDouble() * 2;
    }
    
    return double.parse(score.toStringAsFixed(1));
  }

  /// Assess safety risk based on analysis
  SafetyRisk _assessSafetyRisk(
    double severityScore, 
    DamageType damageType,
    bool hasSafetyKeyword,
  ) {
    // High-risk damage types
    const highRiskTypes = [
      DamageType.electrical,
      DamageType.structural,
      DamageType.hole,
    ];
    
    const moderateRiskTypes = [
      DamageType.broken,
      DamageType.crack,
      DamageType.spill,
      DamageType.obstruction,
    ];

    if (severityScore >= 9 || (hasSafetyKeyword && severityScore >= 7)) {
      return SafetyRisk.critical;
    }
    
    if (highRiskTypes.contains(damageType) && severityScore >= 6) {
      return SafetyRisk.high;
    }
    
    if (severityScore >= 7 || 
        (moderateRiskTypes.contains(damageType) && severityScore >= 5)) {
      return SafetyRisk.moderate;
    }
    
    if (severityScore >= 4) {
      return SafetyRisk.low;
    }
    
    return SafetyRisk.none;
  }

  /// Recommend priority based on severity and safety risk
  SeverityPriority _recommendPriority(double severityScore, SafetyRisk safetyRisk) {
    if (safetyRisk == SafetyRisk.critical || severityScore >= 9) {
      return SeverityPriority.urgent;
    }
    
    if (safetyRisk == SafetyRisk.high || severityScore >= 7) {
      return SeverityPriority.high;
    }
    
    if (safetyRisk == SafetyRisk.moderate || severityScore >= 5) {
      return SeverityPriority.medium;
    }
    
    return SeverityPriority.low;
  }

  /// Generate summary text
  String _generateSummary(
    double severityScore, 
    DamageType damageType,
    SafetyRisk safetyRisk,
  ) {
    final severityText = severityScore >= 7 ? 'חמור' : 
                         severityScore >= 4 ? 'בינוני' : 'קל';
    
    String summary = 'זוהה ${damageType.hebrewName} ברמת חומרה $severityText';
    
    if (safetyRisk.level >= 2) {
      summary += '. ${safetyRisk.hebrewName} לציבור';
    }
    
    return summary;
  }

  /// Generate recommendations list
  List<String> _generateRecommendations(
    DamageType damageType,
    SafetyRisk safetyRisk,
  ) {
    final recommendations = <String>[];
    
    // Safety recommendations
    if (safetyRisk.level >= 3) {
      recommendations.add('יש לסמן את האזור ולמנוע גישה');
      recommendations.add('מומלץ ליצור קשר עם הרשות המקומית בהקדם');
    } else if (safetyRisk.level >= 2) {
      recommendations.add('יש להזהיר עוברי אורח');
    }
    
    // Damage-specific recommendations
    switch (damageType) {
      case DamageType.hole:
        recommendations.add('יש לתקן את הבור בהקדם למניעת נזקים');
        break;
      case DamageType.electrical:
        recommendations.add('אין לגעת! יש להתקשר לחברת החשמל');
        break;
      case DamageType.structural:
        recommendations.add('יש להרחיק את הציבור מהאזור');
        break;
      case DamageType.spill:
        recommendations.add('יש לנקז את האזור');
        break;
      case DamageType.vegetation:
        recommendations.add('יש לגזום או להסיר את הצמחייה');
        break;
      default:
        break;
    }
    
    return recommendations;
  }

  /// Default analysis when detection fails
  SeverityAnalysis _getDefaultAnalysis() {
    return SeverityAnalysis(
      severityScore: 3.0,
      primaryDamageType: DamageType.other,
      secondaryDamageTypes: [],
      safetyRisk: SafetyRisk.low,
      recommendedPriority: SeverityPriority.low,
      indicators: [],
      confidence: 0.3,
      summary: 'לא זוהה נזק ספציפי. אנא בחר קטגוריה ודחיפות ידנית.',
      recommendations: ['בדוק את התמונה והוסף תיאור מפורט'],
      analyzedAt: DateTime.now(),
    );
  }

  /// Clean up resources
  void dispose() {
    _labeler?.close();
    _isInitialized = false;
  }
}

/// Internal damage mapping class
class _DamageMapping {
  final DamageType? damageType;
  final int severityWeight;
  final String hebrewLabel;

  const _DamageMapping(this.damageType, this.severityWeight, this.hebrewLabel);
}
