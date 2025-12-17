import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Real-time Service - Supabase Realtime Integration
/// Provides live updates for reports, notifications, and user activities
class RealtimeService {
  static final RealtimeService _instance = RealtimeService._internal();
  factory RealtimeService() => _instance;
  RealtimeService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Stream controllers for different events
  final _reportStreamController = StreamController<RealtimeEvent>.broadcast();
  final _notificationController = StreamController<Map<String, dynamic>>.broadcast();
  
  RealtimeChannel? _reportsChannel;
  RealtimeChannel? _userChannel;

  // Public streams
  Stream<RealtimeEvent> get reportStream => _reportStreamController.stream;
  Stream<Map<String, dynamic>> get notificationStream => _notificationController.stream;

  // ═══════════════════════════════════════════════════════════════════════════
  // INITIALIZATION
  // ═══════════════════════════════════════════════════════════════════════════

  /// Initialize real-time subscriptions
  Future<void> initialize() async {
    await _subscribeToReports();
    await _subscribeToUserActivities();
  }

  /// Subscribe to report changes
  Future<void> _subscribeToReports() async {
    _reportsChannel = _supabase
        .channel('public:reports')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'reports',
          callback: (payload) {
            final event = RealtimeEvent(
              type: _mapEventType(payload.eventType),
              data: payload.newRecord,
              oldData: payload.oldRecord,
            );
            _reportStreamController.add(event);
            
            // Generate notification for new reports
            if (payload.eventType == PostgresChangeEvent.insert) {
              _notificationController.add({
                'type': 'new_report',
                'message': 'דיווח חדש נוסף למערכת',
                'data': payload.newRecord,
              });
            }
          },
        )
        .subscribe();
  }

  /// Subscribe to user-specific activities
  Future<void> _subscribeToUserActivities() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    _userChannel = _supabase
        .channel('user:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'reports',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            final newStatus = payload.newRecord['status'];
            final oldStatus = payload.oldRecord['status'];
            
            if (newStatus != oldStatus) {
              _notificationController.add({
                'type': 'status_change',
                'message': 'סטטוס הדיווח שלך עודכן ל-${_translateStatus(newStatus)}',
                'data': payload.newRecord,
              });
            }
          },
        )
        .subscribe();
  }

  String _translateStatus(String? status) {
    switch (status) {
      case 'pending': return 'ממתין';
      case 'in_progress': return 'בטיפול';
      case 'completed': return 'הושלם';
      case 'blocked': return 'חסום';
      default: return status ?? 'לא ידוע';
    }
  }

  RealtimeEventType _mapEventType(PostgresChangeEvent event) {
    switch (event) {
      case PostgresChangeEvent.insert:
        return RealtimeEventType.insert;
      case PostgresChangeEvent.update:
        return RealtimeEventType.update;
      case PostgresChangeEvent.delete:
        return RealtimeEventType.delete;
      default:
        return RealtimeEventType.update;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PRESENCE - Track online users count
  // ═══════════════════════════════════════════════════════════════════════════

  final _presenceController = StreamController<int>.broadcast();
  Stream<int> get presenceStream => _presenceController.stream;
  
  RealtimeChannel? _presenceChannel;
  int _onlineCount = 0;

  /// Track user presence - simplified version
  Future<void> trackPresence() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    _presenceChannel = _supabase.channel('presence:lobby');
    
    _presenceChannel!.onPresenceJoin((payload) {
      _onlineCount++;
      _presenceController.add(_onlineCount);
    }).onPresenceLeave((payload) {
      _onlineCount = (_onlineCount > 0) ? _onlineCount - 1 : 0;
      _presenceController.add(_onlineCount);
    });
    
    _presenceChannel!.subscribe((status, [error]) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        await _presenceChannel!.track({
          'user_id': userId,
          'online_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BROADCAST - Send messages to all users
  // ═══════════════════════════════════════════════════════════════════════════

  /// Broadcast a message to all connected users
  Future<void> broadcast(String event, Map<String, dynamic> payload) async {
    final channel = _supabase.channel('broadcast');
    channel.subscribe();
    channel.sendBroadcastMessage(
      event: event,
      payload: payload,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CLEANUP
  // ═══════════════════════════════════════════════════════════════════════════

  /// Dispose all channels and streams
  Future<void> dispose() async {
    _reportsChannel?.unsubscribe();
    _userChannel?.unsubscribe();
    _presenceChannel?.unsubscribe();
    
    await _reportStreamController.close();
    await _notificationController.close();
    await _presenceController.close();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// DATA MODELS
// ═══════════════════════════════════════════════════════════════════════════

enum RealtimeEventType { insert, update, delete }

class RealtimeEvent {
  final RealtimeEventType type;
  final Map<String, dynamic> data;
  final Map<String, dynamic> oldData;

  RealtimeEvent({
    required this.type,
    required this.data,
    required this.oldData,
  });
}

// ═══════════════════════════════════════════════════════════════════════════
// HELPER CLASS FOR WIDGET INTEGRATION
// ═══════════════════════════════════════════════════════════════════════════

/// Helper class to easily add realtime capabilities to widgets
class RealtimeHelper {
  final RealtimeService _service = RealtimeService();
  StreamSubscription<RealtimeEvent>? _reportSubscription;
  StreamSubscription<Map<String, dynamic>>? _notificationSubscription;

  void setupListeners({
    Function(RealtimeEvent)? onReportEvent,
    Function(Map<String, dynamic>)? onNotification,
  }) {
    if (onReportEvent != null) {
      _reportSubscription = _service.reportStream.listen(onReportEvent);
    }
    if (onNotification != null) {
      _notificationSubscription = _service.notificationStream.listen(onNotification);
    }
  }

  void dispose() {
    _reportSubscription?.cancel();
    _notificationSubscription?.cancel();
  }
}
