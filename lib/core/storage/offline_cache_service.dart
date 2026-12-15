import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

class OfflineCacheService {
  OfflineCacheService._();

  static const String _cacheBoxName = 'threadly_offline_cache';
  static const String _posQueueBoxName = 'threadly_pos_draft_queue';

  static const String _productsKey = 'cached_products_v1';
  static const String _dashboardKey = 'cached_dashboard_v1';
  static const String _businessKey = 'cached_business_v1';

  static Box<String>? _cacheBox;
  static Box<String>? _posQueueBox;

  static Future<void> init() async {
    await Hive.initFlutter();
    _cacheBox = await Hive.openBox<String>(_cacheBoxName);
    _posQueueBox = await Hive.openBox<String>(_posQueueBoxName);
  }

  // --- Inventory / Products Cache ---
  static Future<void> saveProducts(List<Map<String, dynamic>> products) async {
    await _cacheBox?.put(_productsKey, jsonEncode(products));
  }

  static List<Map<String, dynamic>> getCachedProducts() {
    final raw = _cacheBox?.get(_productsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  // --- Dashboard Cache ---
  static Future<void> saveDashboardStats(Map<String, dynamic> stats) async {
    await _cacheBox?.put(_dashboardKey, jsonEncode(stats));
  }

  static Map<String, dynamic>? getCachedDashboardStats() {
    final raw = _cacheBox?.get(_dashboardKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // --- Business Cache ---
  static Future<void> saveBusinessProfile(Map<String, dynamic> biz) async {
    await _cacheBox?.put(_businessKey, jsonEncode(biz));
  }

  static Map<String, dynamic>? getCachedBusinessProfile() {
    final raw = _cacheBox?.get(_businessKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // --- Queued Offline POS Drafts ---
  static Future<String> enqueuePosDraft(Map<String, dynamic> payload) async {
    final id = 'OFF-${DateTime.now().millisecondsSinceEpoch}';
    final entry = {
      'draftId': id,
      'createdAt': DateTime.now().toIso8601String(),
      'payload': payload,
    };
    await _posQueueBox?.put(id, jsonEncode(entry));
    return id;
  }

  static List<Map<String, dynamic>> getQueuedPosDrafts() {
    final box = _posQueueBox;
    if (box == null) return [];
    final list = <Map<String, dynamic>>[];
    for (final key in box.keys) {
      final raw = box.get(key);
      if (raw != null) {
        try {
          list.add(jsonDecode(raw) as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    list.sort((a, b) =>
        (b['createdAt'] as String? ?? '').compareTo(a['createdAt'] as String? ?? ''));
    return list;
  }

  static Future<void> removeQueuedPosDraft(String draftId) async {
    await _posQueueBox?.delete(draftId);
  }

  static int get queuedPosCount => _posQueueBox?.length ?? 0;

  static Future<void> clearAll() async {
    await _cacheBox?.clear();
    await _posQueueBox?.clear();
  }
}
