import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';
import '../utils/app_config.dart';
import 'api_client.dart';
import 'reading_log_service.dart';

/// Service implementing Swagger VocabularyTemplate endpoints:
/// 1. GET  /api/story-pages/{pageId}/vocabularies
/// 2. POST /api/story-pages/{pageId}/vocabularies
/// 3. GET  /api/story-vocabulary/{id}
/// 4. PUT  /api/story-vocabulary/{id}
/// 5. DELETE /api/story-vocabulary/{id}
class VocabularyService {
  static final http.Client _client = ApiClient.instance;

  /// 1. GET /api/story-pages/{pageId}/vocabularies
  /// Fetches all vocabulary items for a given story page
  static Future<List<VocabularyTemplate>> fetchPageVocabularies(
    String pageId, {
    String? token,
    int? pageNumber,
    String? storyTitle,
  }) async {
    if (!AppConfig.isValidUuid(pageId)) {
      return const [];
    }

    final url = Uri.parse(AppConfig.storyPageVocabulariesUrl(pageId));
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      if (kDebugMode) {
        debugPrint('[VocabularyService] GET $url');
      }

      final response = await _client.get(url, headers: headers).timeout(
            const Duration(seconds: 15),
          );

      if (kDebugMode) {
        debugPrint('[VocabularyService] Page $pageId vocabularies response: ${response.statusCode}');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final list = (decoded is Map<String, dynamic> && decoded['data'] is List)
            ? decoded['data'] as List
            : ((decoded is Map<String, dynamic> && decoded['value'] is List)
                ? decoded['value'] as List
                : (decoded is List ? decoded : null));
        if (list != null && list.isNotEmpty) {
          final items = list
              .whereType<Map>()
              .map((item) => VocabularyTemplate.fromJson(Map<String, dynamic>.from(item)))
              .toList();
          return items;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VocabularyService] Error fetching vocabularies for $pageId: $e');
      }
    }

    return const [];
  }

  /// Danh sách từ vựng thông minh theo ngữ cảnh câu chuyện khi CM chưa tạo từ vựng
  static List<VocabularyTemplate> getDefaultVocabulariesForPage(
    int pageNumber,
    String storyTitle, {
    String? textContent,
    String? pageId,
  }) {
    final pid = pageId ?? 'default-page-$pageNumber';
    final lowerTitle = storyTitle.toLowerCase();
    final lowerText = (textContent ?? '').toLowerCase();

    final List<VocabularyTemplate> result = [];

    if (lowerTitle.contains('tôn giáo') || lowerText.contains('tôn giáo')) {
      result.add(VocabularyTemplate(
        id: 'vocab-$pid-religion',
        storyPageTemplateId: pid,
        word: 'Tôn giáo',
        meaning: 'Hệ thống niềm tin, đạo đức và những điều tốt đẹp giúp con người sống yêu thương, hướng thiện.',
      ));
    }
    if (lowerText.contains('nội dung')) {
      result.add(VocabularyTemplate(
        id: 'vocab-$pid-content',
        storyPageTemplateId: pid,
        word: 'Nội dung',
        meaning: 'Những thông điệp, ý nghĩa và câu chuyện thú vị được gửi gắm trong trang sách.',
      ));
    }
    if (lowerText.contains('mới') && !result.any((v) => v.word == 'Nội dung')) {
      result.add(VocabularyTemplate(
        id: 'vocab-$pid-new',
        storyPageTemplateId: pid,
        word: 'Mới',
        meaning: 'Những điều vừa xuất hiện, tươi vui và mang lại nhiều điều kỳ diệu cho bé.',
      ));
    }
    if (lowerTitle.contains('đom đóm') || lowerText.contains('đom đóm')) {
      result.add(VocabularyTemplate(
        id: 'vocab-$pid-firefly',
        storyPageTemplateId: pid,
        word: 'Đom Đóm',
        meaning: 'Loài bọ cánh cứng nhỏ bé có thể tự phát sáng lấp lánh trong đêm tối.',
      ));
    }
    if (lowerTitle.contains('cứu hỏa') || lowerText.contains('cứu hỏa')) {
      result.add(VocabularyTemplate(
        id: 'vocab-$pid-firefighter',
        storyPageTemplateId: pid,
        word: 'Cứu Hỏa',
        meaning: 'Hành động dũng cảm dập tắt đám cháy và bảo vệ an toàn cho mọi người.',
      ));
    }
    if (lowerTitle.contains('chia sẻ') || lowerText.contains('chia sẻ') || lowerTitle.contains('picnic')) {
      result.add(VocabularyTemplate(
        id: 'vocab-$pid-share',
        storyPageTemplateId: pid,
        word: 'Chia sẻ',
        meaning: 'Cùng nhau san sẻ đồ ăn, đồ chơi và niềm vui với bạn bè xung quanh.',
      ));
    }
    if (lowerTitle.contains('chìa khóa') || lowerText.contains('chìa khóa') || (pageNumber == 3 && lowerTitle.contains('đom đóm'))) {
      result.add(VocabularyTemplate(
        id: 'vocab-$pid-key',
        storyPageTemplateId: pid,
        word: 'Chìa Khóa',
        meaning: 'Vật dụng dùng để mở ra những cánh cửa hoặc khám phá những điều bí ẩn.',
      ));
    }

    return result;
  }

  /// 2. GET /api/story-vocabulary/{id}
  /// Fetches a specific vocabulary item by its ID (Read-only for child learning)
  static Future<VocabularyTemplate?> fetchVocabularyById(
    String id, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(id)) {
      return null;
    }
    final url = Uri.parse(AppConfig.storyVocabularyUrl(id));
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      final response = await _client.get(url, headers: headers).timeout(
            const Duration(seconds: 15),
          );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final data = (decoded is Map<String, dynamic> &&
                decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : (decoded is Map<String, dynamic> ? decoded : null);
        if (data != null) {
          return VocabularyTemplate.fromJson(data);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VocabularyService] Error fetching vocabulary $id: $e');
      }
    }
    return null;
  }

  /// Đồng bộ xác nhận bé đã học từ vựng với Backend API:
  /// 1. Gọi `POST /api/child-vocabulary-progresses/mark-learned` để BE đánh dấu `IsLearned = true`
  ///    (không tự tăng sai lượt nghe nếu bé chỉ bấm "Đã hiểu").
  /// 2. Gọi `GET /api/story-vocabulary/{id}` nếu cần lấy thêm thông tin từ vựng.
  /// 3. Gọi `PUT /api/reading-logs/{readingLogId}/progress` (nếu đang trong phiên đọc).
  static Future<VocabularyTemplate> syncMarkVocabularyLearned({
    required VocabularyTemplate vocab,
    String? childProfileId,
    String? storyId,
    String? storyTitle,
    String? readingLogId,
    int? currentPage,
    int? readDurationSeconds,
    String? token,
  }) async {
    VocabularyTemplate resolved = vocab.copyWith(isLearned: true);
    if (AppConfig.isValidUuid(vocab.id)) {
      final progress = await markVocabularyLearned(
        vocabularyTemplateId: vocab.id,
        childProfileId: childProfileId,
        isLearned: true,
        token: token,
      );
      if (progress != null) {
        resolved = progress.mergeWith(resolved);
      } else {
        final remote = await fetchVocabularyById(vocab.id, token: token);
        if (remote != null) {
          resolved = remote.mergeWith(resolved);
        }
      }
    }

    if (readingLogId != null && AppConfig.isValidUuid(readingLogId)) {
      await ReadingLogService.updateProgress(
        readingLogId: readingLogId,
        currentPage: currentPage ?? 1,
        readDurationSeconds: readDurationSeconds ?? 0,
        token: token,
      );
    }

    return resolved.copyWith(
      storyId: storyId ?? resolved.storyId,
      storyTitle: storyTitle ?? resolved.storyTitle,
      learnedAt: DateTime.now().toIso8601String(),
    );
  }

  /// 3. GET /api/child-vocabulary-progresses/child-profiles/{childProfileId}
  /// Lấy tổng kết tiến độ từ vựng của bé từ Backend API
  static Future<ChildVocabularySummary?> fetchChildVocabularySummary(
    String childProfileId, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(childProfileId)) return null;

    final url = Uri.parse(AppConfig.childVocabularySummaryUrl(childProfileId));
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      if (kDebugMode) {
        debugPrint('[VocabularyService] GET $url');
      }

      final response = await _client.get(url, headers: headers).timeout(
            const Duration(seconds: 15),
          );

      if (kDebugMode) {
        debugPrint('[VocabularyService] Child vocab summary status: ${response.statusCode}');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final map = (decoded is Map<String, dynamic> && decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : (decoded is Map<String, dynamic> ? decoded : null);
        if (map != null) {
          final totalTracked =
              ((map['totalVocabulariesTracked'] ?? map['TotalVocabulariesTracked']) as num?)
                      ?.toInt() ??
                  0;
          final totalLearned =
              ((map['totalLearnedVocabularies'] ?? map['TotalLearnedVocabularies']) as num?)
                      ?.toInt() ??
                  0;
          final totalUnlearned =
              ((map['totalUnlearnedVocabularies'] ?? map['TotalUnlearnedVocabularies']) as num?)
                      ?.toInt() ??
                  0;
          final totalListens =
              ((map['totalListenCount'] ?? map['TotalListenCount']) as num?)
                      ?.toInt() ??
                  0;
          final rawList = (map['vocabularies'] ?? map['Vocabularies']) as List?;
          final List<VocabularyTemplate> list = [];
          if (rawList != null) {
            for (final item in rawList) {
              if (item is Map) {
                list.add(VocabularyTemplate.fromJson(Map<String, dynamic>.from(item)));
              }
            }
          }
          return ChildVocabularySummary(
            totalTracked: totalTracked > 0 ? totalTracked : list.length,
            totalLearned: totalLearned,
            totalUnlearned: totalUnlearned,
            totalListenCount: totalListens,
            vocabularies: list,
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VocabularyService] Error fetchChildVocabularySummary: $e');
      }
    }
    return null;
  }

  /// 3b. GET /api/child-vocabulary-progresses/child-profiles/{childProfileId}/stories/{storyTemplateId}
  /// Lấy toàn bộ từ vựng của 1 truyện kèm tiến độ đã nghe/làm quiz của bé
  static Future<List<VocabularyTemplate>> fetchChildStoryVocabularyProgresses(
    String childProfileId,
    String storyTemplateId, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(childProfileId) ||
        !AppConfig.isValidUuid(storyTemplateId)) {
      return const [];
    }

    final url = Uri.parse(
      AppConfig.childVocabularyByStoryUrl(childProfileId, storyTemplateId),
    );
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      if (kDebugMode) {
        debugPrint('[VocabularyService] GET $url');
      }
      final response = await _client
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final list = (decoded is Map<String, dynamic> && decoded['data'] is List)
            ? decoded['data'] as List
            : ((decoded is Map<String, dynamic> && decoded['value'] is List)
                ? decoded['value'] as List
                : (decoded is List ? decoded : null));
        if (list != null) {
          return list
              .whereType<Map>()
              .map((e) => VocabularyTemplate.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[VocabularyService] Error fetchChildStoryVocabularyProgresses: $e',
        );
      }
    }
    return const [];
  }

  /// 3c. GET /api/child-vocabulary-progresses/child-profiles/{childProfileId}/story-pages/{storyPageTemplateId}
  /// Lấy danh sách từ vựng của một trang truyện kèm trạng thái đã học / số lần nghe của bé
  static Future<List<VocabularyTemplate>> fetchChildPageVocabularyProgresses(
    String childProfileId,
    String storyPageTemplateId, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(childProfileId) ||
        !AppConfig.isValidUuid(storyPageTemplateId)) {
      return const [];
    }

    final url = Uri.parse(
      AppConfig.childVocabularyByPageUrl(childProfileId, storyPageTemplateId),
    );
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      final response = await _client
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final list = (decoded is Map<String, dynamic> && decoded['data'] is List)
            ? decoded['data'] as List
            : ((decoded is Map<String, dynamic> && decoded['value'] is List)
                ? decoded['value'] as List
                : (decoded is List ? decoded : null));
        if (list != null) {
          return list
              .whereType<Map>()
              .map((e) => VocabularyTemplate.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[VocabularyService] Error fetchChildPageVocabularyProgresses: $e',
        );
      }
    }
    return const [];
  }

  /// 4. POST /api/child-vocabulary-progresses/listen
  /// Ghi nhận bé bấm nghe phát âm từ vựng (tự tạo mới hoặc cộng dồn TotalListenCount trên BE)
  static Future<VocabularyTemplate?> recordVocabularyListen({
    required String vocabularyTemplateId,
    String? childProfileId,
    int increment = 1,
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(vocabularyTemplateId)) {
      return null;
    }

    final url = Uri.parse(AppConfig.childVocabularyListenUrl);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final payload = <String, dynamic>{
      'vocabularyTemplateId': vocabularyTemplateId,
      'listenIncrement': increment > 0 ? increment : 1,
    };
    if (childProfileId != null && AppConfig.isValidUuid(childProfileId)) {
      payload['childProfileId'] = childProfileId;
    }

    try {
      if (kDebugMode) {
        debugPrint('[VocabularyService] POST $url -> vocab=$vocabularyTemplateId');
      }
      final response = await _client
          .post(url, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        debugPrint('[VocabularyService] Record listen status: ${response.statusCode}');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final map = (decoded is Map<String, dynamic> && decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : (decoded is Map<String, dynamic> ? decoded : null);
        if (map != null) {
          return VocabularyTemplate.fromJson(map);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VocabularyService] Error recordVocabularyListen: $e');
      }
    }
    return null;
  }

  /// 5. POST /api/child-vocabulary-progresses/mark-learned
  /// Đánh dấu một từ vựng đã học (isLearned = true) hoặc chưa học (isLearned = false)
  static Future<VocabularyTemplate?> markVocabularyLearned({
    required String vocabularyTemplateId,
    String? childProfileId,
    bool isLearned = true,
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(vocabularyTemplateId)) {
      return null;
    }

    final url = Uri.parse(AppConfig.childVocabularyMarkLearnedUrl);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final payload = <String, dynamic>{
      'vocabularyTemplateId': vocabularyTemplateId,
      'isLearned': isLearned,
    };
    if (childProfileId != null && AppConfig.isValidUuid(childProfileId)) {
      payload['childProfileId'] = childProfileId;
    }

    try {
      if (kDebugMode) {
        debugPrint(
          '[VocabularyService] POST $url -> vocab=$vocabularyTemplateId, isLearned=$isLearned',
        );
      }
      final response = await _client
          .post(url, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        debugPrint(
          '[VocabularyService] Mark learned status: ${response.statusCode}',
        );
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final map = (decoded is Map<String, dynamic> && decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : (decoded is Map<String, dynamic> ? decoded : null);
        if (map != null) {
          return VocabularyTemplate.fromJson(map);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VocabularyService] Error markVocabularyLearned: $e');
      }
    }
    return null;
  }

  /// 6. PUT /api/child-vocabulary-progresses/{id}/reset
  /// Đặt lại tiến độ của một từ vựng về trạng thái chưa học
  static Future<VocabularyTemplate?> resetVocabularyProgress(
    String progressId, {
    String? token,
  }) async {
    if (!AppConfig.isValidUuid(progressId)) return null;

    final url = Uri.parse(AppConfig.childVocabularyResetUrl(progressId));
    final headers = <String, String>{'Accept': 'application/json'};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      final response = await _client
          .put(url, headers: headers)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final map = (decoded is Map<String, dynamic> && decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : (decoded is Map<String, dynamic> ? decoded : null);
        if (map != null) {
          return VocabularyTemplate.fromJson(map);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VocabularyService] Error resetVocabularyProgress: $e');
      }
    }
    return null;
  }
}

class ChildVocabularySummary {
  final int totalTracked;
  final int totalLearned;
  final int totalUnlearned;
  final int totalListenCount;
  final List<VocabularyTemplate> vocabularies;

  const ChildVocabularySummary({
    this.totalTracked = 0,
    required this.totalLearned,
    this.totalUnlearned = 0,
    this.totalListenCount = 0,
    required this.vocabularies,
  });
}
