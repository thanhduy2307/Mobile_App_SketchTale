import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/generated_story.dart';
import '../utils/app_config.dart';
import 'api_client.dart';

/// Service gọi các API /api/generated-stories dành cho bé:
/// 1. POST /api/generated-stories/generate
/// 2. GET /api/generated-stories/{id}
/// 3. GET /api/generated-stories/child-profiles/{childProfileId}
class GeneratedStoryService {
  static final http.Client _client = ApiClient.instance;

  static Map<String, String> _buildHeaders(String? token) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// 1. POST /api/generated-stories/generate
  /// Tạo một phiên truyện cá nhân hóa (GeneratedStory) cho bé từ StoryTemplateId
  static Future<GeneratedStoryModel?> generateStory({
    required String storyTemplateId,
    String? childProfileId,
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(storyTemplateId)) return null;

    final url = Uri.parse(AppConfig.generatedStoryGenerateUrl);
    final headers = _buildHeaders(token);
    final payload = <String, dynamic>{
      'storyTemplateId': storyTemplateId.trim(),
      if (childProfileId != null && AppConfig.isValidUuid(childProfileId))
        'childProfileId': childProfileId.trim(),
    };

    try {
      if (kDebugMode) {
        debugPrint('[GeneratedStoryService] POST $url payload: $payload');
      }
      final response = await _client
          .post(url, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 15));

      if (kDebugMode) {
        debugPrint(
          '[GeneratedStoryService] POST $url status: ${response.statusCode}',
        );
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          return GeneratedStoryModel.fromJson(data);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[GeneratedStoryService] Error generateStory: $e');
      }
    }
    return null;
  }

  /// 2. GET /api/generated-stories/{id}
  /// Lấy chi tiết một GeneratedStory kèm danh sách phân vai nhân vật
  static Future<GeneratedStoryModel?> fetchGeneratedStoryById(
    String id, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(id)) return null;

    final url = Uri.parse(AppConfig.generatedStoryByIdUrl(id.trim()));
    final headers = _buildHeaders(token);

    try {
      final response = await _client
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          return GeneratedStoryModel.fromJson(data);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[GeneratedStoryService] Error fetchGeneratedStoryById: $e');
      }
    }
    return null;
  }

  /// 3. GET /api/generated-stories/child-profiles/{childProfileId}
  /// Lấy toàn bộ danh sách GeneratedStory của một bé
  static Future<List<GeneratedStoryModel>> fetchGeneratedStoriesByChildProfile(
    String childProfileId, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(childProfileId)) return const [];

    final url = Uri.parse(
      AppConfig.generatedStoriesByChildUrl(childProfileId.trim()),
    );
    final headers = _buildHeaders(token);

    try {
      if (kDebugMode) {
        debugPrint('[GeneratedStoryService] GET $url');
      }
      final response = await _client
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final list =
            (decoded is Map<String, dynamic> && decoded['data'] is List)
                ? decoded['data'] as List
                : (decoded is List ? decoded : null);
        if (list != null) {
          return list
              .whereType<Map>()
              .map(
                (item) => GeneratedStoryModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[GeneratedStoryService] Error fetchGeneratedStoriesByChildProfile: $e',
        );
      }
    }
    return const [];
  }
}

