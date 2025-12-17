import 'dart:math';
import 'package:flutter/foundation.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// 🛣️ ROUTE OPTIMIZATION SERVICE
/// Implements TSP (Traveling Salesman Problem) algorithms for optimal routing
/// ═══════════════════════════════════════════════════════════════════════════

/// Represents a location point (report) to visit
class RoutePoint {
  final String id;
  final String title;
  final String category;
  final String priority;
  final double latitude;
  final double longitude;
  final String? address;
  
  const RoutePoint({
    required this.id,
    required this.title,
    required this.category,
    required this.priority,
    required this.latitude,
    required this.longitude,
    this.address,
  });
  
  factory RoutePoint.fromReport(Map<String, dynamic> report) {
    return RoutePoint(
      id: report['id']?.toString() ?? '',
      title: report['title'] ?? 'דיווח',
      category: report['category'] ?? 'other',
      priority: report['priority'] ?? 'Low',
      latitude: (report['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (report['longitude'] as num?)?.toDouble() ?? 0,
      address: report['address'],
    );
  }
}

/// Result of route optimization
class OptimizedRoute {
  final List<RoutePoint> orderedPoints;
  final double totalDistanceKm;
  final Duration estimatedTime;
  final String algorithmUsed;
  final double improvementPercent;
  final List<double> legDistances; // Distance between each consecutive point
  
  const OptimizedRoute({
    required this.orderedPoints,
    required this.totalDistanceKm,
    required this.estimatedTime,
    required this.algorithmUsed,
    required this.improvementPercent,
    required this.legDistances,
  });
}

/// Algorithm comparison result
class AlgorithmComparison {
  final String algorithmName;
  final double totalDistance;
  final int executionTimeMs;
  final List<int> routeOrder;
  
  const AlgorithmComparison({
    required this.algorithmName,
    required this.totalDistance,
    required this.executionTimeMs,
    required this.routeOrder,
  });
}

/// ═══════════════════════════════════════════════════════════════════════════
/// MAIN SERVICE CLASS
/// ═══════════════════════════════════════════════════════════════════════════

class RouteOptimizationService {
  static final RouteOptimizationService _instance = RouteOptimizationService._internal();
  factory RouteOptimizationService() => _instance;
  RouteOptimizationService._internal();

  // Average walking speed in km/h for time estimation
  static const double _walkingSpeedKmH = 5.0;
  // Average driving speed in km/h in city
  static const double _drivingSpeedKmH = 30.0;
  // Time spent at each location (minutes)
  static const int _timePerLocationMinutes = 15;

  /// Calculate Haversine distance between two points in kilometers
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0; // Earth's radius in kilometers
    
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRadians(double degrees) => degrees * pi / 180;

  /// Build distance matrix between all points
  List<List<double>> _buildDistanceMatrix(List<RoutePoint> points) {
    final n = points.length;
    final matrix = List.generate(n, (_) => List.filled(n, 0.0));
    
    for (int i = 0; i < n; i++) {
      for (int j = i + 1; j < n; j++) {
        final distance = calculateDistance(
          points[i].latitude, points[i].longitude,
          points[j].latitude, points[j].longitude,
        );
        matrix[i][j] = distance;
        matrix[j][i] = distance;
      }
    }
    
    return matrix;
  }

  /// Calculate total route distance
  double _calculateRouteDistance(List<int> route, List<List<double>> distances) {
    double total = 0;
    for (int i = 0; i < route.length - 1; i++) {
      total += distances[route[i]][route[i + 1]];
    }
    return total;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ALGORITHM 1: NEAREST NEIGHBOR (Greedy)
  // Simple O(n²) algorithm - starts from first point, always goes to nearest
  // ═══════════════════════════════════════════════════════════════════════════

  List<int> _nearestNeighbor(List<List<double>> distances, {int startIndex = 0}) {
    final n = distances.length;
    final visited = List.filled(n, false);
    final route = <int>[];
    
    int current = startIndex;
    visited[current] = true;
    route.add(current);
    
    while (route.length < n) {
      double minDist = double.infinity;
      int nearest = -1;
      
      for (int i = 0; i < n; i++) {
        if (!visited[i] && distances[current][i] < minDist) {
          minDist = distances[current][i];
          nearest = i;
        }
      }
      
      if (nearest != -1) {
        visited[nearest] = true;
        route.add(nearest);
        current = nearest;
      }
    }
    
    return route;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ALGORITHM 2: 2-OPT IMPROVEMENT
  // Takes a route and improves it by swapping edges
  // ═══════════════════════════════════════════════════════════════════════════

  List<int> _twoOptImprove(List<int> route, List<List<double>> distances) {
    final n = route.length;
    var improved = true;
    var bestRoute = List<int>.from(route);
    var bestDistance = _calculateRouteDistance(bestRoute, distances);
    
    while (improved) {
      improved = false;
      
      for (int i = 0; i < n - 2; i++) {
        for (int j = i + 2; j < n; j++) {
          // Calculate the change in distance if we reverse the segment [i+1, j]
          final currentDist = distances[bestRoute[i]][bestRoute[i + 1]] +
              (j + 1 < n ? distances[bestRoute[j]][bestRoute[j + 1]] : 0);
          final newDist = distances[bestRoute[i]][bestRoute[j]] +
              (j + 1 < n ? distances[bestRoute[i + 1]][bestRoute[j + 1]] : 0);
          
          if (newDist < currentDist - 0.0001) { // Small epsilon for floating point
            // Reverse the segment
            final newRoute = List<int>.from(bestRoute);
            int left = i + 1;
            int right = j;
            while (left < right) {
              final temp = newRoute[left];
              newRoute[left] = newRoute[right];
              newRoute[right] = temp;
              left++;
              right--;
            }
            
            final newTotalDist = _calculateRouteDistance(newRoute, distances);
            if (newTotalDist < bestDistance) {
              bestRoute = newRoute;
              bestDistance = newTotalDist;
              improved = true;
            }
          }
        }
      }
    }
    
    return bestRoute;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ALGORITHM 3: PRIORITY-WEIGHTED NEAREST NEIGHBOR
  // Considers both distance AND priority when choosing next point
  // ═══════════════════════════════════════════════════════════════════════════

  List<int> _priorityWeightedNearest(
    List<List<double>> distances, 
    List<RoutePoint> points,
    {int startIndex = 0}
  ) {
    final n = distances.length;
    final visited = List.filled(n, false);
    final route = <int>[];
    
    // Priority weights - higher priority = lower weight = more attractive
    const priorityWeights = {
      'High': 0.5,
      'Medium': 1.0,
      'Low': 1.5,
    };
    
    int current = startIndex;
    visited[current] = true;
    route.add(current);
    
    while (route.length < n) {
      double minScore = double.infinity;
      int best = -1;
      
      for (int i = 0; i < n; i++) {
        if (!visited[i]) {
          // Combined score: distance * priority weight
          final weight = priorityWeights[points[i].priority] ?? 1.0;
          final score = distances[current][i] * weight;
          
          if (score < minScore) {
            minScore = score;
            best = i;
          }
        }
      }
      
      if (best != -1) {
        visited[best] = true;
        route.add(best);
        current = best;
      }
    }
    
    return route;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MAIN OPTIMIZATION FUNCTION
  // ═══════════════════════════════════════════════════════════════════════════

  /// Optimize route for given points
  /// Returns the best route found using multiple algorithms
  Future<OptimizedRoute> optimizeRoute(
    List<RoutePoint> points, {
    RoutePoint? startPoint,
    bool useDriving = true,
  }) async {
    if (points.isEmpty) {
      return OptimizedRoute(
        orderedPoints: [],
        totalDistanceKm: 0,
        estimatedTime: Duration.zero,
        algorithmUsed: 'none',
        improvementPercent: 0,
        legDistances: [],
      );
    }
    
    if (points.length == 1) {
      return OptimizedRoute(
        orderedPoints: points,
        totalDistanceKm: 0,
        estimatedTime: Duration(minutes: _timePerLocationMinutes),
        algorithmUsed: 'single_point',
        improvementPercent: 0,
        legDistances: [],
      );
    }

    // Add start point if provided
    final allPoints = startPoint != null ? [startPoint, ...points] : points;
    
    // Build distance matrix
    final distances = _buildDistanceMatrix(allPoints);
    
    // Calculate original (input order) distance for comparison
    final originalRoute = List.generate(allPoints.length, (i) => i);
    final originalDistance = _calculateRouteDistance(originalRoute, distances);
    
    // Run algorithms
    
    // 1. Nearest Neighbor
    final nnRoute = _nearestNeighbor(distances);
    final nnDistance = _calculateRouteDistance(nnRoute, distances);
    
    // 2. Nearest Neighbor + 2-opt improvement
    final optimizedRoute = _twoOptImprove(nnRoute, distances);
    final optimizedDistance = _calculateRouteDistance(optimizedRoute, distances);
    
    // 3. Priority-weighted (if we have different priorities)
    final pwRoute = _priorityWeightedNearest(distances, allPoints);
    final pwOptimized = _twoOptImprove(pwRoute, distances);
    final pwDistance = _calculateRouteDistance(pwOptimized, distances);
    
    // Choose best result
    List<int> bestRoute;
    double bestDistance;
    String algorithm;
    
    if (optimizedDistance <= pwDistance) {
      bestRoute = optimizedRoute;
      bestDistance = optimizedDistance;
      algorithm = 'Nearest Neighbor + 2-Opt';
    } else {
      bestRoute = pwOptimized;
      bestDistance = pwDistance;
      algorithm = 'Priority-Weighted + 2-Opt';
    }
    
    // Calculate improvement
    final improvement = originalDistance > 0 
        ? ((originalDistance - bestDistance) / originalDistance * 100)
        : 0.0;
    
    // Build ordered points list
    final orderedPoints = bestRoute.map((i) => allPoints[i]).toList();
    
    // Calculate leg distances
    final legDistances = <double>[];
    for (int i = 0; i < bestRoute.length - 1; i++) {
      legDistances.add(distances[bestRoute[i]][bestRoute[i + 1]]);
    }
    
    // Estimate time
    final speed = useDriving ? _drivingSpeedKmH : _walkingSpeedKmH;
    final travelTimeMinutes = (bestDistance / speed * 60).round();
    final totalTimeMinutes = travelTimeMinutes + (allPoints.length * _timePerLocationMinutes);
    
    debugPrint('Route Optimization Results:');
    debugPrint('  Original distance: ${originalDistance.toStringAsFixed(2)} km');
    debugPrint('  Nearest Neighbor: ${nnDistance.toStringAsFixed(2)} km');
    debugPrint('  After 2-Opt: ${optimizedDistance.toStringAsFixed(2)} km');
    debugPrint('  Priority-Weighted: ${pwDistance.toStringAsFixed(2)} km');
    debugPrint('  Improvement: ${improvement.toStringAsFixed(1)}%');
    
    return OptimizedRoute(
      orderedPoints: orderedPoints,
      totalDistanceKm: bestDistance,
      estimatedTime: Duration(minutes: totalTimeMinutes),
      algorithmUsed: algorithm,
      improvementPercent: improvement,
      legDistances: legDistances,
    );
  }

  /// Compare all algorithms and return results
  Future<List<AlgorithmComparison>> compareAlgorithms(List<RoutePoint> points) async {
    if (points.length < 2) return [];
    
    final distances = _buildDistanceMatrix(points);
    final results = <AlgorithmComparison>[];
    
    // Original order
    final originalRoute = List.generate(points.length, (i) => i);
    results.add(AlgorithmComparison(
      algorithmName: 'סדר מקורי',
      totalDistance: _calculateRouteDistance(originalRoute, distances),
      executionTimeMs: 0,
      routeOrder: originalRoute,
    ));
    
    // Nearest Neighbor
    var stopwatch = Stopwatch()..start();
    final nnRoute = _nearestNeighbor(distances);
    stopwatch.stop();
    results.add(AlgorithmComparison(
      algorithmName: 'Nearest Neighbor',
      totalDistance: _calculateRouteDistance(nnRoute, distances),
      executionTimeMs: stopwatch.elapsedMilliseconds,
      routeOrder: nnRoute,
    ));
    
    // Nearest Neighbor + 2-Opt
    stopwatch = Stopwatch()..start();
    final twoOptRoute = _twoOptImprove(nnRoute, distances);
    stopwatch.stop();
    results.add(AlgorithmComparison(
      algorithmName: 'NN + 2-Opt',
      totalDistance: _calculateRouteDistance(twoOptRoute, distances),
      executionTimeMs: stopwatch.elapsedMilliseconds,
      routeOrder: twoOptRoute,
    ));
    
    // Priority Weighted
    stopwatch = Stopwatch()..start();
    final pwRoute = _priorityWeightedNearest(distances, points);
    final pwOptimized = _twoOptImprove(pwRoute, distances);
    stopwatch.stop();
    results.add(AlgorithmComparison(
      algorithmName: 'Priority + 2-Opt',
      totalDistance: _calculateRouteDistance(pwOptimized, distances),
      executionTimeMs: stopwatch.elapsedMilliseconds,
      routeOrder: pwOptimized,
    ));
    
    return results;
  }

  /// Get route statistics
  Map<String, dynamic> getRouteStatistics(OptimizedRoute route) {
    if (route.orderedPoints.isEmpty) {
      return {'error': 'No points in route'};
    }
    
    // Count by priority
    final priorityCounts = <String, int>{};
    for (final point in route.orderedPoints) {
      priorityCounts[point.priority] = (priorityCounts[point.priority] ?? 0) + 1;
    }
    
    // Count by category
    final categoryCounts = <String, int>{};
    for (final point in route.orderedPoints) {
      categoryCounts[point.category] = (categoryCounts[point.category] ?? 0) + 1;
    }
    
    // Find longest and shortest legs
    double longestLeg = 0;
    double shortestLeg = double.infinity;
    if (route.legDistances.isNotEmpty) {
      for (final leg in route.legDistances) {
        if (leg > longestLeg) longestLeg = leg;
        if (leg < shortestLeg) shortestLeg = leg;
      }
    }
    
    return {
      'totalPoints': route.orderedPoints.length,
      'totalDistanceKm': route.totalDistanceKm,
      'estimatedTimeMinutes': route.estimatedTime.inMinutes,
      'averageDistancePerLegKm': route.legDistances.isNotEmpty 
          ? route.legDistances.reduce((a, b) => a + b) / route.legDistances.length 
          : 0,
      'longestLegKm': longestLeg,
      'shortestLegKm': shortestLeg == double.infinity ? 0 : shortestLeg,
      'priorityCounts': priorityCounts,
      'categoryCounts': categoryCounts,
      'improvementPercent': route.improvementPercent,
      'algorithmUsed': route.algorithmUsed,
    };
  }
}

