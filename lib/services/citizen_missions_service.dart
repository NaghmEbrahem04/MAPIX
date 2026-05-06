import 'dart:math';

import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CitizenMission {
  final int reportId;
  final String title;
  final String subtitle;
  final String priority;
  final String? category;
  final double? latitude;
  final double? longitude;
  final int points;
  final double score;

  const CitizenMission({
    required this.reportId,
    required this.title,
    required this.subtitle,
    required this.priority,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.points,
    required this.score,
  });
}

class CitizenMissionsService {
  final SupabaseClient _supabase;
  final Distance _distance = const Distance();

  CitizenMissionsService({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  Future<List<CitizenMission>> loadMissions({
    LatLng? userLocation,
    int limit = 14,
  }) async {
    final response = await _supabase
        .from('reports')
        .select('id, description, priority, category, latitude, longitude, status, created_at')
        .inFilter('status', ['pending', 'in_progress'])
        .order('created_at', ascending: true)
        .limit(120);

    final rows = List<Map<String, dynamic>>.from(response as List);
    final now = DateTime.now();
    final missions = <CitizenMission>[];

    for (final row in rows) {
      final id = row['id'];
      if (id is! int) continue;

      final lat = (row['latitude'] as num?)?.toDouble();
      final lng = (row['longitude'] as num?)?.toDouble();
      final priority = (row['priority']?.toString() ?? 'Low');
      final category = row['category']?.toString();
      final desc = (row['description']?.toString() ?? '').trim();
      final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');

      final ageHours = createdAt == null
          ? 24.0
          : now.difference(createdAt).inMinutes / 60.0;

      double distanceScore = 0.5;
      String distanceLabel = 'מרחק לא ידוע';
      if (userLocation != null && lat != null && lng != null) {
        final meters = _distance(
          userLocation,
          LatLng(lat, lng),
        );
        final km = meters / 1000;
        distanceLabel = km < 1 ? '${meters.round()} מ׳ ממך' : '${km.toStringAsFixed(1)} ק״מ ממך';
        distanceScore = (1 - (meters / 6000)).clamp(0.0, 1.0);
      }

      final prioWeight = switch (priority) {
        'High' => 1.0,
        'Medium' => 0.65,
        _ => 0.35,
      };
      final ageScore = (ageHours / 48).clamp(0.1, 1.0);
      final score = (0.45 * prioWeight + 0.35 * distanceScore + 0.20 * ageScore).clamp(0.0, 1.0);

      final points = max(10, (30 + score * 70).round());
      missions.add(
        CitizenMission(
          reportId: id,
          title: desc.isEmpty
              ? 'אימות מפגע עירוני'
              : (desc.length > 52 ? '${desc.substring(0, 52)}...' : desc),
          subtitle: distanceLabel,
          priority: priority,
          category: category,
          latitude: lat,
          longitude: lng,
          points: points,
          score: score,
        ),
      );
    }

    missions.sort((a, b) => b.score.compareTo(a.score));
    return missions.take(limit).toList();
  }

  Future<void> submitVerification({
    required int reportId,
    required String verdict,
    String? note,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await _supabase.from('report_verifications').insert({
      'report_id': reportId,
      'user_id': user.id,
      'verdict': verdict,
      'note': note,
    });
  }
}

