import 'dart:math' as math;

import 'package:supabase_flutter/supabase_flutter.dart';

/// Candidate existing report that may duplicate the new submission.
class DuplicateReportCandidate {
  final int id;
  final String? description;
  final double? latitude;
  final double? longitude;
  final String? category;
  final String? status;
  final double distanceMeters;
  /// Combined score in \[0, 1\] — higher means more likely duplicate.
  final double duplicateScore;

  const DuplicateReportCandidate({
    required this.id,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.category,
    required this.status,
    required this.distanceMeters,
    required this.duplicateScore,
  });
}

/// On-device scoring + Supabase fetch for **near-duplicate** municipal reports.
/// Replace `_scoreDuplicate` weights with a trained model later (same API).
class DuplicateReportService {
  const DuplicateReportService();

  /// Degrees bounding box ~ side length [metersMeters] at mid-lat (rough).
  static double _latDeltaForMeters(double midLat, double meters) {
    return meters / 111_320;
  }

  static double _lngDeltaForMeters(double midLat, double meters) {
    final cosLat = math.cos(midLat * math.pi / 180).abs();
    if (cosLat < 0.01) return meters / 111_320;
    return meters / (111_320 * cosLat);
  }

  /// Haversine distance in meters.
  static double distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthM = 6371000.0;
    final p1 = lat1 * math.pi / 180;
    final p2 = lat2 * math.pi / 180;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLon = (lon2 - lon1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(p1) * math.cos(p2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthM * c;
  }

  static Set<String> _tokens(String text) {
    final t = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\u0590-\u05FF\d\s]'), ' ')
        .trim();
    if (t.isEmpty) return {};
    return t
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 2)
        .toSet();
  }

  /// Jaccard similarity on word sets \[0, 1\].
  static double jaccard(String a, String b) {
    final sa = _tokens(a);
    final sb = _tokens(b);
    if (sa.isEmpty && sb.isEmpty) return 1;
    if (sa.isEmpty || sb.isEmpty) return 0;
    final inter = sa.intersection(sb).length;
    final union = sa.union(sb).length;
    if (union == 0) return 0;
    return inter / union;
  }

  /// Geo component: 1 at 0m, falls to 0 by [radiusM] meters.
  static double _geoScore(double meters, {double radiusM = 420}) {
    if (meters <= 0) return 1;
    return (1 - (meters / radiusM)).clamp(0.0, 1.0);
  }

  static double _scoreDuplicate({
    required double distanceMeters,
    required double textSimilarity,
    required bool sameCategory,
    required bool newDescriptionEmpty,
  }) {
    final geo = _geoScore(distanceMeters);
    final textW = newDescriptionEmpty ? 0.25 : 0.48;
    final geoW = newDescriptionEmpty ? 0.65 : 0.42;
    final catBoost = sameCategory ? 0.1 : 0.0;
    return (geoW * geo + textW * textSimilarity + catBoost).clamp(0.0, 1.0);
  }

  /// Fetches open reports in a bounding box and returns ranked duplicate candidates.
  Future<List<DuplicateReportCandidate>> findCandidates({
    required SupabaseClient supabase,
    required double latitude,
    required double longitude,
    required String newDescription,
    String? newCategoryId,
    int searchRadiusMeters = 450,
    int limit = 35,
  }) async {
    final r = searchRadiusMeters.toDouble();
    final dLat = _latDeltaForMeters(latitude, r);
    final dLng = _lngDeltaForMeters(latitude, r);

    try {
      final response = await supabase
          .from('reports')
          .select('id, description, latitude, longitude, category, status, created_at')
          .inFilter('status', ['pending', 'in_progress'])
          .gte('latitude', latitude - dLat)
          .lte('latitude', latitude + dLat)
          .gte('longitude', longitude - dLng)
          .lte('longitude', longitude + dLng)
          .order('created_at', ascending: false)
          .limit(limit);

      final rows = List<Map<String, dynamic>>.from(response as List);
      final out = <DuplicateReportCandidate>[];

      for (final row in rows) {
        final id = row['id'];
        if (id is! int) continue;
        final lat = row['latitude'];
        final lng = row['longitude'];
        if (lat == null || lng == null) continue;
        final latD = (lat as num).toDouble();
        final lngD = (lng as num).toDouble();
        final dist = distanceMeters(latitude, longitude, latD, lngD);
        if (dist > searchRadiusMeters + 40) continue;

        final oldDesc = row['description']?.toString() ?? '';
        final oldCat = row['category']?.toString();
        final textSim = jaccard(newDescription, oldDesc);
        final sameCat = newCategoryId != null &&
            newCategoryId.isNotEmpty &&
            oldCat == newCategoryId;
        final score = _scoreDuplicate(
          distanceMeters: dist,
          textSimilarity: textSim,
          sameCategory: sameCat,
          newDescriptionEmpty: newDescription.trim().isEmpty,
        );

        if (score < 0.38) continue;

        out.add(
          DuplicateReportCandidate(
            id: id,
            description: oldDesc.isEmpty ? null : oldDesc,
            latitude: latD,
            longitude: lngD,
            category: oldCat,
            status: row['status']?.toString(),
            distanceMeters: dist,
            duplicateScore: score,
          ),
        );
      }

      out.sort((a, b) => b.duplicateScore.compareTo(a.duplicateScore));
      return out.take(5).toList();
    } catch (_) {
      return [];
    }
  }

  /// Whether to interrupt submit flow (show dialog).
  bool shouldWarnUser(List<DuplicateReportCandidate> candidates) {
    if (candidates.isEmpty) return false;
    return candidates.first.duplicateScore >= 0.55;
  }
}
