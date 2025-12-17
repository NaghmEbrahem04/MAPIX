import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Smart Report Service - AI-Powered Report Analysis
/// Implements pattern recognition, clustering, and predictive analytics
class SmartReportService {
  static final SmartReportService _instance = SmartReportService._internal();
  factory SmartReportService() => _instance;
  SmartReportService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  // ═══════════════════════════════════════════════════════════════════════════
  // REPORT CLASSIFICATION - NLP-like keyword analysis
  // ═══════════════════════════════════════════════════════════════════════════

  /// Categories with associated keywords for classification
  static const Map<String, List<String>> _categoryKeywords = {
    'infrastructure': ['כביש', 'מדרכה', 'בור', 'סדק', 'אספלט', 'ריצוף', 'גשר'],
    'lighting': ['תאורה', 'פנס', 'אור', 'חשוך', 'רחוב', 'מנורה'],
    'sanitation': ['זבל', 'אשפה', 'פח', 'לכלוך', 'ניקיון', 'ריח'],
    'greenery': ['עץ', 'גינה', 'דשא', 'צמח', 'ענף', 'שיח', 'פרח'],
    'safety': ['סכנה', 'מסוכן', 'בטיחות', 'נפילה', 'חשמל', 'גז'],
    'accessibility': ['נגישות', 'כסא גלגלים', 'רמפה', 'מעלית', 'עיוור'],
    'noise': ['רעש', 'מטרד', 'בנייה', 'שכנים', 'מוסיקה'],
    'water': ['מים', 'דליפה', 'ביוב', 'צינור', 'הצפה', 'שלולית'],
  };

  /// Classifies a report description into categories using keyword matching
  /// Returns a map of category -> confidence score (0-1)
  Map<String, double> classifyReport(String description) {
    final lowerDesc = description.toLowerCase();
    final scores = <String, double>{};
    
    for (final entry in _categoryKeywords.entries) {
      int matchCount = 0;
      for (final keyword in entry.value) {
        if (lowerDesc.contains(keyword)) {
          matchCount++;
        }
      }
      if (matchCount > 0) {
        // Normalize score based on keyword matches
        scores[entry.key] = min(1.0, matchCount * 0.3);
      }
    }
    
    // If no matches, return 'general' category
    if (scores.isEmpty) {
      scores['general'] = 0.5;
    }
    
    return scores;
  }

  /// Gets the primary category for a report
  String getPrimaryCategory(String description) {
    final scores = classifyReport(description);
    if (scores.isEmpty) return 'general';
    
    return scores.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PRIORITY PREDICTION - Based on keywords and patterns
  // ═══════════════════════════════════════════════════════════════════════════

  static const List<String> _highPriorityKeywords = [
    'סכנה', 'דחוף', 'מסוכן', 'חשמל', 'גז', 'נפילה', 'פציעה', 'ילדים', 'קשישים'
  ];

  static const List<String> _mediumPriorityKeywords = [
    'בור', 'שבור', 'לא עובד', 'דליפה', 'חסום', 'נזק'
  ];

  /// Predicts priority based on description analysis
  String predictPriority(String description) {
    final lowerDesc = description.toLowerCase();
    
    for (final keyword in _highPriorityKeywords) {
      if (lowerDesc.contains(keyword)) {
        return 'High';
      }
    }
    
    for (final keyword in _mediumPriorityKeywords) {
      if (lowerDesc.contains(keyword)) {
        return 'Medium';
      }
    }
    
    return 'Low';
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DUPLICATE DETECTION - Geospatial clustering
  // ═══════════════════════════════════════════════════════════════════════════

  /// Calculates Haversine distance between two points in meters
  double _haversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000; // Earth's radius in meters
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRadians(double degrees) => degrees * pi / 180;

  /// Finds potential duplicate reports within a radius
  Future<List<Map<String, dynamic>>> findDuplicates({
    required double latitude,
    required double longitude,
    double radiusMeters = 50,
    int daysBack = 7,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysBack));
      
      final response = await _supabase
          .from('reports')
          .select()
          .gte('created_at', cutoffDate.toIso8601String())
          .not('status', 'eq', 'completed');
      
      final reports = List<Map<String, dynamic>>.from(response as List);
      
      return reports.where((report) {
        final lat = report['latitude'] as double?;
        final lon = report['longitude'] as double?;
        if (lat == null || lon == null) return false;
        
        final distance = _haversineDistance(latitude, longitude, lat, lon);
        return distance <= radiusMeters;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ANALYTICS & INSIGHTS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Gets report statistics for analytics dashboard
  Future<Map<String, dynamic>> getAnalytics() async {
    try {
      final allReports = await _supabase.from('reports').select();
      final reports = List<Map<String, dynamic>>.from(allReports as List);
      
      // Status distribution
      final statusCounts = <String, int>{};
      final priorityCounts = <String, int>{};
      final categoryDistribution = <String, int>{};
      final dailyCounts = <String, int>{};
      final hourlyCounts = List.filled(24, 0);
      
      for (final report in reports) {
        // Status
        final status = report['status'] ?? 'pending';
        statusCounts[status] = (statusCounts[status] ?? 0) + 1;
        
        // Priority
        final priority = report['priority'] ?? 'Low';
        priorityCounts[priority] = (priorityCounts[priority] ?? 0) + 1;
        
        // Category (AI classification)
        final desc = report['description'] ?? '';
        final category = getPrimaryCategory(desc);
        categoryDistribution[category] = (categoryDistribution[category] ?? 0) + 1;
        
        // Time analysis
        final createdAt = DateTime.tryParse(report['created_at'] ?? '');
        if (createdAt != null) {
          final dayKey = '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
          dailyCounts[dayKey] = (dailyCounts[dayKey] ?? 0) + 1;
          hourlyCounts[createdAt.hour]++;
        }
      }
      
      // Calculate resolution time
      double avgResolutionDays = 0;
      int resolvedCount = 0;
      for (final report in reports) {
        if (report['status'] == 'completed' && 
            report['created_at'] != null && 
            report['updated_at'] != null) {
          final created = DateTime.tryParse(report['created_at']);
          final updated = DateTime.tryParse(report['updated_at']);
          if (created != null && updated != null) {
            avgResolutionDays += updated.difference(created).inHours / 24;
            resolvedCount++;
          }
        }
      }
      if (resolvedCount > 0) {
        avgResolutionDays /= resolvedCount;
      }
      
      // Peak hour
      int peakHour = 0;
      int maxCount = 0;
      for (int i = 0; i < 24; i++) {
        if (hourlyCounts[i] > maxCount) {
          maxCount = hourlyCounts[i];
          peakHour = i;
        }
      }
      
      return {
        'totalReports': reports.length,
        'statusDistribution': statusCounts,
        'priorityDistribution': priorityCounts,
        'categoryDistribution': categoryDistribution,
        'dailyCounts': dailyCounts,
        'hourlyCounts': hourlyCounts,
        'avgResolutionDays': avgResolutionDays,
        'peakHour': peakHour,
        'resolutionRate': reports.isEmpty ? 0 : 
            (statusCounts['completed'] ?? 0) / reports.length * 100,
      };
    } catch (e) {
      return {};
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PREDICTIVE ANALYTICS - Trend Analysis
  // ═══════════════════════════════════════════════════════════════════════════

  /// Predicts expected reports for next week based on historical data
  Future<List<int>> predictWeeklyTrend() async {
    try {
      final now = DateTime.now();
      final fourWeeksAgo = now.subtract(const Duration(days: 28));
      
      final response = await _supabase
          .from('reports')
          .select('created_at')
          .gte('created_at', fourWeeksAgo.toIso8601String());
      
      final reports = List<Map<String, dynamic>>.from(response as List);
      
      // Count by day of week
      final dayOfWeekCounts = List.filled(7, 0);
      for (final report in reports) {
        final created = DateTime.tryParse(report['created_at'] ?? '');
        if (created != null) {
          dayOfWeekCounts[created.weekday - 1]++;
        }
      }
      
      // Average per week (4 weeks of data)
      return dayOfWeekCounts.map((count) => (count / 4).round()).toList();
    } catch (e) {
      return List.filled(7, 0);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HOTSPOT DETECTION - K-Means-like clustering
  // ═══════════════════════════════════════════════════════════════════════════

  /// Identifies geographic hotspots of reports
  Future<List<Map<String, dynamic>>> findHotspots({int minReports = 3}) async {
    try {
      final response = await _supabase.from('reports').select('latitude, longitude');
      final reports = List<Map<String, dynamic>>.from(response as List);
      
      final hotspots = <Map<String, dynamic>>[];
      final processed = <int>{};
      
      for (int i = 0; i < reports.length; i++) {
        if (processed.contains(i)) continue;
        
        final lat = reports[i]['latitude'] as double?;
        final lng = reports[i]['longitude'] as double?;
        if (lat == null || lng == null) continue;
        
        // Find nearby reports (within 100m)
        final cluster = <int>[i];
        double sumLat = lat;
        double sumLng = lng;
        
        for (int j = i + 1; j < reports.length; j++) {
          if (processed.contains(j)) continue;
          
          final lat2 = reports[j]['latitude'] as double?;
          final lng2 = reports[j]['longitude'] as double?;
          if (lat2 == null || lng2 == null) continue;
          
          if (_haversineDistance(lat, lng, lat2, lng2) <= 100) {
            cluster.add(j);
            sumLat += lat2;
            sumLng += lng2;
          }
        }
        
        if (cluster.length >= minReports) {
          processed.addAll(cluster);
          hotspots.add({
            'latitude': sumLat / cluster.length,
            'longitude': sumLng / cluster.length,
            'count': cluster.length,
            'intensity': min(1.0, cluster.length / 10),
          });
        }
      }
      
      return hotspots;
    } catch (e) {
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SENTIMENT ANALYSIS - Simple keyword-based
  // ═══════════════════════════════════════════════════════════════════════════

  static const List<String> _urgentWords = ['דחוף', 'מיידי', 'חירום', 'עכשיו'];
  static const List<String> _negativeWords = ['נורא', 'גרוע', 'מזעזע', 'בושה'];
  static const List<String> _positiveWords = ['תודה', 'אשמח', 'בבקשה', 'יופי'];

  /// Analyzes sentiment of report description
  Map<String, dynamic> analyzeSentiment(String text) {
    final lower = text.toLowerCase();
    
    int urgencyScore = 0;
    int negativityScore = 0;
    int positivityScore = 0;
    
    for (final word in _urgentWords) {
      if (lower.contains(word)) urgencyScore++;
    }
    for (final word in _negativeWords) {
      if (lower.contains(word)) negativityScore++;
    }
    for (final word in _positiveWords) {
      if (lower.contains(word)) positivityScore++;
    }
    
    String overall = 'neutral';
    if (urgencyScore > 0) {
      overall = 'urgent';
    } else if (negativityScore > positivityScore) {
      overall = 'negative';
    } else if (positivityScore > negativityScore) {
      overall = 'positive';
    }
    
    return {
      'overall': overall,
      'urgency': urgencyScore,
      'negativity': negativityScore,
      'positivity': positivityScore,
    };
  }
}

