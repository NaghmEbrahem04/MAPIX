import 'package:flutter_test/flutter_test.dart';
import 'package:report_app/services/report_composer_service.dart';

void main() {
  group('ReportComposerService', () {
    const service = ReportComposerService();

    test('creates structured draft from short description', () {
      final draft = service.compose(
        userText: 'יש בור גדול בכביש ליד בית ספר',
        address: 'רחוב רגר 1, באר שבע',
        categoryId: 'infrastructure',
        priority: 'High',
        hasImage: true,
      );

      expect(draft.composedText, contains('מה:'));
      expect(draft.composedText, contains('איפה: רחוב רגר 1, באר שבע'));
      expect(draft.composedText, contains('דחיפות: High'));
      expect(draft.followUpQuestions.length, lessThanOrEqualTo(6));
    });

    test('asks follow-up questions when details are missing', () {
      final draft = service.compose(
        userText: '',
        address: null,
        categoryId: null,
        priority: null,
        hasImage: false,
      );

      expect(draft.followUpQuestions, isNotEmpty);
      expect(
        draft.followUpQuestions.any((q) => q.contains('איפה בדיוק')),
        isTrue,
      );
      expect(
        draft.followUpQuestions.any((q) => q.contains('תמונה')),
        isTrue,
      );
    });

    test('includes structured section headers always', () {
      final draft = service.compose(
        userText: 'תאורה לא עובדת',
        address: null,
        categoryId: null,
        priority: null,
        hasImage: false,
      );

      expect(draft.composedText, contains('מה:'));
      expect(draft.composedText, contains('איפה:'));
      expect(draft.composedText, contains('מתי:'));
      expect(draft.composedText, contains('סיכון/השפעה:'));
    });

    test('detects risk signal for electrical hazard words', () {
      final draft = service.compose(
        userText: 'יש חוט חשמל חשוף ומסוכן ליד מעבר',
        address: 'הנרייטה סולד 8',
        categoryId: 'safety',
        priority: 'High',
        hasImage: true,
      );

      expect(draft.detectedSignals.join(' '), contains('סיכון'));
      expect(draft.followUpQuestions.length, lessThanOrEqualTo(6));
    });
  });
}

