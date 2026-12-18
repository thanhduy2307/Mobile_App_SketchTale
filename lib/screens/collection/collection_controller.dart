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

    // Chạy tuần tự: tải completedReadingLogs trước rồi mới tải quizHistory để fallback hoạt động chính xác
    await appState.syncCompletedStoriesFromBackend();
    await loadQuizHistory(
      childId,
      appState.authToken,
      appState: appState,
    );

    await Future.wait([
      loadLearnedVocabularies(appState),
      appState.syncTodayDailyUsageFromBackend(),
      appState.syncDailyUsageSummaryFromBackend(),
    ]);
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
      if (appState != null) {
        final merged = await appState.syncQuizHistoryFromBackend();
        quizHistory = List<ReadingLogQuizSummary>.from(merged);
      } else if (AppConfig.isValidUuid(childId)) {
        quizHistory = await QuizService.fetchChildQuizHistory(
          childId!,
          token: token,
        );
      }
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
      final childId = appState.effectiveChildProfileId;
      final uniqueVocabs = <String, VocabularyTemplate>{};

      void putVocab(VocabularyTemplate v, {bool preferNew = true}) {
        final String key;
        if (AppConfig.isValidUuid(v.id)) {
          key = v.id.trim().toLowerCase();
        } else {
          final storyPart = (v.storyId ?? v.storyTitle ?? '').trim().toLowerCase();
          final wordPart = v.word.trim().toLowerCase();
          key = wordPart.isNotEmpty
              ? (storyPart.isNotEmpty ? '$storyPart::$wordPart' : wordPart)
              : v.id.trim().toLowerCase();
        }
        if (key.isEmpty) return;
        final existing = uniqueVocabs[key];
        if (existing == null) {
          uniqueVocabs[key] = v;
        } else {
          uniqueVocabs[key] =
              preferNew ? v.mergeWith(existing) : existing.mergeWith(v);
        }
      }

      // 1. Ưu tiên gọi API chính thức từ Backend Swagger: GET /api/child-vocabulary-progresses/child-profiles/{childProfileId}
      if (childId != null && AppConfig.isValidUuid(childId)) {
        final summary = await VocabularyService.fetchChildVocabularySummary(
          childId,
          token: token,
        );
        if (summary != null && summary.vocabularies.isNotEmpty) {
          final learnedVocabs =
              summary.vocabularies.where((v) => v.isLearnedOnServer).toList();
          for (final v in learnedVocabs) {
            putVocab(v);
          }
          if (learnedVocabs.isNotEmpty) {
            await appState.mergeRemoteLearnedVocabularies(learnedVocabs);
          }
        }
      }

      // 2. Fallback nếu API mới chưa có dữ liệu: Quét từ vựng từ các truyện bé đã đọc hoàn thành
      if (uniqueVocabs.isEmpty) {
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

        for (final storyId in completedStoryIds) {
          final pageIds = <String>{};

          Story? matchedStory;
          for (final s in appState.stories) {
            if (s.id.toLowerCase() == storyId.toLowerCase()) {
              matchedStory = s;
              break;
            }
          }

          String? resolvedStoryTitle = matchedStory?.title;
          if (resolvedStoryTitle == null || resolvedStoryTitle.isEmpty) {
            for (final log in appState.completedReadingLogs) {
              if (log.storyTemplateId.toLowerCase() == storyId.toLowerCase() &&
                  log.storyTitle.isNotEmpty) {
                resolvedStoryTitle = log.storyTitle;
                break;
              }
            }
          }

          if (matchedStory != null) {
            for (final p in matchedStory.pages) {
              for (final v in p.vocabularies) {
                if (AppConfig.isValidUuid(v.id)) {
                  putVocab(
                    v.copyWith(
                      storyId: storyId,
                      storyTitle: v.storyTitle ?? resolvedStoryTitle,
                    ),
                  );
                }
              }
              if (p.id != null && AppConfig.isValidUuid(p.id!)) {
                pageIds.add(p.id!.trim());
              }
            }
          }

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
                  storyTitle: resolvedStoryTitle,
                ),
              ),
            );
            for (final list in pageVocabLists) {
              for (final v in list) {
                putVocab(
                  v.copyWith(
                    storyId: v.storyId ?? storyId,
                    storyTitle: v.storyTitle ?? resolvedStoryTitle,
                  ),
                );
              }
            }
          }
        }
      }

      // 3. Bổ sung các từ vựng bé đã trực tiếp học và đánh dấu trong các phiên đọc (ưu tiên dữ liệu server đã có)
      if (uniqueVocabs.isNotEmpty) {
        await appState.mergeRemoteLearnedVocabularies(
          uniqueVocabs.values.toList(),
        );
      }
      for (final v in appState.learnedVocabularies.values) {
        putVocab(v, preferNew: false);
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

