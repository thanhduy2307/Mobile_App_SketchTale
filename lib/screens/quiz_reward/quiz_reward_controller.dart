import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/quiz_service.dart';
import '../../services/reading_log_service.dart';
import '../../services/story_audio_service.dart';
import '../../state/app_state.dart';
import '../../utils/app_config.dart';
import '../../widgets/kid_friendly_alert.dart';
import 'dialogs/quiz_correct_dialog.dart';

/// Controller Quan Ly Logic Cau Do & Diem Thuong (Safe-to-Fail UX)
class QuizRewardController extends ChangeNotifier {
  int selectedOptionIndex = 0;
  bool rewardClaimed = false;
  bool showHint = false;
  List<QuizQuestion> quizzes = [];
  List<StoryQuizTemplate> templates = [];
  int currentQuizIndex = 0;
  bool isLoading = false;
  bool isSubmitting = false;
  final Stopwatch questionTimer = Stopwatch();

  String? activeReadingLogId;
  ReadingLogQuizSummary? quizSummary;
  SubmitQuizAnswerResult? lastSubmitResult;

  // Trạng thái theo dõi lượt trả lời (1 lần / câu)
  int correctAnswersCount = 0;
  int? answeredIndex;
  bool get hasAnsweredCurrentQuestion => answeredIndex != null;

  int get starsCount {
    if (totalQuizzes == 0) return 3;
    final ratio = correctAnswersCount / totalQuizzes;
    if (ratio >= 0.99) return 3;
    if (ratio >= 0.5) return 2;
    return 1;
  }

  // Safe-to-Fail UX state
  final Set<int> disabledOptionIndices = {};
  int? correctSelectedIndex;
  bool isPlayingAudio = false;
  final StoryAudioService _audioService = StoryAudioService();

  QuizRewardController({
    required Story story,
    String? initialReadingLogId,
  }) : activeReadingLogId = initialReadingLogId {
    quizzes = story.allQuizzes;
    templates = story.quizTemplates;
    questionTimer.start();
  }

  /// Làm lại bài quiz từ đầu
  void replayQuiz() {
    currentQuizIndex = 0;
    correctAnswersCount = 0;
    answeredIndex = null;
    disabledOptionIndices.clear();
    correctSelectedIndex = null;
    selectedOptionIndex = 0;
    rewardClaimed = false;
    showHint = false;
    questionTimer
      ..reset()
      ..start();
    _audioService.pauseAudio();
    isPlayingAudio = false;
    notifyListeners();
  }

  QuizQuestion getCurrentQuiz(Story story) {
    if (quizzes.isNotEmpty && currentQuizIndex < quizzes.length) {
      return quizzes[currentQuizIndex];
    }
    return story.quiz;
  }

  StoryQuizTemplate? get currentTemplate {
    if (templates.isNotEmpty && currentQuizIndex < templates.length) {
      return templates[currentQuizIndex];
    }
    return null;
  }

  /// Kiểm tra câu hỏi hiện tại có audio hợp lệ từ backend hay không
  bool get hasQuestionAudio {
    final tpl = currentTemplate;
    final audio = tpl?.questionAudioUrl?.trim();
    if (audio == null || audio.isEmpty) return false;
    final lower = audio.toLowerCase();
    if (lower == 'string' || lower == 'null' || lower.endsWith('/string')) {
      return false;
    }
    return true;
  }

  /// Đường dẫn hình ảnh minh họa cho câu hỏi (nếu có từ Content Manager)
  String? get questionPicUrl {
    final tpl = currentTemplate;
    final pic = tpl?.questionPicUrl?.trim();
    if (pic != null && pic.isNotEmpty) {
      final lower = pic.toLowerCase();
      if (lower != 'string' && lower != 'null' && !lower.endsWith('/string')) {
        return tpl!.fullPicUrl;
      }
    }
    if (quizzes.isNotEmpty && currentQuizIndex < quizzes.length) {
      final clue = quizzes[currentQuizIndex].visualClueUrl.trim();
      if (clue.isNotEmpty) {
        final lower = clue.toLowerCase();
        if (lower != 'string' && lower != 'null' && !lower.endsWith('/string')) {
          return clue;
        }
      }
    }
    return null;
  }

  int get totalQuizzes => quizzes.isNotEmpty ? quizzes.length : 1;
  double get progressFactor => ((currentQuizIndex + 1) / totalQuizzes).clamp(0.0, 1.0);
  int get progressPercent => (progressFactor * 100).round();
  bool get isLastQuestion => currentQuizIndex >= totalQuizzes - 1;

  void toggleHint() {
    showHint = !showHint;
    notifyListeners();
  }

  /// Tự động chuyển câu tiếp theo (Safe-to-Fail UX sau 1.5s - 2.0s)
  void nextQuestion(BuildContext context, {AppState? appState}) {
    if (!isLastQuestion) {
      currentQuizIndex++;
      answeredIndex = null;
      disabledOptionIndices.clear();
      correctSelectedIndex = null;
      selectedOptionIndex = 0;
      rewardClaimed = false;
      showHint = false;
      questionTimer
        ..reset()
        ..start();
      _audioService.pauseAudio();
      isPlayingAudio = false;
      notifyListeners();
    } else {
      // Đã hoàn thành câu cuối: Hiện phần thưởng vinh danh
      _showCompletionCelebration(context, appState: appState);
    }
  }

  void _showCompletionCelebration(BuildContext context, {AppState? appState}) {
    final quiz = quizzes.isNotEmpty ? quizzes.last : null;
    if (quiz == null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    // Đồng bộ lại lịch sử quiz & truyện hoàn thành lên server
    if (appState != null) {
      final childId = appState.effectiveChildProfileId;
      if (AppConfig.isValidUuid(childId)) {
        QuizService.fetchChildQuizHistory(childId!, token: appState.authToken);
      }
      appState.syncCompletedStoriesFromBackend();
    }

    final message = (correctAnswersCount == totalQuizzes)
        ? 'Hoan hô! Bé thật thông minh khi đã trả lời đúng tất cả câu đố!'
        : (correctAnswersCount > 0
            ? 'Bé đã hoàn thành bài quiz rất tốt! Cùng tiếp tục phát huy nhé!'
            : 'Bé đã rất nỗ lực! Hãy đọc lại truyện và thử lại nhé!');

    QuizCorrectDialog.show(
      context,
      quiz: quiz,
      celebrationMessage: message,
      totalQuestions: totalQuizzes,
      correctCount: correctAnswersCount,
      starsCount: starsCount,
      isLastQuestion: true,
      onReplayQuiz: () {
        replayQuiz();
      },
      onNext: () {
        // Đọc truyện khác: Quay về Thư Viện truyện (màn hình chính)
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
      onReplayStory: () {
        // Đóng QuizRewardScreen và trả về true để quay lại trang đầu của truyện
        Navigator.of(context).pop(true);
      },
    );
  }

  /// Xử lý chọn đáp án: Mỗi câu bé CHỈ ĐƯỢC CHỌN 1 LẦN DUY NHẤT
  Future<void> handleOptionSelection({
    required int index,
    required BuildContext context,
    required AppState appState,
    required Story story,
    required String? readingLogId,
  }) async {
    if (answeredIndex != null) return;
    answeredIndex = index;

    final quiz = getCurrentQuiz(story);
    final bool isCorrect = (index == quiz.correctIndex);
    if (isCorrect) {
      correctSelectedIndex = index;
      correctAnswersCount++;
    } else {
      disabledOptionIndices.add(index);
    }
    rewardClaimed = true;
    notifyListeners();

    // 1. Xac dinh storyQuizTemplateId
    final tpl = currentTemplate;
    String targetQuizId = tpl?.id ?? '';
    if (!AppConfig.isValidUuid(targetQuizId)) {
      if (currentQuizIndex < templates.length &&
          AppConfig.isValidUuid(templates[currentQuizIndex].id)) {
        targetQuizId = templates[currentQuizIndex].id;
      } else if (AppConfig.isValidUuid(story.id)) {
        targetQuizId = story.id;
      }
    }

    // 2. Xac dinh va dam bao readingLogId hop le tren Backend
    final effectiveLogId = await _ensureValidReadingLogId(
      appState: appState,
      storyId: story.id,
      candidateLogId: readingLogId,
    );

    // 2b. Ghi nhan ngay ket qua cau tra loi vao AppState (de Goc Cua Be hien thi tuc thi)
    final optionLabels = quiz.options.isNotEmpty
        ? quiz.options
        : quiz.optionDetails.map((e) => e.title).toList();
    await appState.recordQuizAnswerLocally(
      readingLogId: (effectiveLogId != null && AppConfig.isValidUuid(effectiveLogId))
          ? effectiveLogId
          : 'local-quiz-${story.id}',
      story: story,
      storyQuizTemplateId: targetQuizId,
      questionText: quiz.questionText,
      questionPicUrl: questionPicUrl,
      options: optionLabels,
      selectedOptionIndex: index,
      correctOptionIndex: quiz.correctIndex,
      isCorrect: isCorrect,
      responseTimeSeconds: questionTimer.elapsed.inSeconds,
      totalQuestions: totalQuizzes,
    );

    if (effectiveLogId == null || !AppConfig.isValidUuid(effectiveLogId)) {
      if (kDebugMode) {
        debugPrint(
          '[QuizRewardController] Khong the tao readingLogId hop le cho story=${story.id}, da luu cuc bo.',
        );
      }
      return;
    }

    // 3. Ghi nhan cau tra loi (ca DUNG lan SAI) len Backend (POST /api/child-quiz-answers)
    if (kDebugMode) {
      debugPrint(
        '[QuizRewardController] Submitting ${isCorrect ? "CORRECT" : "WRONG"} answer to POST /api/child-quiz-answers: '
        'readingLogId=$effectiveLogId, quizId=$targetQuizId, option=$index',
      );
    }

    final res = await QuizService.submitAnswer(
      readingLogId: effectiveLogId,
      storyQuizTemplateId: targetQuizId,
      selectedOptionIndex: index,
      responseTimeSeconds: questionTimer.elapsed.inSeconds,
      childProfileId: appState.effectiveChildProfileId,
      token: appState.authToken,
    );

    if (res != null) {
      lastSubmitResult = res;
      if (res.isQuizCompleted && res.stars > 0) {
        appState.addStars(res.stars);
      }
      QuizService.fetchReadingLogSummary(
        effectiveLogId,
        token: appState.authToken,
      ).then((summary) {
        if (summary != null) {
          final enriched = summary.copyWith(
            storyId: story.id,
            storyTitle: story.title,
          );
          quizSummary = enriched;
          appState.mergeRemoteQuizHistory([enriched]);
          notifyListeners();
        }
      });
      if (res.isQuizCompleted || isLastQuestion) {
        await ReadingLogService.completeReadingSession(
          readingLogId: effectiveLogId,
          token: appState.authToken,
        );
        appState.markStoryCompleted(story.id);
        await appState.syncCompletedStoriesFromBackend();
        await appState.syncQuizHistoryFromBackend();
      }
    }
  }

  Future<String?> _ensureValidReadingLogId({
    required AppState appState,
    required String storyId,
    String? candidateLogId,
  }) async {
    String? effectiveLogId = candidateLogId ?? activeReadingLogId;
    if (effectiveLogId != null && AppConfig.isValidUuid(effectiveLogId)) {
      activeReadingLogId = effectiveLogId;
      return effectiveLogId;
    }

    // 1. Tra trong danh sach phien doc da co cua be
    final cleanStoryId = storyId.toLowerCase().trim();
    String? matchedGenId;
    for (final log in appState.completedReadingLogs) {
      if (log.storyTemplateId.toLowerCase().trim() == cleanStoryId ||
          log.generatedStoryId.toLowerCase().trim() == cleanStoryId) {
        if (AppConfig.isValidUuid(log.generatedStoryId)) {
          matchedGenId = log.generatedStoryId;
        }
        if (AppConfig.isValidUuid(log.id)) {
          activeReadingLogId = log.id;
          return log.id;
        }
      }
    }

    // 2. Neu chua co ReadingLog, dam bao da co GeneratedStoryId hop le (POST /api/generated-stories/generate)
    if (AppConfig.isValidUuid(storyId)) {
      try {
        final genId = matchedGenId ??
            await appState.ensureGeneratedStoryId(storyId) ??
            storyId;
        final started = await ReadingLogService.startReadingSession(
          generatedStoryId: genId,
          token: appState.authToken,
        );
        if (started != null && AppConfig.isValidUuid(started.id)) {
          activeReadingLogId = started.id;
          return started.id;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[QuizRewardController] Loi tao reading log tu dong: $e');
        }
      }
    }

    return null;
  }

  /// Phát âm thanh câu hỏi từ file âm thanh CM đã set
  Future<void> playQuestionAudio(BuildContext context, Story story) async {
    final tpl = currentTemplate;
    final audioUrl = tpl?.questionAudioUrl;

    if (audioUrl != null && audioUrl.isNotEmpty) {
      if (isPlayingAudio) {
        await _audioService.pauseAudio();
        isPlayingAudio = false;
      } else {
        await _audioService.playAudio(
          tpl!.fullAudioUrl,
          pageNumber: currentQuizIndex + 1,
          storyTitle: 'Câu đố: ${story.title}',
        );
        isPlayingAudio = true;
      }
      notifyListeners();
    } else {
      // Fallback thông báo nếu chưa có file âm thanh
      final quiz = getCurrentQuiz(story);
      KidFriendlyAlert.showToast(
        context,
        message: 'Chú Gấu Pô đọc: "${quiz.questionText}"',
        type: KidAlertType.info,
      );
    }
  }

  Future<void> loadQuizzesFromBackend({
    required String storyId,
    required String storyTitle,
    String? token,
    AppState? appState,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      final fetched = await QuizService.fetchStoryQuizzes(
        storyId,
        token: token,
        storyTitle: storyTitle,
      );
      if (fetched.isNotEmpty) {
        templates = fetched;
        quizzes = fetched.map((t) => t.toQuizQuestion()).toList();
      }

      // Neu chua co activeReadingLogId, tra cuu hoac khoi tao phien doc
      if (activeReadingLogId == null && appState != null) {
        await appState.syncCompletedStoriesFromBackend();
        String? matchedGenId;
        for (final log in appState.completedReadingLogs) {
          if (log.storyTemplateId.toLowerCase() == storyId.toLowerCase() ||
              log.generatedStoryId.toLowerCase() == storyId.toLowerCase()) {
            matchedGenId = log.generatedStoryId;
            if (AppConfig.isValidUuid(log.id)) {
              activeReadingLogId = log.id;
            }
            break;
          }
        }

        if (activeReadingLogId == null) {
          final genId = matchedGenId ??
              await appState.ensureGeneratedStoryId(storyId) ??
              storyId;
          final started = await ReadingLogService.startReadingSession(
            generatedStoryId: genId,
            token: token,
          );
          if (started != null && AppConfig.isValidUuid(started.id)) {
            activeReadingLogId = started.id;
          }
        }

        final childId = appState.effectiveChildProfileId;
        if (activeReadingLogId == null && AppConfig.isValidUuid(childId)) {
          final history = await QuizService.fetchChildQuizHistory(
            childId!,
            token: token,
          );
          final quizIds = templates.map((q) => q.id).toSet();
          for (final item in history) {
            if (!AppConfig.isValidUuid(item.readingLogId)) continue;
            if (item.answers.any((a) => quizIds.contains(a.storyQuizTemplateId))) {
              activeReadingLogId = item.readingLogId;
              quizSummary = item;
              break;
            }
          }
        }
      }

      // Kiem tra tien do ket qua quiz cua phien doc hien tai
      // (GET /api/child-quiz-answers/reading-logs/{readingLogId})
      if (activeReadingLogId != null && AppConfig.isValidUuid(activeReadingLogId)) {
        final summary = await QuizService.fetchReadingLogSummary(
          activeReadingLogId!,
          token: token,
        );
        if (summary != null) {
          quizSummary = summary;
        }
      }
    } catch (e) {
      debugPrint('[QuizRewardController] Error loading quizzes: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }
}
