import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/drawing_ai_service.dart';
import '../../services/quiz_service.dart';
import '../../services/story_service.dart';
import '../../services/vocabulary_service.dart';
import '../../state/app_state.dart';
import '../../utils/app_config.dart';

/// Controller Quan Ly Logic Tu Do Cua Be (CollectionController)
/// Quan ly chuyen tab (Nhan vat, Truyen da doc, Thanh tich),
/// Tai lich su do vui, tu vung that tu API va dong bo du lieu ho so voi Backend.
class CollectionController extends ChangeNotifier {
  int activeSegment = 0; // 0: Nhân vật 3D, 1: Truyện đã đọc, 2: Thành tích & Hồ sơ
  bool isRefreshing = false;
  List<ReadingLogQuizSummary> quizHistory = [];
  bool isLoadingQuizHistory = false;
  List<VocabularyTemplate> learnedVocabularies = [];
  bool isLoadingVocabularies = false;
  List<CreditTransactionLog> creditLogs = [];
  bool isLoadingCreditLogs = false;

  /// Tổng số câu đố trả lời đúng thực tế từ API (`/api/child-quiz-answers/...`)
  int get realCorrectQuizAnswersCount {
    return quizHistory.fold<int>(0, (sum, q) {
      final count = q.totalCorrectAnswers > 0
          ? q.totalCorrectAnswers
          : q.answers.where((a) => a.isCorrect).length;
      return sum + count;
    });
  }

  /// Tổng số từ vựng thực tế từ API (`/api/story-pages/{pageId}/vocabularies`) của các truyện bé đã đọc
  int get realVocabularyCount => learnedVocabularies.length;

  void setSegment(int index, [AppState? appState]) {
    if (activeSegment == index) return;
    activeSegment = index;
    notifyListeners();
    if (index == 2 && appState != null) {
      loadAllAchievementStats(appState);
    }
  }

  Future<void> loadAllAchievementStats(AppState appState) async {
    var childId = appState.effectiveChildProfileId;
    if ((childId == null || !AppConfig.isValidUuid(childId)) &&
        appState.isLoggedIn) {
      await Future.wait([
        appState.fetchChildProfiles(),
        appState.fetchUserProfile(),
      ]);
      childId = appState.effectiveChildProfileId;
    }

    await Future.wait([
      appState.syncCompletedStoriesFromBackend(),
      loadQuizHistory(
        childId,
        appState.authToken,
        appState: appState,
      ),
    ]);

    await loadLearnedVocabularies(appState);
  }

  Future<void> loadCreditLogs(String? token) async {
    isLoadingCreditLogs = true;
    notifyListeners();

    try {
      final logs = await DrawingAiService.fetchCreditTransactionLogs(
        token: token,
      );
      creditLogs = logs;
    } catch (_) {
    } finally {
      isLoadingCreditLogs = false;
      notifyListeners();
    }
  }

  Future<void> loadQuizHistory(
    String? childId,
    String? token, {
    AppState? appState,
  }) async {
    isLoadingQuizHistory = true;
    notifyListeners();

    try {
      List<ReadingLogQuizSummary> history = [];
      if (AppConfig.isValidUuid(childId)) {
        history = await QuizService.fetchChildQuizHistory(
          childId!,
          token: token,
        );
      }

      if (history.isEmpty &&
          appState != null &&
          appState.completedReadingLogs.isNotEmpty) {
        final summaries = await Future.wait(
          appState.completedReadingLogs
              .where((log) => AppConfig.isValidUuid(log.id))
              .map(
                (log) => QuizService.fetchReadingLogSummary(
                  log.id,
                  token: token,
                ),
              ),
        );
        history = summaries.whereType<ReadingLogQuizSummary>().toList();
      }

      quizHistory = history;
    } catch (_) {
    } finally {
      isLoadingQuizHistory = false;
      notifyListeners();
    }
  }

  /// Tải danh sách từ vựng thật từ Backend API (`GET /api/story-pages/{pageId}/vocabularies`)
  /// dựa trên các truyện mà bé đã hoàn thành.
  Future<void> loadLearnedVocabularies(AppState appState) async {
    isLoadingVocabularies = true;
    notifyListeners();

    try {
      final token = appState.authToken;
      final completedStoryIds = <String>{};

      for (final log in appState.completedReadingLogs) {
        if (log.isCompleted && AppConfig.isValidUuid(log.storyTemplateId)) {
          completedStoryIds.add(log.storyTemplateId.trim());
        }
      }
      for (final story in appState.completedStories) {
        if (AppConfig.isValidUuid(story.id)) {
          completedStoryIds.add(story.id.trim());
        }
      }

      final uniqueVocabs = <String, VocabularyTemplate>{};

      for (final storyId in completedStoryIds) {
        final pageIds = <String>{};

        // Kiểm tra xem Story trong AppState đã có sẵn danh sách pageId hay từ vựng chưa
        Story? matchedStory;
        for (final s in appState.stories) {
          if (s.id.toLowerCase() == storyId.toLowerCase()) {
            matchedStory = s;
            break;
          }
        }

        if (matchedStory != null) {
          for (final p in matchedStory.pages) {
            for (final v in p.vocabularies) {
              if (AppConfig.isValidUuid(v.id)) {
                uniqueVocabs[v.id.toLowerCase()] = v;
              }
            }
            if (p.id != null && AppConfig.isValidUuid(p.id!)) {
              pageIds.add(p.id!.trim());
            }
          }
        }

        // Nếu chưa có pageIds thật từ Backend thì gọi API lấy danh sách trang của truyện
        if (pageIds.isEmpty) {
          final remotePages = await StoryService.fetchStoryTemplatePages(
            storyId,
            token: token,
          );
          for (final rp in remotePages) {
            if (AppConfig.isValidUuid(rp.id)) {
              pageIds.add(rp.id.trim());
            }
          }
        }

        if (pageIds.isNotEmpty) {
          final pageVocabLists = await Future.wait(
            pageIds.map(
              (pid) => VocabularyService.fetchPageVocabularies(
                pid,
                token: token,
              ),
            ),
          );
          for (final list in pageVocabLists) {
            for (final v in list) {
              final key = v.id.isNotEmpty
                  ? v.id.toLowerCase()
                  : '${v.storyPageTemplateId}:${v.word.toLowerCase().trim()}';
              uniqueVocabs[key] = v;
            }
          }
        }
      }

      // Bổ sung các từ vựng bé đã trực tiếp học và đánh dấu trong các phiên đọc
      for (final v in appState.learnedVocabularies.values) {
        final key = v.id.isNotEmpty ? v.id.toLowerCase() : v.word.toLowerCase();
        uniqueVocabs[key] = v;
      }

      learnedVocabularies = uniqueVocabs.values.toList();
    } catch (_) {
    } finally {
      isLoadingVocabularies = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile(
    AppState appState, {
    void Function(String msg)? onToast,
  }) async {
    isRefreshing = true;
    notifyListeners();

    await Future.wait([
      appState.fetchChildProfiles(),
      appState.fetchUserProfile(),
      appState.reloadUserLocalData(),
    ]);

    await Future.wait([
      loadAllAchievementStats(appState),
      loadCreditLogs(appState.authToken),
      appState.syncCharactersFromBackend(),
    ]);

    isRefreshing = false;
    notifyListeners();

    onToast?.call('Đã cập nhật dữ liệu mới nhất từ Ba Mẹ.');
  }
}

