import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

class NeighborhoodRiskZone {
  final String zoneKey;
  final double centerLat;
  final double centerLng;
  final int totalReports;
  final int openReports;
  final int highPriorityCount;
  final double riskScore; // 0..100
  final String riskLevel;
  final String recommendation;

  const NeighborhoodRiskZone({
    required this.zoneKey,
    required this.centerLat,
    required this.centerLng,
    required this.totalReports,
    required this.openReports,
    required this.highPriorityCount,
    required this.riskScore,
    required this.riskLevel,
    required this.recommendation,
  });
}

class NeighborhoodInsights {
  final List<NeighborhoodRiskZone> topZones;
  final List<int> weeklyForecast;
  final String summary;

  const NeighborhoodInsights({
    required this.topZones,
    required this.weeklyForecast,
    required this.summary,
  });
}

class NeighborhoodAIService {
  final SupabaseClient _supabase;

  NeighborhoodAIService({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  Future<NeighborhoodInsights> buildInsights() async {
    final response = await _supabase
        .from('reports')
        .select('id, status, priority, latitude, longitude, created_at')
        .order('created_at', ascending: false)
        .limit(400);

    final rows = List<Map<String, dynamic>>.from(response as List);
    if (rows.isEmpty) {
      return const NeighborhoodInsights(
        topZones: [],
        weeklyForecast: [0, 0, 0, 0, 0, 0, 0],
        summary: 'אין מספיק נתונים כרגע לתובנות שכונתיות.',
      );
    }

    final zoneBuckets = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      final lat = (r['latitude'] as num?)?.toDouble();
      final lng = (r['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;
      final key = _zoneKey(lat, lng);
      zoneBuckets.putIfAbsent(key, () => []).add(r);
    }

    final zones = <NeighborhoodRiskZone>[];
    for (final e in zoneBuckets.entries) {
      final reports = e.value;
      final total = reports.length;
      final open = reports.where((r) {
        final s = r['status']?.toString() ?? '';
        return s == 'pending' || s == 'in_progress';
      }).length;
      final high = reports.where((r) => r['priority'] == 'High').length;

      final recency = _recentScore(reports);
      final openRatio = total == 0 ? 0.0 : open / total;
      final highRatio = total == 0 ? 0.0 : high / total;

      // Custom explainable model: weighted normalized factors.
      final score = (100 *
              (0.40 * openRatio +
                  0.30 * highRatio +
                  0.20 * recency +
                  0.10 * min(1.0, total / 18.0)))
          .clamp(0.0, 100.0);

      final center = _zoneCenter(e.key);
      final level = score >= 75
          ? 'גבוה מאוד'
          : score >= 55
              ? 'בינוני-גבוה'
              : score >= 35
                  ? 'בינוני'
                  : 'נמוך';

      final recommendation = score >= 75
          ? 'מומלץ לתעדף צוות מיידי ולבצע אימות תושב.'
          : score >= 55
              ? 'כדאי לתגבר ניטור ולטפל בדיווחים פתוחים.'
              : 'שמירה על מעקב שוטף מספיקה כרגע.';

      zones.add(
        NeighborhoodRiskZone(
          zoneKey: e.key,
          centerLat: center.$1,
          centerLng: center.$2,
          totalReports: total,
          openReports: open,
          highPriorityCount: high,
          riskScore: score.toDouble(),
          riskLevel: level,
          recommendation: recommendation,
        ),
      );
    }

    zones.sort((a, b) => b.riskScore.compareTo(a.riskScore));
    final forecast = _forecastWeekly(rows);
    final summary = _buildSummary(zones, rows.length, forecast);

    return NeighborhoodInsights(
      topZones: zones.take(5).toList(),
      weeklyForecast: forecast,
      summary: summary,
    );
  }

  String _zoneKey(double lat, double lng) {
    // Grid ~ 550m (0.005 degrees roughly in Be'er Sheva area).
    final latCell = (lat / 0.005).floor();
    final lngCell = (lng / 0.005).floor();
    return '$latCell:$lngCell';
  }

  (double, double) _zoneCenter(String key) {
    final parts = key.split(':');
    final latCell = int.tryParse(parts.first) ?? 0;
    final lngCell = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    return ((latCell + 0.5) * 0.005, (lngCell + 0.5) * 0.005);
  }

  double _recentScore(List<Map<String, dynamic>> reports) {
    if (reports.isEmpty) return 0;
    final now = DateTime.now();
    double weighted = 0;
    for (final r in reports) {
      final dt = DateTime.tryParse(r['created_at']?.toString() ?? '');
      if (dt == null) continue;
      final hours = now.difference(dt).inHours.toDouble();
      // Newer reports contribute more.
      final freshness = exp(-hours / 72).clamp(0.0, 1.0);
      weighted += freshness;
    }
    return (weighted / reports.length).clamp(0.0, 1.0);
  }

  List<int> _forecastWeekly(List<Map<String, dynamic>> rows) {
    final now = DateTime.now();
    final last14 = List<int>.filled(14, 0);
    for (final r in rows) {
      final dt = DateTime.tryParse(r['created_at']?.toString() ?? '');
      if (dt == null) continue;
      final diff = now.difference(dt).inDays;
      if (diff >= 0 && diff < 14) {
        last14[13 - diff] += 1;
      }
    }

    final week1 = last14.sublist(0, 7).fold<int>(0, (a, b) => a + b);
    final week2 = last14.sublist(7, 14).fold<int>(0, (a, b) => a + b);
    final trend = (week2 - week1) / 7.0;
    final avg = week2 / 7.0;

    return List<int>.generate(7, (i) {
      final val = (avg + trend * (i + 1)).round();
      return max(0, val);
    });
  }

  String _buildSummary(
    List<NeighborhoodRiskZone> zones,
    int totalReports,
    List<int> forecast,
  ) {
    if (zones.isEmpty) {
      return 'נאספו $totalReports דיווחים, אך אין מספיק נתוני מיקום לתובנות.';
    }
    final top = zones.first;
    final nextWeek = forecast.fold<int>(0, (a, b) => a + b);
    return 'זוהו ${zones.length} אזורי פעילות. האזור המוביל ברמת סיכון ${top.riskScore.toStringAsFixed(0)}%. תחזית לשבוע הקרוב: כ-$nextWeek דיווחים.';
  }
}

