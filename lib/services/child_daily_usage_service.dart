import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/child_daily_usage_log.dart';
import '../utils/app_config.dart';
import 'api_client.dart';

/// Service tích hợp API ChildDailyUsageLog (`/api/child-daily-usage-logs`):
/// 1. POST /api/child-daily-usage-logs: Ghi nhận / cộng dồn thời gian dùng app, nhân vật, truyện đọc
/// 2. GET /api/child-daily-usage-logs/child-profiles/{childProfileId}/today: Nhật ký hôm nay
/// 3. GET /api/child-daily-usage-logs/child-profiles/{childProfileId}/by-date/{logDate}: Nhật ký theo ngày (yyyy-MM-dd)
/// 4. GET /api/child-daily-usage-logs/child-profiles/{childProfileId}: Tổng quan & lịch sử sử dụng
class ChildDailyUsageService {
  static http.Client _client = ApiClient.instance;

  @visibleForTesting
  static set httpClient(http.Client client) => _client = client;

  static Map<String, String> _jsonHeaders(
    String? token, {
    bool withBody = false,
  }) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (withBody) headers['Content-Type'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Map<String, dynamic>? _extractMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final inner = decoded['data'] ?? decoded['Data'];
      if (inner is Map<String, dynamic>) return inner;
      if (inner is Map) return Map<String, dynamic>.from(inner);
      return decoded;
    }
    if (decoded is Map) {
      return _extractMap(Map<String, dynamic>.from(decoded));
    }
    return null;
  }

  /// POST /api/child-daily-usage-logs
  /// Ghi nhận hoặc cộng dồn hoạt động sử dụng trong ngày của bé.
  static Future<ChildDailyUsageLog?> recordDailyUsage({
    String? childProfileId,
    String? logDate,
    int addedDurationSeconds = 0,
    int addedCharacterCreatedCount = 0,
    int addedStoryReadCount = 0,
    String? token,
  }) async {
    final payload = <String, dynamic>{
      if (childProfileId != null && AppConfig.isValidUuid(childProfileId))
        'childProfileId': childProfileId,
      if (logDate != null && logDate.trim().isNotEmpty)
        'logDate': logDate.trim(),
      'addedDurationSeconds': addedDurationSeconds < 0 ? 0 : addedDurationSeconds,
      'addedCharacterCreatedCount':
          addedCharacterCreatedCount < 0 ? 0 : addedCharacterCreatedCount,
      'addedStoryReadCount': addedStoryReadCount < 0 ? 0 : addedStoryReadCount,
    };

    final url = Uri.parse(AppConfig.childDailyUsageLogsUrl);
    try {
      final response = await _client
          .post(
            url,
            headers: _jsonHeaders(token, withBody: true),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
      if (kDebugMode) {
        debugPrint(
          '[ChildDailyUsageService] POST $url (+${payload['addedDurationSeconds']}s) -> ${response.statusCode}',
        );
      }
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        final map = _extractMap(decoded);
        if (map != null) {
          return ChildDailyUsageLog.fromJson(map);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ChildDailyUsageService] Exception recordDailyUsage: $e');
      }
    }
    return null;
  }

  /// GET /api/child-daily-usage-logs/child-profiles/{childProfileId}/today
  static Future<ChildDailyUsageLog?> fetchTodayUsage(
    String childProfileId, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(childProfileId)) return null;
    final url = Uri.parse(AppConfig.childDailyUsageTodayUrl(childProfileId));
    try {
      final response = await _client
          .get(url, headers: _jsonHeaders(token))
          .timeout(const Duration(seconds: 12));
      if (kDebugMode) {
        debugPrint(
          '[ChildDailyUsageService] GET $url -> ${response.statusCode}',
        );
      }
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        final map = _extractMap(decoded);
        if (map != null) {
          return ChildDailyUsageLog.fromJson(map);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ChildDailyUsageService] Exception fetchTodayUsage: $e');
      }
    }
    return null;
  }

  /// GET /api/child-daily-usage-logs/child-profiles/{childProfileId}/by-date/{logDate}
  static Future<ChildDailyUsageLog?> fetchUsageByDate(
    String childProfileId,
    String logDate, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(childProfileId) || logDate.trim().isEmpty) {
      return null;
    }
    final url = Uri.parse(
      AppConfig.childDailyUsageByDateUrl(childProfileId, logDate.trim()),
    );
    try {
      final response = await _client
          .get(url, headers: _jsonHeaders(token))
          .timeout(const Duration(seconds: 12));
      if (kDebugMode) {
        debugPrint(
          '[ChildDailyUsageService] GET $url -> ${response.statusCode}',
        );
      }
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        final map = _extractMap(decoded);
        if (map != null) {
          return ChildDailyUsageLog.fromJson(map);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ChildDailyUsageService] Exception fetchUsageByDate: $e');
      }
    }
    return null;
  }

  /// GET /api/child-daily-usage-logs/child-profiles/{childProfileId}?fromDate=...&toDate=...
  static Future<ChildDailyUsageSummary?> fetchUsageSummary(
    String childProfileId, {
    String? fromDate,
    String? toDate,
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(childProfileId)) return null;
    final url = Uri.parse(
      AppConfig.childDailyUsageSummaryUrl(
        childProfileId,
        fromDate: fromDate,
        toDate: toDate,
      ),
    );
    try {
      final response = await _client
          .get(url, headers: _jsonHeaders(token))
          .timeout(const Duration(seconds: 12));
      if (kDebugMode) {
        debugPrint(
          '[ChildDailyUsageService] GET $url -> ${response.statusCode}',
        );
      }
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        final map = _extractMap(decoded);
        if (map != null) {
          return ChildDailyUsageSummary.fromJson(map);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[ChildDailyUsageService] Exception fetchUsageSummary: $e',
        );
      }
    }
    return null;
  }
}
