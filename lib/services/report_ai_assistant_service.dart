import 'dart:math';

/// AI assistant result for pre-submit report quality.
class ReportAssistantInsight {
  final int qualityScore;
  final double confidence;
  final int estimatedResolutionHours;
  final bool isReadyToSubmit;
  final List<String> strengths;
  final List<String> improvements;
  final String shortSummary;

  const ReportAssistantInsight({
    required this.qualityScore,
    required this.confidence,
    required this.estimatedResolutionHours,
    required this.isReadyToSubmit,
    required this.strengths,
    required this.improvements,
    required this.shortSummary,
  });
}

/// Local "AI-like" scoring model to improve report quality before submit.
/// Runs fully on-device and can be replaced later by a trained model/API.
class ReportAIAssistantService {
  const ReportAIAssistantService();

  ReportAssistantInsight analyze({
    required String description,
    required bool hasImage,
    required bool hasLocation,
    required String? categoryId,
    required String? priority,
    required int aiSuggestionCount,
    required bool hasSeverityAnalysis,
    required String? address,
  }) {
    final normalizedDescription = description.trim();
    final words = _countWords(normalizedDescription);
    var score = 22;

    final strengths = <String>[];
    final improvements = <String>[];

    // Description quality
    if (words >= 14) {
      score += 18;
      strengths.add('התיאור מפורט וברור');
    } else if (words >= 8) {
      score += 10;
      strengths.add('התיאור סביר ומובן');
      improvements.add('כדאי להוסיף עוד פרטים לזירוז הטיפול');
    } else {
      improvements.add('הוסיפו תיאור מפורט יותר (מה הבעיה, איפה בדיוק, ומה הסיכון)');
    }

    // Location quality
    if (hasLocation) {
      score += 14;
      strengths.add('המיקום סומן על המפה');
      if ((address ?? '').trim().length > 8) {
        score += 6;
        strengths.add('נמצאה כתובת יחסית מדויקת');
      } else {
        improvements.add('נסו למקם את הסמן בצורה מדויקת יותר');
      }
    } else {
      improvements.add('חובה לבחור מיקום כדי לאפשר טיפול');
    }

    // Visual evidence
    if (hasImage) {
      score += 14;
      strengths.add('צורפה תמונה שמחזקת את הדיווח');
    } else {
      improvements.add('מומלץ להוסיף תמונה ברורה להאצת האימות');
    }

    // Classification confidence
    if (categoryId != null && categoryId.isNotEmpty) {
      score += 10;
      strengths.add('נבחרה קטגוריה לדיווח');
    } else {
      improvements.add('בחרו קטגוריה מתאימה כדי להפנות לצוות הנכון');
    }

    // Priority setting
    if (priority != null && priority.isNotEmpty) {
      score += 8;
      strengths.add('הוגדרה רמת דחיפות');
    } else {
      improvements.add('בחרו רמת דחיפות מתאימה');
    }

    // AI signal strength
    if (aiSuggestionCount > 0) {
      score += min(6, aiSuggestionCount * 2);
      strengths.add('AI זיהה סימנים בתמונה');
    }
    if (hasSeverityAnalysis) {
      score += 8;
      strengths.add('בוצע ניתוח חומרה אוטומטי');
    }

    score = score.clamp(0, 100);
    final confidence = _estimateConfidence(
      hasImage: hasImage,
      hasLocation: hasLocation,
      words: words,
      aiSuggestionCount: aiSuggestionCount,
      hasSeverityAnalysis: hasSeverityAnalysis,
    );

    final estimatedHours = _estimateResolutionHours(
      qualityScore: score,
      priority: priority,
    );

    final isReady = score >= 72 && hasLocation && priority != null;
    final summary = _buildSummary(score, isReady, estimatedHours);

    return ReportAssistantInsight(
      qualityScore: score,
      confidence: confidence,
      estimatedResolutionHours: estimatedHours,
      isReadyToSubmit: isReady,
      strengths: strengths.take(3).toList(),
      improvements: improvements.take(4).toList(),
      shortSummary: summary,
    );
  }

  int _countWords(String text) {
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).where((w) => w.trim().isNotEmpty).length;
  }

  double _estimateConfidence({
    required bool hasImage,
    required bool hasLocation,
    required int words,
    required int aiSuggestionCount,
    required bool hasSeverityAnalysis,
  }) {
    double c = 0.45;
    if (hasImage) c += 0.12;
    if (hasLocation) c += 0.14;
    if (words >= 10) c += 0.10;
    if (aiSuggestionCount > 0) c += 0.09;
    if (hasSeverityAnalysis) c += 0.10;
    return c.clamp(0.0, 0.98);
  }

  int _estimateResolutionHours({
    required int qualityScore,
    required String? priority,
  }) {
    int base = 96;
    switch (priority) {
      case 'High':
        base = 18;
        break;
      case 'Medium':
        base = 48;
        break;
      case 'Low':
        base = 96;
        break;
      default:
        base = 72;
    }
    final qualityReduction = ((qualityScore / 100) * 24).round();
    return max(6, base - qualityReduction);
  }

  String _buildSummary(int score, bool ready, int etaHours) {
    if (ready) {
      return 'הדיווח נראה איכותי ומוכן לשליחה. זמן טיפול משוער: עד $etaHours שעות.';
    }
    if (score >= 55) {
      return 'הדיווח בכיוון טוב, אבל מומלץ לבצע עוד שיפור קטן לפני שליחה.';
    }
    return 'נדרש שיפור בפרטים כדי להגדיל את סיכויי הטיפול המהיר.';
  }
}
