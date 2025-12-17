import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Cache Service - Offline Data Management
/// Implements local caching with TTL, sync queue, and conflict resolution
class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  SharedPreferences? _prefs;

  // Cache configuration
  static const Duration defaultTTL = Duration(hours: 24);
  static const String _cachePrefix = 'cache_';
  static const String _syncQueueKey = 'sync_queue';
  static const String _lastSyncKey = 'last_sync';

  // ═══════════════════════════════════════════════════════════════════════════
  // INITIALIZATION
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CACHE OPERATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Store data in cache with TTL
  Future<void> set<T>(String key, T value, {Duration? ttl}) async {
    await _ensureInitialized();
    
    final cacheEntry = CacheEntry(
      data: value,
      timestamp: DateTime.now(),
      ttl: ttl ?? defaultTTL,
    );
    
    await _prefs!.setString(
      '$_cachePrefix$key',
      jsonEncode(cacheEntry.toJson()),
    );
  }

  /// Retrieve data from cache
  Future<T?> get<T>(String key) async {
    await _ensureInitialized();
    
    final jsonString = _prefs!.getString('$_cachePrefix$key');
    if (jsonString == null) return null;
    
    try {
      final entry = CacheEntry.fromJson(jsonDecode(jsonString));
      
      // Check if expired
      if (entry.isExpired) {
        await remove(key);
        return null;
      }
      
      return entry.data as T?;
    } catch (e) {
      return null;
    }
  }

  /// Remove item from cache
  Future<void> remove(String key) async {
    await _ensureInitialized();
    await _prefs!.remove('$_cachePrefix$key');
  }

  /// Clear all cache
  Future<void> clearAll() async {
    await _ensureInitialized();
    
    final keys = _prefs!.getKeys().where((k) => k.startsWith(_cachePrefix));
    for (final key in keys) {
      await _prefs!.remove(key);
    }
  }

  /// Check if cache entry exists and is valid
  Future<bool> has(String key) async {
    final value = await get(key);
    return value != null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // OFFLINE SYNC QUEUE
  // ═══════════════════════════════════════════════════════════════════════════

  /// Add operation to sync queue (for offline support)
  Future<void> addToSyncQueue(SyncOperation operation) async {
    await _ensureInitialized();
    
    final queue = await getSyncQueue();
    queue.add(operation);
    
    await _prefs!.setString(
      _syncQueueKey,
      jsonEncode(queue.map((e) => e.toJson()).toList()),
    );
  }

  /// Get pending sync operations
  Future<List<SyncOperation>> getSyncQueue() async {
    await _ensureInitialized();
    
    final jsonString = _prefs!.getString(_syncQueueKey);
    if (jsonString == null) return [];
    
    try {
      final list = jsonDecode(jsonString) as List;
      return list.map((e) => SyncOperation.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Remove operation from sync queue
  Future<void> removeFromSyncQueue(String operationId) async {
    await _ensureInitialized();
    
    final queue = await getSyncQueue();
    queue.removeWhere((op) => op.id == operationId);
    
    await _prefs!.setString(
      _syncQueueKey,
      jsonEncode(queue.map((e) => e.toJson()).toList()),
    );
  }

  /// Clear sync queue
  Future<void> clearSyncQueue() async {
    await _ensureInitialized();
    await _prefs!.remove(_syncQueueKey);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // LAST SYNC TRACKING
  // ═══════════════════════════════════════════════════════════════════════════

  /// Update last sync timestamp
  Future<void> updateLastSync() async {
    await _ensureInitialized();
    await _prefs!.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  /// Get last sync timestamp
  Future<DateTime?> getLastSync() async {
    await _ensureInitialized();
    
    final timestamp = _prefs!.getString(_lastSyncKey);
    if (timestamp == null) return null;
    
    return DateTime.tryParse(timestamp);
  }

  /// Check if data is stale (needs refresh)
  Future<bool> isStale({Duration threshold = const Duration(minutes: 30)}) async {
    final lastSync = await getLastSync();
    if (lastSync == null) return true;
    
    return DateTime.now().difference(lastSync) > threshold;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BATCH OPERATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Cache multiple items at once
  Future<void> setMany(Map<String, dynamic> items, {Duration? ttl}) async {
    for (final entry in items.entries) {
      await set(entry.key, entry.value, ttl: ttl);
    }
  }

  /// Get multiple items at once
  Future<Map<String, dynamic>> getMany(List<String> keys) async {
    final results = <String, dynamic>{};
    
    for (final key in keys) {
      final value = await get(key);
      if (value != null) {
        results[key] = value;
      }
    }
    
    return results;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CACHE STATISTICS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get cache statistics
  Future<CacheStats> getStats() async {
    await _ensureInitialized();
    
    final keys = _prefs!.getKeys().where((k) => k.startsWith(_cachePrefix));
    int totalEntries = keys.length;
    int expiredEntries = 0;
    int totalSize = 0;
    
    for (final key in keys) {
      final jsonString = _prefs!.getString(key);
      if (jsonString != null) {
        totalSize += jsonString.length;
        
        try {
          final entry = CacheEntry.fromJson(jsonDecode(jsonString));
          if (entry.isExpired) expiredEntries++;
        } catch (e) {
          // Ignore malformed entries
        }
      }
    }
    
    return CacheStats(
      totalEntries: totalEntries,
      expiredEntries: expiredEntries,
      totalSizeBytes: totalSize,
      lastSync: await getLastSync(),
      pendingOperations: (await getSyncQueue()).length,
    );
  }

  /// Clean up expired entries
  Future<int> cleanExpired() async {
    await _ensureInitialized();
    
    int cleaned = 0;
    final keys = _prefs!.getKeys().where((k) => k.startsWith(_cachePrefix)).toList();
    
    for (final key in keys) {
      final jsonString = _prefs!.getString(key);
      if (jsonString != null) {
        try {
          final entry = CacheEntry.fromJson(jsonDecode(jsonString));
          if (entry.isExpired) {
            await _prefs!.remove(key);
            cleaned++;
          }
        } catch (e) {
          // Remove malformed entries
          await _prefs!.remove(key);
          cleaned++;
        }
      }
    }
    
    return cleaned;
  }

  Future<void> _ensureInitialized() async {
    _prefs ??= await SharedPreferences.getInstance();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// DATA MODELS
// ═══════════════════════════════════════════════════════════════════════════

class CacheEntry {
  final dynamic data;
  final DateTime timestamp;
  final Duration ttl;

  CacheEntry({
    required this.data,
    required this.timestamp,
    required this.ttl,
  });

  bool get isExpired => DateTime.now().difference(timestamp) > ttl;

  Map<String, dynamic> toJson() => {
    'data': data,
    'timestamp': timestamp.toIso8601String(),
    'ttl_seconds': ttl.inSeconds,
  };

  factory CacheEntry.fromJson(Map<String, dynamic> json) {
    return CacheEntry(
      data: json['data'],
      timestamp: DateTime.parse(json['timestamp']),
      ttl: Duration(seconds: json['ttl_seconds'] as int),
    );
  }
}

class SyncOperation {
  final String id;
  final String type; // 'create', 'update', 'delete'
  final String table;
  final Map<String, dynamic> data;
  final DateTime createdAt;

  SyncOperation({
    required this.id,
    required this.type,
    required this.table,
    required this.data,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'table': table,
    'data': data,
    'created_at': createdAt.toIso8601String(),
  };

  factory SyncOperation.fromJson(Map<String, dynamic> json) {
    return SyncOperation(
      id: json['id'],
      type: json['type'],
      table: json['table'],
      data: Map<String, dynamic>.from(json['data']),
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class CacheStats {
  final int totalEntries;
  final int expiredEntries;
  final int totalSizeBytes;
  final DateTime? lastSync;
  final int pendingOperations;

  CacheStats({
    required this.totalEntries,
    required this.expiredEntries,
    required this.totalSizeBytes,
    required this.lastSync,
    required this.pendingOperations,
  });

  String get totalSizeFormatted {
    if (totalSizeBytes < 1024) return '$totalSizeBytes B';
    if (totalSizeBytes < 1024 * 1024) return '${(totalSizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(totalSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

