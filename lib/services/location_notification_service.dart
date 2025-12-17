import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LocationNotificationService {
  static final LocationNotificationService _instance = 
      LocationNotificationService._internal();
  factory LocationNotificationService() => _instance;
  LocationNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  StreamSubscription<Position>? _positionStream;
  bool _isInitialized = false;
  double _alertRadius = 500; // meters
  Set<int> _notifiedReportIds = {};
  DateTime? _lastNotificationTime;
  
  // Settings
  bool _isEnabled = true;
  
  bool get isEnabled => _isEnabled;
  double get alertRadius => _alertRadius;

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize notifications
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    _isInitialized = true;
    print('🔔 Location notification service initialized');
  }

  void _onNotificationTap(NotificationResponse response) {
    // Handle notification tap - navigate to report
    print('🔔 Notification tapped: ${response.payload}');
  }

  Future<void> startMonitoring() async {
    if (!_isEnabled) return;
    
    await initialize();

    // Check location permissions
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      final requested = await Geolocator.requestPermission();
      if (requested == LocationPermission.denied ||
          requested == LocationPermission.deniedForever) {
        print('🔔 Location permission denied');
        return;
      }
    }

    // Start listening to location updates
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 100, // Update every 100 meters
      ),
    ).listen(_onLocationUpdate);

    print('🔔 Started location monitoring');
  }

  Future<void> stopMonitoring() async {
    await _positionStream?.cancel();
    _positionStream = null;
    print('🔔 Stopped location monitoring');
  }

  Future<void> _onLocationUpdate(Position position) async {
    if (!_isEnabled) return;
    
    // Rate limit: max 1 notification per 5 minutes
    if (_lastNotificationTime != null &&
        DateTime.now().difference(_lastNotificationTime!).inMinutes < 5) {
      return;
    }

    try {
      // Fetch nearby reports
      final reports = await _supabase
          .from('reports')
          .select()
          .neq('status', 'completed');

      final nearbyReports = <Map<String, dynamic>>[];
      
      for (final report in reports) {
        final lat = report['latitude'] as double?;
        final lng = report['longitude'] as double?;
        if (lat == null || lng == null) continue;

        final distance = _calculateDistance(
          position.latitude,
          position.longitude,
          lat,
          lng,
        );

        if (distance <= _alertRadius && 
            !_notifiedReportIds.contains(report['id'])) {
          nearbyReports.add({
            ...report,
            'distance': distance,
          });
        }
      }

      if (nearbyReports.isNotEmpty) {
        // Sort by distance
        nearbyReports.sort((a, b) => 
            (a['distance'] as double).compareTo(b['distance'] as double));
        
        final closest = nearbyReports.first;
        await _showNotification(closest);
        
        _notifiedReportIds.add(closest['id']);
        _lastNotificationTime = DateTime.now();
      }
    } catch (e) {
      print('🔔 Error checking nearby reports: $e');
    }
  }

  double _calculateDistance(
    double lat1, double lon1,
    double lat2, double lon2,
  ) {
    const double earthRadius = 6371000; // meters
    
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * pi / 180;

  Future<void> _showNotification(Map<String, dynamic> report) async {
    final distance = (report['distance'] as double).round();
    final priority = report['priority'] ?? 'Medium';
    
    String priorityText;
    switch (priority) {
      case 'High':
        priorityText = '⚠️ דחוף';
        break;
      case 'Medium':
        priorityText = 'בינוני';
        break;
      default:
        priorityText = 'נמוך';
    }

    const androidDetails = AndroidNotificationDetails(
      'nearby_reports',
      'דיווחים קרובים',
      channelDescription: 'התראות על מפגעים באזורכם',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: Color(0xFF5B8A72),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      report['id'],
      '📍 מפגע קרוב אליך!',
      '$priorityText - ${report['description'] ?? 'מפגע'} ($distance מטר)',
      details,
      payload: report['id'].toString(),
    );

    print('🔔 Notification sent for report ${report['id']}');
  }

  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    if (enabled) {
      startMonitoring();
    } else {
      stopMonitoring();
    }
  }

  void setAlertRadius(double radius) {
    _alertRadius = radius.clamp(100, 2000);
  }

  void clearNotifiedReports() {
    _notifiedReportIds.clear();
  }

  Future<void> dispose() async {
    await stopMonitoring();
  }
}

// Settings Widget
class GeoAlertSettings extends StatefulWidget {
  const GeoAlertSettings({super.key});

  @override
  State<GeoAlertSettings> createState() => _GeoAlertSettingsState();
}

class _GeoAlertSettingsState extends State<GeoAlertSettings> {
  final LocationNotificationService _service = LocationNotificationService();
  bool _isEnabled = true;
  double _radius = 500;

  @override
  void initState() {
    super.initState();
    _isEnabled = _service.isEnabled;
    _radius = _service.alertRadius;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_rounded,
                color: const Color(0xFF5B8A72),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'התראות לפי מיקום',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Switch(
                value: _isEnabled,
                onChanged: (value) {
                  setState(() => _isEnabled = value);
                  _service.setEnabled(value);
                },
                activeColor: const Color(0xFF5B8A72),
              ),
            ],
          ),
          if (_isEnabled) ...[
            const SizedBox(height: 16),
            Text(
              'רדיוס התראות: ${_radius.round()} מטר',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF718096),
              ),
            ),
            Slider(
              value: _radius,
              min: 100,
              max: 2000,
              divisions: 19,
              activeColor: const Color(0xFF5B8A72),
              onChanged: (value) {
                setState(() => _radius = value);
                _service.setAlertRadius(value);
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '100מ',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[400],
                  ),
                ),
                Text(
                  '2 ק"מ',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[400],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

