import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';
import '../utils/app_config.dart';
import 'api_client.dart';

/// Kết quả gọi API gán nhân vật vào vai diễn (`POST /api/user-story-character-mappings`)
class CharacterMappingResult {
  final UserStoryCharacterMapping? mapping;
  final bool isSuccess;
  final bool isValidationRejected;
  final String? errorMessage;

  const CharacterMappingResult._({
    this.mapping,
    required this.isSuccess,
    this.isValidationRejected = false,
    this.errorMessage,
  });

  factory CharacterMappingResult.success(UserStoryCharacterMapping mapping) =>
      CharacterMappingResult._(mapping: mapping, isSuccess: true);

  factory CharacterMappingResult.rejected(String message) =>
      CharacterMappingResult._(
        isSuccess: false,
        isValidationRejected: true,
        errorMessage: message,
      );

  factory CharacterMappingResult.networkError([String? message]) =>
      CharacterMappingResult._(
        isSuccess: false,
        isValidationRejected: false,
        errorMessage: message,
      );
}

/// Service handling UserStoryCharacterMapping API (/api/user-story-character-mappings)
class CharacterMappingService {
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

  static String _ensureGuid(String id) {
    final guidRegex = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
    if (guidRegex.hasMatch(id)) {
      return id;
    }
    // Convert arbitrary ID string into a valid pseudo-UUID v4 format for ASP.NET Core Guid parser
    final clean = id.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    final padded = '${clean}1234567890abcdef1234567890abcdef'.substring(0, 32);
    return '${padded.substring(0, 8)}-${padded.substring(8, 12)}-4${padded.substring(13, 16)}-a${padded.substring(17, 20)}-${padded.substring(20, 32)}';
  }

  /// Chuyển thông báo từ chối từ Backend (`UserStoryCharacterMappingService`) thành câu thân thiện với bé
  static ({bool isRejected, String message}) _parseMappingError(
    int statusCode,
    String responseBody,
  ) {
    String raw = responseBody;
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map) {
        final msg = decoded['message'] ??
            decoded['Message'] ??
            decoded['detail'] ??
            decoded['Detail'] ??
            decoded['error'] ??
            decoded['title'];
        if (msg != null && msg.toString().trim().isNotEmpty) {
          raw = msg.toString().trim();
        }
      }
    } catch (_) {}

    final lower = raw.toLowerCase();
    if (lower.contains('nhóm nhân vật không khớp')) {
      return (
        isRejected: true,
        message:
            'Bạn nhỏ này thuộc nhóm khác nên chưa đóng vai này được, bé chọn bạn khác nhé!',
      );
    }
    if (lower.contains('không thể bay')) {
      return (
        isRejected: true,
        message:
            'Vai diễn này cần đặc điểm bay phù hợp, bé hãy chọn bạn nhỏ khác cho vai này nhé!',
      );
    }
    if (lower.contains('không thể bơi')) {
      return (
        isRejected: true,
        message:
            'Vai diễn này cần đặc điểm bơi phù hợp, bé hãy chọn bạn nhỏ khác cho vai này nhé!',
      );
    }
    if (lower.contains('không có quyền sử dụng nhân vật') ||
        lower.contains('chưa được duyệt')) {
      return (
        isRejected: true,
        message:
            'Bạn nhỏ này cần Ba Mẹ duyệt trước rồi mới vào đóng vai trong truyện được nhé!',
      );
    }
    if (lower.contains('vai trò trên không tồn tại') ||
        lower.contains('nhân vật trên không tồn tại') ||
        lower.contains('loại nhân vật không tồn tại')) {
      return (
        isRejected: true,
        message:
            'Chưa ghép được bạn nhỏ vào vai diễn này, bé thử chọn lại hoặc dùng nhân vật gốc nhé!',
      );
    }

    if (statusCode == 400 || statusCode == 403 || statusCode == 422) {
      return (
        isRejected: true,
        message:
            'Bạn nhỏ này chưa phù hợp với vai diễn này, bé thử chọn bạn khác nhé!',
      );
    }

    return (
      isRejected: false,
      message: 'Mạng đang hơi chập chờn, bé thử chọn lại sau một xíu nhé!',
    );
  }

  /// 4.3. Gán nhân vật vào vai truyện kèm kết quả kiểm tra Category / CanFly / CanSwim từ Backend
  /// POST /api/user-story-character-mappings
  static Future<CharacterMappingResult> assignCharacterToRoleWithResult({
    required String generatedStoryId,
    required String storyRoleTemplateId,
    required String characterId,
    String? token,
  }) async {
    final url = Uri.parse(AppConfig.userStoryCharacterMappingsUrl);
    final headers = _buildHeaders(token);
    final payload = jsonEncode({
      'generatedStoryId': _ensureGuid(generatedStoryId),
      'storyRoleTemplateId': _ensureGuid(storyRoleTemplateId),
      'characterId': _ensureGuid(characterId),
    });

    try {
      if (kDebugMode) {
        debugPrint('[CharacterMappingService] POST $url payload: $payload');
      }

      final response = await _client
          .post(url, headers: headers, body: payload)
          .timeout(const Duration(seconds: 15));

      if (kDebugMode) {
        debugPrint(
          '[CharacterMappingService] Response status: ${response.statusCode}',
        );
        debugPrint('[CharacterMappingService] Response body: ${response.body}');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          return CharacterMappingResult.success(
            UserStoryCharacterMapping.fromJson(data),
          );
        }
      }

      final parsed = _parseMappingError(response.statusCode, response.body);
      if (parsed.isRejected) {
        return CharacterMappingResult.rejected(parsed.message);
      }
      return CharacterMappingResult.networkError(parsed.message);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[CharacterMappingService] Error assignCharacterToRole: $e');
      }
      return CharacterMappingResult.networkError(
        'Mạng đang hơi chập chờn, bé thử chọn lại sau một xíu nhé!',
      );
    }
  }

  /// 4.3 (tương thích ngược): Gán nhân vật vào vai truyện
  static Future<UserStoryCharacterMapping?> assignCharacterToRole({
    required String generatedStoryId,
    required String storyRoleTemplateId,
    required String characterId,
    String? token,
  }) async {
    final res = await assignCharacterToRoleWithResult(
      generatedStoryId: generatedStoryId,
      storyRoleTemplateId: storyRoleTemplateId,
      characterId: characterId,
      token: token,
    );
    return res.mapping;
  }

  /// GET /api/user-story-character-mappings/generate-story/{generateStoryId}
  static Future<List<UserStoryCharacterMapping>> fetchMappingsByStory(
    String generateStoryId, {
    String? token,
  }) async {
    final url = Uri.parse(AppConfig.userStoryCharacterMappingsByStoryUrl(generateStoryId));
    final headers = _buildHeaders(token);

    try {
      if (kDebugMode) debugPrint('[CharacterMappingService] GET $url');
      final response = await _client.get(url, headers: headers).timeout(
            const Duration(seconds: 12),
          );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded
              .map((item) => UserStoryCharacterMapping.fromJson(item as Map<String, dynamic>))
              .toList();
        } else if (decoded is Map<String, dynamic> && decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((item) => UserStoryCharacterMapping.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[CharacterMappingService] Error fetchMappingsByStory: $e');
      }
    }
    return [];
  }

  /// GET /api/user-story-character-mappings/character/{charId}
  static Future<List<UserStoryCharacterMapping>> fetchMappingsByCharacter(
    String characterId, {
    String? token,
  }) async {
    final url = Uri.parse(AppConfig.userStoryCharacterMappingsByCharUrl(_ensureGuid(characterId)));
    final headers = _buildHeaders(token);

    try {
      if (kDebugMode) debugPrint('[CharacterMappingService] GET $url');
      final response = await _client.get(url, headers: headers).timeout(
            const Duration(seconds: 12),
          );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded
              .map((item) => UserStoryCharacterMapping.fromJson(item as Map<String, dynamic>))
              .toList();
        } else if (decoded is Map<String, dynamic> && decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((item) => UserStoryCharacterMapping.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[CharacterMappingService] Error fetchMappingsByCharacter: $e');
      }
    }
    return [];
  }

  /// DELETE /api/user-story-character-mappings/{id}
  /// Đánh dấu hủy/từ chối mapping cũ trên Backend khi bé đổi vai hoặc quay về nhân vật gốc của CM
  static Future<bool> deleteMapping(
    String mappingId, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(mappingId)) return false;
    final url = Uri.parse('${AppConfig.userStoryCharacterMappingsUrl}/$mappingId');
    final headers = _buildHeaders(token);
    try {
      final response = await _client
          .delete(url, headers: headers)
          .timeout(const Duration(seconds: 10));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
