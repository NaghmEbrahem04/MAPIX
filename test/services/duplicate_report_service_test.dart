import 'package:flutter_test/flutter_test.dart';
import 'package:report_app/services/duplicate_report_service.dart';

void main() {
  group('DuplicateReportService utilities', () {
    test('distanceMeters is near zero for same coordinate', () {
      final d = DuplicateReportService.distanceMeters(
        31.2518,
        34.7913,
        31.2518,
        34.7913,
      );
      expect(d, lessThan(1));
    });

    test('jaccard similarity higher for similar sentences', () {
      final similar = DuplicateReportService.jaccard(
        'יש בור גדול בכביש ליד תחנת אוטובוס',
        'בור בכביש ליד תחנה',
      );
      final different = DuplicateReportService.jaccard(
        'יש בור גדול בכביש ליד תחנת אוטובוס',
        'פנס רחוב לא עובד',
      );

      expect(similar, greaterThan(different));
      expect(similar, greaterThan(0));
    });

    test('shouldWarnUser returns true for strong duplicate', () {
      const service = DuplicateReportService();
      const candidates = [
        DuplicateReportCandidate(
          id: 1,
          description: 'בור בכביש',
          latitude: 31.25,
          longitude: 34.79,
          category: 'infrastructure',
          status: 'pending',
          distanceMeters: 35,
          duplicateScore: 0.82,
        ),
      ];

      expect(service.shouldWarnUser(candidates), isTrue);
      expect(service.shouldWarnUser(const []), isFalse);
    });

    test('jaccard is 1 for identical text', () {
      final score = DuplicateReportService.jaccard(
        'פנס רחוב לא עובד ברחוב העצמאות',
        'פנס רחוב לא עובד ברחוב העצמאות',
      );
      expect(score, 1);
    });

    test('distance is larger for farther points', () {
      final near = DuplicateReportService.distanceMeters(
        31.2518,
        34.7913,
        31.2520,
        34.7914,
      );
      final far = DuplicateReportService.distanceMeters(
        31.2518,
        34.7913,
        31.2700,
        34.8200,
      );
      expect(far, greaterThan(near));
    });

    test('shouldWarnUser false for weak top candidate', () {
      const service = DuplicateReportService();
      const candidates = [
        DuplicateReportCandidate(
          id: 11,
          description: 'בעיה רחוקה ולא דומה',
          latitude: 31.23,
          longitude: 34.70,
          category: 'other',
          status: 'pending',
          distanceMeters: 390,
          duplicateScore: 0.41,
        ),
      ];
      expect(service.shouldWarnUser(candidates), isFalse);
    });
  });
}

