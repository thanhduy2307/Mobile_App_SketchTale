import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_config.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/app_screen_background.dart';
import '../../widgets/kid_friendly_alert.dart';
import '../../widgets/story_player/story_audio_player_card.dart';
import '../../widgets/story_player/story_canvas_view.dart';
import '../../widgets/story_player/story_fullscreen_subtitle_bar.dart';
import '../../widgets/story_player/story_header_bar.dart';
import '../../widgets/story_player/story_player_bottom_bar.dart';
import '../../widgets/story_player/story_quiz_tab.dart';
import '../../widgets/story_player/story_tab_bar.dart';
import '../../widgets/story_player/story_text_card.dart';
import '../../widgets/story_player/story_vocabulary_tab.dart';
import '../quiz_reward/quiz_reward_screen.dart';
import 'dialogs/content_report_dialog.dart';
import 'dialogs/role_assignment_sheet.dart';
import 'dialogs/story_finished_dialog.dart';
import 'dialogs/vocab_detail_sheet.dart';
import 'story_player_controller.dart';

export '../../widgets/story_player/story_tab_bar.dart' show StoryPlayerTab;
export 'story_player_controller.dart';
export 'story_player_styles.dart';

/// TrĂ¬nh Äá»c Truyá»‡n TÆ°Æ¡ng TĂ¡c Tráº» Em - Bá»‘ cá»¥c "SĂ¡ch Má»Ÿ 2 Cá»™t" (2-column split layout)
/// Tá»‘i Æ°u cho mĂ n hĂ¬nh tablet ngang tá»‰ lá»‡ 16:10 (2560x1600px), hiá»ƒn thá»‹ trá»n váº¹n trong 1 khung hĂ¬nh (100vh).
class StoryPlayerScreen extends StatefulWidget {
  final AppState appState;
  final Story story;
  final String? readingLogId;
  final bool isOriginalTemplate;

  const StoryPlayerScreen({
    super.key,
    required this.appState,
    required this.story,
    this.readingLogId,
    this.isOriginalTemplate = false,
  });

  @override
  State<StoryPlayerScreen> createState() => _StoryPlayerScreenState();
}

class _StoryPlayerScreenState extends State<StoryPlayerScreen>
    with TickerProviderStateMixin {
  /// áº¨n táº¡m thá»i cĂ¡c Tab Tá»« Vá»±ng, Äá»‘ Vui, Hoáº¡t Hoáº¡ theo yĂªu cáº§u (giá»¯ nguyĂªn code dĂ¹ng láº¡i sau)
  static const bool _showExtraTabs = false;

  late final StoryPlayerController _controller;
  final ScrollController _scrollController = ScrollController();
  bool _isFullscreen = false;

  @override
  void initState() {
    super.initState();
    _controller = StoryPlayerController(
      vsync: this,
      story: widget.story,
      appState: widget.appState,
      readingLogId: widget.readingLogId,
      isOriginalTemplate: widget.isOriginalTemplate,
    )..initialize();

    // Äá»“ng bá»™ tá»« vá»±ng bĂ© Ä‘Ă£ há»c tá»« Backend Ä‘á»ƒ tĂ´ xanh chĂ­nh xĂ¡c ngay khi má»Ÿ truyá»‡n
    widget.appState.ensureLearnedVocabulariesSynced(storyId: widget.story.id);
    widget.appState.setStoryReadingActive(true);

    _controller.onStoryCompleted = () {
      if (!mounted) return;
      if (_isFullscreen) {
        setState(() => _isFullscreen = false);
      }
      StoryFinishedDialog.show(
        context,
        storyTitle: widget.story.title,
        onOpenQuizReward: _openQuizRewardScreen,
      );
    };
  }

  @override
  void dispose() {
    widget.appState.setStoryReadingActive(false);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    KidFriendlyAlert.showToast(context, message: message);
  }

  /// Bấm vào từ vựng: tự động gọi API học từ vựng ngay lập tức và mở bảng xem nghĩa / nghe phát âm
  Future<void> _openVocabularyDetail(VocabularyTemplate vocab) async {
    final wasPlaying = _controller.isPlayingAudio;
    if (wasPlaying) {
      await _controller.audioService.pauseAudio();
    }

    // Gọi ngay API ghi nhận bé đã học từ vựng (không cần bấm nút "Bé đã hiểu")
    _controller.markVocabLearned(vocab.id);
    widget.appState.markVocabularyLearned(
      vocab,
      storyId: widget.story.id,
      storyTitle: widget.story.title,
      readingLogId: _controller.activeReadingLogId ?? _controller.readingLogId,
      currentPage: _controller.currentPageIndex + 1,
      readDurationSeconds: _controller.totalReadTimeSeconds,
    );

    if (!mounted) return;
    await VocabDetailSheet.show(
      context,
      vocab: vocab,
      isLearned: true,
      onShowToast: _showToast,
      onInspectVocab: _controller.inspectVocabularyDetail,
      onListenAudio: (v) => widget.appState.recordVocabularyListen(
        v,
        storyId: widget.story.id,
        storyTitle: widget.story.title,
      ),
    );
    if (wasPlaying && mounted) {
      await _controller.audioService.resumeAudio();
    }
  }

  void _openQuizRewardScreen() {
    _controller.stopAudio();
    _controller.completeReadingSession();
    widget.appState.markStoryCompleted(widget.story.id);
    final storyForQuiz = widget.story.copyWith(
      quiz: _controller.storyQuizzes.isNotEmpty
          ? _controller.storyQuizzes.first
          : widget.story.quiz,
      quizTemplates: _controller.quizTemplates.isNotEmpty
          ? _controller.quizTemplates
          : widget.story.quizTemplates,
      isCompleted: true,
    );
    Navigator.of(context)
        .push<bool>(
          MaterialPageRoute(
            builder: (_) => QuizRewardScreen(
              appState: widget.appState,
              story: storyForQuiz,
              readingLogId: _controller.activeReadingLogId,
            ),
          ),
        )
        .then((replayFromStart) {
          if (replayFromStart == true && mounted) {
            _controller.setActiveTab(StoryPlayerTab.reader);
            final pages = _controller.pages.isNotEmpty
                ? _controller.pages
                : widget.story.pages;
            if (pages.isNotEmpty) {
              _controller.changePage(0, pages, autoPlayAudio: false);
              _controller.replayPageMotion();
            }
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    return AppScreenBackground(
      child: ListenableBuilder(
        listenable: Listenable.merge([_controller, widget.appState]),
        builder: (context, _) {
          if (_controller.isLoadingPages) {
          return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: Text(
                  widget.story.title,
                  style: AppTypography.headlineSm(color: AppColors.onSurface),
                ),
              ),
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppLoadingLogo(size: 80),
                    const SizedBox(height: 20),
                    Text(
                      'Đang Mở Cuốn Truyện Kỳ Diệu...',
                      style: AppTypography.headlineMd(color: AppColors.primary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Bé chờ một xíu nhé, các trang sách đang mở ra...',
                      style: AppTypography.bodySm(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            );
          }

          final pages = _controller.pages.isNotEmpty
              ? _controller.pages
              : widget.story.pages;

          if (pages.isEmpty) {
          return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              body: Center(
                child: AppEmptyState(
                  icon: Icons.menu_book_rounded,
                  title: 'Chưa có nội dung cho câu chuyện này',
                  message: 'Đang Mở Cuốn Truyện Kỳ Diệu...',
                  actionLabel: 'Quay Lại',
                  onAction: () => Navigator.of(context).pop(),
                ),
              ),
            );
          }

          final currentPage =
              (_controller.currentPageIndex < pages.length)
              ? pages[_controller.currentPageIndex]
              : pages.first;

          final vocabList = _controller.allStoryVocabularies.values.isNotEmpty
              ? _controller.allStoryVocabularies.values.toList()
              : _controller.pageVocabularies;

          if (_isFullscreen) {
            final stageSlots = _controller.buildStageSlotItems(currentPage);
            final bgMode = currentPage?.backgroundMode ?? 'native';
            final rawImg = currentPage?.imageUrl ?? '';
            final effectiveImage = bgMode == 'none'
                ? ''
                : ((rawImg.isNotEmpty &&
                        rawImg.toLowerCase() != 'string' &&
                        !rawImg.toLowerCase().endsWith('/string') &&
                        !rawImg
                            .toLowerCase()
                            .contains('story-page-default-background') &&
                        rawImg.toLowerCase() != 'null')
                    ? rawImg
                    : ((widget.story.coverUrl.isNotEmpty &&
                            widget.story.coverUrl.toLowerCase() != 'string' &&
                            !widget.story.coverUrl
                                .toLowerCase()
                                .endsWith('/string'))
                        ? widget.story.coverUrl
                        : 'assets/images/Br.png'));
            final currentPageId = (currentPage?.id ?? '').toLowerCase();
            final List<VocabularyTemplate> combinedVocabs = [
              ..._controller.pageVocabularies.where(
                (v) =>
                    currentPageId.isEmpty ||
                    v.storyPageTemplateId.isEmpty ||
                    v.storyPageTemplateId.toLowerCase() == currentPageId,
              ),
              if (currentPage != null && currentPage.vocabularies.isNotEmpty)
                ...currentPage.vocabularies,
              ..._controller.allStoryVocabularies.values.where(
                (v) =>
                    currentPageId.isEmpty ||
                    v.storyPageTemplateId.isEmpty ||
                    v.storyPageTemplateId.toLowerCase() == currentPageId,
              ),
            ];
            final rawContent = (currentPage?.textContent ?? '').trim();
            final effectiveContent = (rawContent.isNotEmpty &&
                    rawContent.toLowerCase() != 'string' &&
                    rawContent.toLowerCase() != 'null')
                ? rawContent
                : '';
            final isLastPage = _controller.currentPageIndex >= pages.length - 1;

            return Scaffold(
              backgroundColor: Colors.black,
              body: SafeArea(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoryCanvasView(
                      key: ValueKey(
                        'fullscreen-canvas-${currentPage?.id ?? _controller.currentPageIndex}',
                      ),
                      imageUrl: effectiveImage,
                      fallbackImageUrl: widget.story.coverUrl,
                      backgroundMode: bgMode,
                      chapterTitle: currentPage?.chapterTitle ??
                          'Trang ${_controller.currentPageIndex + 1} / ${pages.length}',
                      category: widget.story.category,
                      subtitleText: '',
                      stageSlots: stageSlots,
                      heroCharacter: widget.appState.heroCharacter,
                      backgroundScale: currentPage?.backgroundScale ?? 1.0,
                      backgroundOffsetX: currentPage?.backgroundOffsetX ?? 0.0,
                      backgroundOffsetY: currentPage?.backgroundOffsetY ?? 0.0,
                      onBackgroundReady: () =>
                          _controller.notifyPageBackgroundReady(currentPage),
                    ),

                    // Thanh Ä‘iá»u khiá»ƒn ná»•i phĂ­a trĂªn
                    Positioned(
                      top: 22,
                      left: 32,
                      right: 32,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Material(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              onTap: () =>
                                  setState(() => _isFullscreen = false),
                              borderRadius: BorderRadius.circular(999),
                              child: const SizedBox(
                                height: 44,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.fullscreen_exit_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Thu nhỏ',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                height: 44,
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${_controller.currentPageIndex + 1}/${pages.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 44,
                                height: 44,
                                child: Material(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: const CircleBorder(),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    onPressed: _controller.toggleAudio,
                                    icon: Icon(
                                      _controller.isPlayingAudio
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                    tooltip: _controller.isPlayingAudio
                                        ? 'Tạm dừng'
                                        : 'Nghe kể',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Phá»¥ Ä‘á» cháº¡y bĂªn dÆ°á»›i (sub cháº¡y theo audio nhÆ° CM) + nĂºt chuyá»ƒn trang
                    Positioned(
                      left: 32,
                      right: 32,
                      bottom: 24,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: Material(
                              color: Colors.black.withValues(alpha: 0.65),
                              shape: const CircleBorder(),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                onPressed: _controller.currentPageIndex > 0
                                    ? () => _controller.changePage(
                                          _controller.currentPageIndex - 1,
                                          pages,
                                        )
                                    : null,
                                icon: Icon(
                                  Icons.chevron_left_rounded,
                                  color: _controller.currentPageIndex > 0
                                      ? Colors.white
                                      : Colors.white38,
                                  size: 30,
                                ),
                                tooltip: 'Trang trước',
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Center(
                              child: StoryFullscreenSubtitleBar(
                                textContent: effectiveContent,
                                englishSubtitle: currentPage?.englishSubtitle,
                                showEnglish: _controller.showEnglish,
                                audioPosition: _controller.audioPosition,
                                audioDuration: _controller.audioDuration,
                                isPlayingAudio: _controller.isPlayingAudio,
                                vocabularies: combinedVocabs,
                                learnedVocabIds: {
                                  ..._controller.learnedVocabIds,
                                  ...widget.appState.learnedVocabIds,
                                },
                                onVocabTap: _openVocabularyDetail,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: Material(
                              color: isLastPage
                                  ? const Color(0xFFF59E0B)
                                  : Colors.black.withValues(alpha: 0.65),
                              shape: const CircleBorder(),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                onPressed: isLastPage
                                    ? () {
                                        _controller.stopAudio();
                                        setState(() => _isFullscreen = false);
                                        _controller.completeReadingSession();
                                        StoryFinishedDialog.show(
                                          context,
                                          storyTitle: widget.story.title,
                                          onOpenQuizReward: _openQuizRewardScreen,
                                        );
                                      }
                                    : () => _controller.changePage(
                                          _controller.currentPageIndex + 1,
                                          pages,
                                        ),
                                icon: Icon(
                                  isLastPage
                                      ? Icons.check_rounded
                                      : Icons.chevron_right_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                                tooltip: isLastPage ? 'Hoàn thành' : 'Trang tiếp',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 1440,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Thanh Header trĂªn cĂ¹ng (~62px): "< ThÆ° viá»‡n" | TĂªn truyá»‡n + cháº¥m trang "1/5" | "NhĂ¢n váº­t"
                        StoryHeaderBar(
                          title: widget.story.title,
                          currentPageIndex: _controller.currentPageIndex,
                          totalPages: pages.length,
                          onPageDotTap: (index) =>
                              _controller.changePage(index, pages),
                          showEnglish: _controller.showEnglish,
                          onToggleEnglish: _controller.toggleEnglish,
                          onReportTap: () => ContentReportDialog.show(
                            context,
                            storyId: widget.story.id,
                            token: widget.appState.authToken,
                            onShowToast: _showToast,
                          ),
                          onBackPressed: () => Navigator.of(context).pop(),
                          showRolesButton: true,
                          onRolesTap: () => RoleAssignmentSheet.show(
                            context,
                            appState: widget.appState,
                            story: widget.story,
                            storyRoles: _controller.storyRoles,
                            storyMappings: _controller.storyMappings,
                            onShowToast: _showToast,
                            onRolesChanged: () {
                              _controller.isOriginalTemplate = false;
                              _controller.refreshAllPagesAfterRoleChange();
                              setState(() {});
                            },
                          ),
                        ),

                        const SizedBox(height: 10),

                        // 2. Playful Mode Tab Bar (áº¨n táº¡m thá»i theo yĂªu cáº§u, giá»¯ nguyĂªn code dĂ¹ng láº¡i sau)
                        if (_showExtraTabs) ...[
                          StoryTabBar(
                            activeTab: _controller.activeTab,
                            onTabChanged: (tab) => _controller.setActiveTab(tab),
                            vocabCount: vocabList.length,
                            quizCount: _controller.storyQuizzes.length,
                          ),
                          const SizedBox(height: 10),
                        ],

                        // 3. Khu vá»±c ná»™i dung chĂ­nh (100% chiá»u cao cĂ²n láº¡i, khĂ´ng cuá»™n toĂ n mĂ n hĂ¬nh)
                        Expanded(
                          child: _controller.activeTab == StoryPlayerTab.reader
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // Cá»˜T TRĂI - CHá»¦ THá»‚ CHĂNH (chiáº¿m 60% chiá»u rá»™ng, cao 100%): Khung áº£nh minh há»a trang truyá»‡n hiá»ƒn thá»‹ Ä‘á»§ 4 gĂ³c
                                    Expanded(
                                      flex: 68,
                                      child: Builder(
                                        builder: (context) {
                                          final stageSlots = _controller
                                              .buildStageSlotItems(currentPage);
                                          final bgMode =
                                              currentPage?.backgroundMode ??
                                                  'native';
                                          final rawImg =
                                              currentPage?.imageUrl ?? '';
                                          final effectiveImage = bgMode == 'none'
                                              ? ''
                                              : ((rawImg.isNotEmpty &&
                                                      rawImg.toLowerCase() !=
                                                          'string' &&
                                                      !rawImg
                                                          .toLowerCase()
                                                          .endsWith(
                                                            '/string',
                                                          ) &&
                                                      !rawImg
                                                          .toLowerCase()
                                                          .contains(
                                                            'story-page-default-background',
                                                          ) &&
                                                      rawImg.toLowerCase() !=
                                                          'null')
                                                  ? rawImg
                                                  : ((widget.story.coverUrl
                                                              .isNotEmpty &&
                                                          widget.story.coverUrl
                                                                  .toLowerCase() !=
                                                              'string' &&
                                                          !widget.story.coverUrl
                                                              .toLowerCase()
                                                              .endsWith(
                                                                '/string',
                                                              ))
                                                      ? widget.story.coverUrl
                                                      : 'assets/images/Br.png'));

                                          return AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 380,
                                            ),
                                            switchInCurve: Curves.easeOut,
                                            switchOutCurve: Curves.easeIn,
                                            layoutBuilder: (
                                              currentChild,
                                              previousChildren,
                                            ) {
                                              return Stack(
                                                fit: StackFit.expand,
                                                alignment: Alignment.center,
                                                children: <Widget>[
                                                  ...previousChildren,
                                                  if (currentChild != null)
                                                    currentChild,
                                                ],
                                              );
                                            },
                                            child: StoryCanvasView(
                                              key: ValueKey(
                                                'canvas-page-${currentPage?.id ?? _controller.currentPageIndex}',
                                              ),
                                              imageUrl: effectiveImage,
                                              fallbackImageUrl:
                                                  widget.story.coverUrl,
                                              backgroundMode: bgMode,
                                              chapterTitle:
                                                  currentPage?.chapterTitle ??
                                                  'Trang ${_controller.currentPageIndex + 1} / ${pages.length}',
                                              category: widget.story.category,
                                              subtitleText: '',
                                              stageSlots: stageSlots,
                                              heroCharacter:
                                                  widget.appState.heroCharacter,
                                              backgroundScale:
                                                  currentPage?.backgroundScale ??
                                                      1.0,
                                              backgroundOffsetX:
                                                  currentPage?.backgroundOffsetX ??
                                                      0.0,
                                              backgroundOffsetY:
                                                  currentPage?.backgroundOffsetY ??
                                                      0.0,
                                              fillContainer: true,
                                              onBackgroundReady: () =>
                                                  _controller
                                                      .notifyPageBackgroundReady(
                                                    currentPage,
                                                  ),
                                              topRightOverlay: Tooltip(
                                                message: 'Xem toàn màn hình',
                                                child: Material(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.55),
                                                  shape: const CircleBorder(),
                                                  child: InkWell(
                                                    onTap: () => setState(
                                                      () => _isFullscreen =
                                                          true,
                                                    ),
                                                    customBorder:
                                                        const CircleBorder(),
                                                    child: const Padding(
                                                      padding:
                                                          EdgeInsets.all(8),
                                                      child: Icon(
                                                        Icons
                                                            .fullscreen_rounded,
                                                        color: Colors.white,
                                                        size: 22,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),

                                    // Khoáº£ng cĂ¡ch gap 16px giá»¯a 2 cá»™t
                                    const SizedBox(width: 16),

                                    // Cá»˜T PHáº¢I (chiáº¿m 40% chiá»u rá»™ng, cao 100%, xáº¿p dá»c 3 thĂ nh pháº§n khĂ´ng trĂ n mĂ n hĂ¬nh)
                                    Expanded(
                                      flex: 32,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          // Pháº§n 1 (~62% chiá»u cao cá»™t pháº£i): Khung Ä‘á»c chá»¯ "GĂ³c Äá»c Truyá»‡n Cá»§a BĂ©"
                                          Expanded(
                                            flex: 62,
                                            child: Builder(
                                              builder: (context) {
                                                final currentPageId =
                                                    (currentPage?.id ?? '')
                                                        .toLowerCase();
                                                final List<VocabularyTemplate>
                                                combinedVocabs = [
                                                  ..._controller
                                                      .pageVocabularies
                                                      .where(
                                                        (v) =>
                                                            currentPageId
                                                                .isEmpty ||
                                                            v.storyPageTemplateId
                                                                .isEmpty ||
                                                            v.storyPageTemplateId
                                                                    .toLowerCase() ==
                                                                currentPageId,
                                                      ),
                                                  if (currentPage != null &&
                                                      currentPage
                                                          .vocabularies
                                                          .isNotEmpty)
                                                    ...currentPage.vocabularies,
                                                  if (currentPage != null &&
                                                      currentPage.vocab != null)
                                                    VocabularyTemplate(
                                                      id: 'embedded_${currentPage.pageNumber}',
                                                      storyPageTemplateId:
                                                          currentPage.id ?? '',
                                                      word: currentPage
                                                          .vocab!
                                                          .word,
                                                      meaning: currentPage
                                                          .vocab!
                                                          .definition,
                                                    ),
                                                  ..._controller
                                                      .allStoryVocabularies
                                                      .values
                                                      .where(
                                                        (v) =>
                                                            currentPageId
                                                                .isEmpty ||
                                                            v.storyPageTemplateId
                                                                .isEmpty ||
                                                            v.storyPageTemplateId
                                                                    .toLowerCase() ==
                                                                currentPageId,
                                                      ),
                                                ];
                                                final Map<
                                                  String,
                                                  VocabularyTemplate
                                                >
                                                dedupMap = {};
                                                for (final v in combinedVocabs) {
                                                  final key = v.word
                                                      .trim()
                                                      .toLowerCase();
                                                  if (key.isNotEmpty &&
                                                      !dedupMap.containsKey(
                                                        key,
                                                      )) {
                                                    dedupMap[key] = v;
                                                  }
                                                }
                                                final effectiveVocabs =
                                                    dedupMap.values.toList();

                                                final rawContent =
                                                    (currentPage?.textContent ??
                                                            '')
                                                        .trim();
                                                final effectiveContent =
                                                    (rawContent.isNotEmpty &&
                                                        rawContent
                                                                .toLowerCase() !=
                                                            'string' &&
                                                        rawContent
                                                                .toLowerCase() !=
                                                            'null')
                                                    ? rawContent
                                                    : '';

                                                return StoryTextCard(
                                                  textContent: effectiveContent,
                                                  englishSubtitle: currentPage
                                                      ?.englishSubtitle,
                                                  showEnglish:
                                                      _controller.showEnglish,
                                                  narratorName:
                                                      currentPage
                                                          ?.narratorName ??
                                                      'Chú Gấu Pô',
                                                  audioPosition:
                                                      _controller.audioPosition,
                                                  audioDuration:
                                                      _controller.audioDuration,
                                                  isPlayingAudio: _controller
                                                      .isPlayingAudio,
                                                  onSeekAudio: (pos) =>
                                                      _controller.audioService
                                                          .seek(pos),
                                                  vocabularies: effectiveVocabs,
                                                  learnedVocabIds: {
                                                    ..._controller.learnedVocabIds,
                                                    ...widget.appState.learnedVocabIds,
                                                  },
                                                  onVocabTap:
                                                      _openVocabularyDetail,
                                                );
                                              },
                                            ),
                                          ),

                                          const SizedBox(height: 10),

                                          // Pháº§n 2 (~18% chiá»u cao cá»™t pháº£i): Thanh Ä‘iá»u khiá»ƒn Audio thu gá»n (1 hĂ ng)
                                          Expanded(
                                            flex: 18,
                                            child: StoryAudioPlayerCard(
                                              isPlaying:
                                                  _controller.isPlayingAudio,
                                              position:
                                                  _controller.audioPosition,
                                              duration:
                                                  _controller.audioDuration,
                                              onTogglePlay:
                                                  _controller.toggleAudio,
                                              onSeek: (pos) => _controller
                                                  .audioService
                                                  .seek(pos),
                                              onRewind5s: () => _controller
                                                  .audioService
                                                  .rewind5Seconds(),
                                              narratorName:
                                                  currentPage?.narratorName ??
                                                  'Chú Gấu Pô',
                                              audioUrl: currentPage
                                                  ?.audioNarrationUrl,
                                            ),
                                          ),

                                          const SizedBox(height: 10),

                                          // Pháº§n 3 (~16% chiá»u cao cá»™t pháº£i): Cá»¥m nĂºt chuyá»ƒn trang ghim á»Ÿ Ä‘Ă¡y
                                          Expanded(
                                            flex: 16,
                                            child: StoryPlayerBottomBar(
                                              currentPageIndex:
                                                  _controller.currentPageIndex,
                                              totalPages: pages.length,
                                              onPrevPage: () =>
                                                  _controller.changePage(
                                                    _controller
                                                            .currentPageIndex -
                                                        1,
                                                    pages,
                                                  ),
                                              onNextPage: () =>
                                                  _controller.changePage(
                                                    _controller
                                                            .currentPageIndex +
                                                        1,
                                                    pages,
                                                  ),
                                              onPageSelect: (idx) =>
                                                  _controller.changePage(
                                                    idx,
                                                    pages,
                                                  ),
                                              onFinishStory: () {
                                                _controller.stopAudio();
                                                _controller
                                                    .completeReadingSession();
                                                StoryFinishedDialog.show(
                                                  context,
                                                  storyTitle:
                                                      widget.story.title,
                                                  onOpenQuizReward:
                                                      _openQuizRewardScreen,
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : SingleChildScrollView(
                                  controller: _scrollController,
                                  physics: const BouncingScrollPhysics(),
                                  child: _controller.activeTab ==
                                          StoryPlayerTab.vocabulary
                                      ? StoryVocabularyTab(
                                          vocabList: vocabList,
                                          learnedVocabIds: {
                                            ..._controller.learnedVocabIds,
                                            ...widget.appState.learnedVocabIds,
                                          },
                                          isLoading: _controller
                                              .isLoadingVocabularies,
                                          storyTitle: widget.story.title,
                                          onVocabTap: _openVocabularyDetail,
                                          onBackToReader: () => _controller
                                              .setActiveTab(
                                                StoryPlayerTab.reader,
                                              ),
                                          onGoToQuiz: () => _controller
                                              .setActiveTab(
                                                StoryPlayerTab.quiz,
                                              ),
                                        )
                                      : StoryQuizTab(
                                          quizList: _controller.storyQuizzes,
                                          currentQuizIndex: _controller
                                              .currentTabQuizIndex,
                                          selectedOption: _controller
                                              .selectedTabQuizOption,
                                          quizChecked:
                                              _controller.tabQuizChecked,
                                          quizIsCorrect:
                                              _controller.tabQuizIsCorrect,
                                          isLoading:
                                              _controller.isLoadingQuizzes,
                                          isSubmitting:
                                              _controller.isSubmittingTabQuiz,
                                          earnedStars: _controller.tabQuizStars,
                                          feedbackMessage:
                                              _controller.tabQuizFeedback,
                                          onSelectOption: (idx) => _controller
                                              .selectTabQuizOption(idx),
                                          onCheckAnswer:
                                              _controller.checkTabQuizAnswer,
                                          onNextQuiz: () =>
                                              _controller.nextTabQuiz(
                                                _openQuizRewardScreen,
                                              ),
                                          onBackToReader: () => _controller
                                              .setActiveTab(
                                                StoryPlayerTab.reader,
                                              ),
                                          onOpenRewardScreen:
                                              _openQuizRewardScreen,
                                        ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
      },
    ),
  );
}
}
