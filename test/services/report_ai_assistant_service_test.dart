import 'package:flutter_test/flutter_test.dart';
import 'package:report_app/services/report_ai_assistant_service.dart';

void main() {
  group('ReportAIAssistantService', () {
    const service = ReportAIAssistantService();

    test('returns high score for complete report', () {
      final result = service.analyze(
        description:
            'קיים בור עמוק בכביש הראשי סמוך למעבר חציה, רכבים בולמים בפתאומיות ויש סכנת תאונה.',
        hasImage: true,
        hasLocation: true,
        categoryId: 'infrastructure',
        priority: 'High',
        aiSuggestionCount: 2,
        hasSeverityAnalysis: true,
        address: 'דרך מצדה 10, באר שבע',
      );

      expect(result.qualityScore, greaterThanOrEqualTo(72));
      expect(result.isReadyToSubmit, isTrue);
      expect(result.strengths, isNotEmpty);
    });

    test('returns lower score and improvements for missing fields', () {
      final result = service.analyze(
        description: 'יש בעיה',
        hasImage: false,
        hasLocation: false,
        categoryId: null,
        priority: null,
        aiSuggestionCount: 0,
        hasSeverityAnalysis: false,
        address: null,
      );

      expect(result.qualityScore, lessThan(72));
      expect(result.isReadyToSubmit, isFalse);
      expect(result.improvements, isNotEmpty);
    });

    test('confidence always stays in valid range', () {
      final result = service.analyze(
        description: 'בור קטן ליד תחנה מרכזית',
        hasImage: true,
        hasLocation: false,
        categoryId: 'infrastructure',
        priority: 'Medium',
        aiSuggestionCount: 3,
        hasSeverityAnalysis: false,
        address: null,
      );

      expect(result.confidence, greaterThanOrEqualTo(0));
      expect(result.confidence, lessThanOrEqualTo(0.98));
    });

    test('ETA is lower for high priority than low priority', () {
      final high = service.analyze(
        description: 'מפגע מסוכן ליד מעבר חציה',
        hasImage: true,
        hasLocation: true,
        categoryId: 'safety',
        priority: 'High',
        aiSuggestionCount: 1,
        hasSeverityAnalysis: true,
        address: 'העצמאות 1, באר שבע',
      );

      final low = service.analyze(
        description: 'צריך ניקוי פסולת קטנה',
        hasImage: false,
        hasLocation: true,
        categoryId: 'cleanliness',
        priority: 'Low',
        aiSuggestionCount: 0,
        hasSeverityAnalysis: false,
        address: 'העצמאות 1, באר שבע',
      );

      expect(high.estimatedResolutionHours, lessThan(low.estimatedResolutionHours));
    });
  });
}

