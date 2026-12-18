import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/character_mapping_service.dart';
import '../../services/quiz_service.dart';
import '../../services/reading_log_service.dart';
import '../../services/story_audio_service.dart';
import '../../services/story_service.dart';
import '../../services/vocabulary_service.dart';
import '../../state/app_state.dart';
import '../../utils/app_config.dart';
import '../../widgets/squash_stretch_character.dart';
import '../../widgets/story_player/story_canvas_view.dart';
import '../../widgets/story_player/story_firefly_painter.dart';
import '../../widgets/story_player/story_tab_bar.dart';

/// Controller Quan Ly Logic Doc Truyen Tuong Tac (StoryPlayerController)
/// Tuong duong React Hook `useStoryPlayer`:
/// Quan ly am thanh Audio, Truc thoi gian chuyen dong CM, Chuyen trang,
/// Gan vai nhan vat, Do vui (Quiz) & Hoc tu vung (Vocabulary).
class StoryPlayerController extends ChangeNotifier {
  final TickerProvider vsync;
  final Story story;
  final AppState appState;
  final String? readingLogId;
  bool isOriginalTemplate;

  // Trạng thái trang và giao diện
  int currentPageIndex = 0;
  bool isPlayingAudio = false;
  bool showEnglish = true;
  StoryPlayerTab activeTab = StoryPlayerTab.reader;
  List<StoryPage> pages = [];
  bool isLoadingPages = false;

  // Audio Service
  final StoryAudioService audioService = StoryAudioService();
  Duration audioPosition = Duration.zero;
  Duration audioDuration = Duration.zero;
  bool isNarrationActive = false;
  StreamSubscription<Duration>? _audioPosSub;
  StreamSubscription<Duration>? _audioDurSub;
  StreamSubscription<bool>? _audioStateSub;
  StreamSubscription<void>? _audioCompleteSub;
  Timer? _autoAdvanceTimer;
  Timer? _lastPageAudioTimer;
  VoidCallback? onStoryCompleted;

  // Animation & Timeline
  AnimationController? _playheadController;
  double animationDurationMs = 4200.0;
  String? _animatedOnceForPageKey;
  String? _backgroundReadyPageKey;
  String? _backgroundReadyImageUrl;
  bool _hasAudioPositionForCurrentPage = false;
  final List<FireflyParticle> particles = [];
  double screenShakeOffset = 0.0;

  // Character Action & Physics
  AnimationMode animationMode = AnimationMode.stateMachine3D;
  CharacterAction characterAction = CharacterAction.patrol;
  CharacterAction? manualToyAction;
  double manualScaleMultiplier = 1.0;
  bool? manualFlipOverride;
  Offset characterPosition = const Offset(40, 80);
  double characterScale = 1.0;
  bool flipHorizontal = false;

  // CM Slots & Animation Clips
  final Map<String, List<CharacterSlotTemplate>> slotsCacheByPage = {};
  final Set<String> _fetchedSlotPageKeys = {};
  List<CharacterSlotTemplate> activePageSlots = [];
  List<CharacterSlotTemplate> originalPageSlots = [];
  List<CharacterSlotTemplate> previousPageSlots = [];
  List<StoryAnimationClip> activeAnimationClips = [];
  final Set<String> userDraggedSlotIds = {};

  // Vocabularies
  List<VocabularyTemplate> pageVocabularies = [];
  final Map<String, VocabularyTemplate> allStoryVocabularies = {};
  final Set<String> learnedVocabIds = {};
  bool isLoadingVocabularies = false;

  // Quizzes & ReadingLog
  List<StoryQuizTemplate> quizTemplates = [];
  List<QuizQuestion> storyQuizzes = [];
  bool isLoadingQuizzes = false;
  bool isSubmittingTabQuiz = false;
  int currentTabQuizIndex = 0;
  int selectedTabQuizOption = 0;
  bool tabQuizChecked = false;
  bool tabQuizIsCorrect = false;
  int? tabQuizStars;
  String? tabQuizFeedback;
  DateTime tabQuizStartTime = DateTime.now();
  DateTime storySessionStartTime = DateTime.now();
  String? activeReadingLogId;

  /// Thoi gian be da doc cau chuyen (tinh bang giay)
  int get totalReadTimeSeconds =>
      DateTime.now().difference(storySessionStartTime).inSeconds;
  Future<ReadingLogSession?>? _startSessionFuture;
  bool isReadingSessionCompleted = false;

  // Roles & Mappings
  List<StoryRoleTemplate> storyRoles = [];
  List<UserStoryCharacterMapping> storyMappings = [];

  StoryPlayerController({
    required this.vsync,
    required this.story,
    required this.appState,
    this.readingLogId,
    this.isOriginalTemplate = false,
  });

  AnimationController get playhead =>
      _playheadController ??= AnimationController(
        vsync: vsync,
        duration: Duration(
          milliseconds: animationDurationMs.round().clamp(600, 60000),
        ),
      )..addListener(() {
          notifyListeners();
        });

  double get playheadMs {
    if (isPlayingAudio &&
        _hasAudioPositionForCurrentPage &&
        audioPosition > Duration.zero) {
      return audioPosition.inMilliseconds.toDouble();
    }
    return playhead.value * animationDurationMs;
  }

  bool get _needsBackendPagesLoad =>
      story.id.isNotEmpty &&
      (pages.isEmpty ||
          pages.length < story.totalPages ||
          pages.any(
            (p) =>
                p.id == null ||
                !AppConfig.isValidUuid(p.id) ||
                p.id!.startsWith('local-page-') ||
                p.id!.contains('fallback-page') ||
                p.textContent.trim().toLowerCase() == 'string' ||
                p.imageUrl.trim().toLowerCase() == 'string' ||
                p.imageUrl.endsWith('/string') ||
                p.imageUrl.isEmpty,
          ));

  void initialize() {
    // Khoi tao playhead controller
    playhead;

    // Lang nghe audio
    audioService.initialize();
    _audioPosSub = audioService.onPositionChanged.listen((pos) {
      audioPosition = pos;
      if (isPlayingAudio && pos > Duration.zero) {
        _hasAudioPositionForCurrentPage = true;
      }
      notifyListeners();
    });
    _audioDurSub = audioService.onDurationChanged.listen((dur) {
      audioDuration = dur;
      notifyListeners();
    });
    _audioStateSub = audioService.onPlayingStateChanged.listen((playing) {
      if (isPlayingAudio != playing) {
        isPlayingAudio = playing;
        notifyListeners();
      }
    });
    _audioCompleteSub = audioService.onPlayerComplete.listen((_) {
      _handleAudioCompleted();
    });

    storyRoles = List<StoryRoleTemplate>.from(story.roles);
    pages = List<StoryPage>.from(story.pages);
    activeReadingLogId = readingLogId;
    quizTemplates = List<StoryQuizTemplate>.from(story.quizTemplates);
    storyQuizzes = List<QuizQuestion>.from(story.allQuizzes);
    tabQuizStartTime = DateTime.now();
    storySessionStartTime = DateTime.now();

    final needLoad = _needsBackendPagesLoad;
    isLoadingPages = needLoad;

    // Bat dau phien doc truyen POST /api/reading-logs ngay lap tuc
    _startSessionFuture = startReadingSession();

    loadStoryRolesAndMappings();
    preloadStoryQuizzesAndReadingLog();
    ensureStoryPagesLoaded();

    if (!needLoad && pages.isNotEmpty) {
      currentPageIndex = (story.currentPage - 1).clamp(0, pages.length - 1);
      syncActionForCurrentPage(pages[currentPageIndex], fromInitState: true);
      preloadAllStoryVocabularies();
    }

  }

  /// Chạy timeline chuyển động của trang đúng 1 lần duy nhất từ đầu đến cuối (không lặp lại)
  void startTimelineLoop() {
    final ctrl = playhead;
    ctrl.duration = Duration(
      milliseconds: animationDurationMs.round().clamp(600, 60000),
    );
    ctrl
      ..stop()
      ..value = 0.0
      ..forward();
  }

  void toggleEnglish() {
    showEnglish = !showEnglish;
    notifyListeners();
  }

  void setActiveTab(StoryPlayerTab tab) {
    activeTab = tab;
    if (tab == StoryPlayerTab.quiz && !tabQuizChecked) {
      tabQuizStartTime = DateTime.now();
    }
    spawnFireflies();
    notifyListeners();
  }

  void setAnimationMode(AnimationMode mode) {
    animationMode = mode;
    notifyListeners();
  }

  void setCharacterAction(CharacterAction act) {
    manualToyAction = act;
    characterAction = act;
    notifyListeners();
  }

  void setScale(double scale) {
    manualScaleMultiplier = scale;
    characterScale = scale;
    notifyListeners();
  }

  void setFlip(bool flip) {
    manualFlipOverride = flip;
    flipHorizontal = flip;
    notifyListeners();
  }

  void updateCharacterPosition(Offset pos) {
    characterPosition = pos;
    notifyListeners();
  }

  void resetCharacterPosition() {
    characterPosition = const Offset(40, 80);
    notifyListeners();
  }

  void spawnFireflies() {
    // Da bo hieu ung dom dom bay theo yeu cau
    particles.clear();
  }

  void triggerScreenShake() {
    // Da bo hieu ung rung lac man hinh theo yeu cau
    screenShakeOffset = 0.0;
  }

  void _handleAudioCompleted() {
    _autoAdvanceTimer?.cancel();
    // Bỏ tự động chuyển trang khi đọc xong audio theo yêu cầu của người dùng:
    // Dừng lại ở trang hiện tại để bé tự do ngắm tranh, tương tác và chủ động click chuyển trang.
    notifyListeners();
  }

  void toggleAudio() {
    final currentPage = (pages.isNotEmpty && currentPageIndex < pages.length)
        ? pages[currentPageIndex]
        : null;
    final audioUrl = currentPage?.audioNarrationUrl;

    if (isPlayingAudio || audioService.isPlaying) {
      // Nguoi dung chu dong bam tam dung
      isNarrationActive = false;
      _autoAdvanceTimer?.cancel();
      audioService.pauseAudio();
    } else {
      // Nguoi dung bat dau nghe ke truyen
      isNarrationActive = true;
      audioPosition = Duration.zero;
      _hasAudioPositionForCurrentPage = false;
      audioService.toggleAudio(
        audioUrl,
        pageNumber: currentPageIndex + 1,
        storyTitle: story.title,
      );
      replayPageMotion();
    }
    notifyListeners();
  }

  void changePage(int newIndex, List<StoryPage> allPages, {bool? autoPlayAudio}) {
    if (newIndex < 0 || newIndex >= allPages.length) return;
    _autoAdvanceTimer?.cancel();

    // Neu autoPlayAudio duoc chi dinh, hoac isNarrationActive dang bat,
    // hoac audio dang phat (chua nghe xong audio trang hien tai):
    // Thi audio cua trang moi se tu dong duoc phat ngay lap tuc!
    final shouldPlay = autoPlayAudio ?? (isNarrationActive || isPlayingAudio || audioService.isPlaying);

    final prevSlots = List<CharacterSlotTemplate>.from(activePageSlots);
    // Reset vị trí audio cũ ngay khi lật trang để tránh playheadMs của trang mới bị nhảy sang vị trí của trang trước
    audioPosition = Duration.zero;
    audioDuration = Duration.zero;
    _hasAudioPositionForCurrentPage = false;
    currentPageIndex = newIndex;
    syncActionForCurrentPage(
      allPages[newIndex],
      previousSlots: prevSlots,
    );
    spawnFireflies();

    if (shouldPlay) {
      isNarrationActive = true;
      final newPage = allPages[newIndex];
      audioService.playAudio(
        newPage.audioNarrationUrl,
        pageNumber: newIndex + 1,
        storyTitle: story.title,
      );
    } else {
      // Neu o che do doc tham (khong phat am thanh), dung audio trang cu
      audioService.stop();
    }

    // Precache toàn diện tranh nền và nhân vật của trang tiếp theo
    _precacheNextPageArt(newIndex, allPages);

    // Cap nhat tien do doc len Backend API (PUT /api/reading-logs/{id}/progress)
    _updateProgressOnPageChange(newIndex + 1);

    notifyListeners();
  }

  void _precacheNextPageArt(int currentIndex, List<StoryPage> allPages) {
    if (currentIndex >= 0 && currentIndex < allPages.length) {
      final curr = allPages[currentIndex];
      audioService.precacheAudio(
        curr.audioNarrationUrl,
        pageNumber: curr.pageNumber,
        storyTitle: story.title,
      );
    }
    if (currentIndex + 1 < allPages.length) {
      final next = allPages[currentIndex + 1];
      _precacheUrl(next.imageUrl);
      audioService.precacheAudio(
        next.audioNarrationUrl,
        pageNumber: next.pageNumber,
        storyTitle: story.title,
      );
      final key = _pageSlotKey(next);
      final nextSlots = slotsCacheByPage[key] ?? next.slots;
      for (var i = 0; i < nextSlots.length; i++) {
        final slot = nextSlots[i];
        if (slot.isImageObject) {
          _precacheUrl(slot.fullAssetUrl);
          continue;
        }
        StoryRoleTemplate? matchedRole;
        if (slot.storyRoleTemplateId != null && slot.storyRoleTemplateId!.isNotEmpty) {
          for (final r in storyRoles) {
            if (r.id.toLowerCase() == slot.storyRoleTemplateId!.toLowerCase()) {
              matchedRole = r;
              break;
            }
          }
        } else if (storyRoles.length == 1) {
          matchedRole = storyRoles.first;
        }

        final assigned = resolveMappedKidCharacter(
          roleId: slot.storyRoleTemplateId,
          matchedRole: matchedRole,
          slotIndex: i,
        );
        final characterUrl = assigned?.avatarAsset ?? matchedRole?.defaultAssetUrl ?? slot.assetUrl;
        _precacheUrl(characterUrl);
      }
    }
  }

  void _precacheAllStoryAssets() {
    final urls = <String>{};

    for (final p in pages) {
      if (p.imageUrl.isNotEmpty && p.imageUrl.startsWith('http') && !p.imageUrl.endsWith('/string')) {
        urls.add(p.imageUrl);
      }
      for (final s in p.slots) {
        if (s.assetUrl != null &&
            s.assetUrl!.isNotEmpty &&
            s.assetUrl!.startsWith('http') &&
            !s.assetUrl!.endsWith('/string')) {
          urls.add(s.assetUrl!);
        }
      }
      final key = _pageSlotKey(p);
      final cachedSlots = slotsCacheByPage[key];
      if (cachedSlots != null) {
        for (final s in cachedSlots) {
          if (s.assetUrl != null &&
              s.assetUrl!.isNotEmpty &&
              s.assetUrl!.startsWith('http') &&
              !s.assetUrl!.endsWith('/string')) {
            urls.add(s.assetUrl!);
          }
        }
      }
    }

    for (final r in storyRoles) {
      if (r.defaultAssetUrl != null &&
          r.defaultAssetUrl!.isNotEmpty &&
          r.defaultAssetUrl!.startsWith('http') &&
          !r.defaultAssetUrl!.endsWith('/string')) {
        urls.add(r.defaultAssetUrl!);
      }
    }

    for (final m in storyMappings) {
      for (final c in appState.characters) {
        if (c.id == m.characterId && c.avatarAsset.isNotEmpty && c.avatarAsset.startsWith('http')) {
          urls.add(c.avatarAsset);
        }
      }
    }

    for (final c in appState.characters) {
      if (c.avatarAsset.isNotEmpty && c.avatarAsset.startsWith('http')) {
        urls.add(c.avatarAsset);
      }
    }

    final hero = appState.heroCharacter;
    if (hero != null && hero.avatarAsset.isNotEmpty && hero.avatarAsset.startsWith('http')) {
      urls.add(hero.avatarAsset);
    }

    // Tải trước vào RAM bằng ImageCache của Flutter
    for (final url in urls) {
      _precacheUrl(url);
    }
  }

  void _precacheUrl(String? url) {
    if (url == null) return;
    final clean = url.trim();
    if (clean.isNotEmpty && clean.startsWith('http') && !clean.endsWith('/string')) {
      try {
        NetworkImage(clean).resolve(ImageConfiguration.empty);
      } catch (_) {}
    }
  }

  /// Bat dau phien doc truyen tren Backend API (POST /api/reading-logs)
  Future<ReadingLogSession?> startReadingSession() async {
    if (activeReadingLogId != null && AppConfig.isValidUuid(activeReadingLogId)) {
      return null;
    }

    if (!AppConfig.isValidUuid(story.id)) {
      if (kDebugMode) {
        debugPrint('[StoryPlayerController] story.id khong phai UUID hop le: ${story.id}');
      }
      return null;
    }

    try {
      // Dam bao da tao GeneratedStory tren Backend (POST /api/generated-stories/generate) de lay generatedStoryId hop le
      final candidateGenId =
          await appState.ensureGeneratedStoryId(story.id) ?? story.id;
      if (kDebugMode) {
        debugPrint('[StoryPlayerController] Bat dau phien doc POST /api/reading-logs voi generatedStoryId: $candidateGenId');
      }
      final startedSession = await ReadingLogService.startReadingSession(
        generatedStoryId: candidateGenId,
        token: appState.authToken,
      );
      if (startedSession != null && AppConfig.isValidUuid(startedSession.id)) {
        activeReadingLogId = startedSession.id;
        if (kDebugMode) {
          debugPrint('[StoryPlayerController] Da tao phien doc thanh cong: activeReadingLogId=$activeReadingLogId');
        }
        notifyListeners();
        return startedSession;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[StoryPlayerController] Loi startReadingSession: $e');
      }
    }
    return null;
  }

  /// Cap nhat tien do khi be lat trang
  Future<void> _updateProgressOnPageChange(int pageNumber) async {
    if (activeReadingLogId == null && _startSessionFuture != null) {
      await _startSessionFuture;
    }
    if (activeReadingLogId != null && AppConfig.isValidUuid(activeReadingLogId)) {
      final duration = DateTime.now().difference(storySessionStartTime).inSeconds;
      if (kDebugMode) {
        debugPrint('[StoryPlayerController] Cap nhat tien do PUT /api/reading-logs/$activeReadingLogId/progress trang $pageNumber, thoi gian ${duration}s');
      }
      ReadingLogService.updateProgress(
        readingLogId: activeReadingLogId!,
        currentPage: pageNumber,
        readDurationSeconds: duration,
        token: appState.authToken,
      );
    }
  }

  Future<void> stopAudio() async {
    _autoAdvanceTimer?.cancel();
    _lastPageAudioTimer?.cancel();
    isNarrationActive = false;
    isPlayingAudio = false;
    audioPosition = Duration.zero;
    _hasAudioPositionForCurrentPage = false;
    await audioService.stop();
    notifyListeners();
  }

  /// Danh dau hoan thanh phien doc tren Backend API (PUT /api/reading-logs/{id}/complete)
  /// va dong bo danh sach truyen da doc xong (GET /api/reading-logs/child-profiles/{childProfileId}/completed)
  Future<void> completeReadingSession() async {
    await stopAudio();
    if (isReadingSessionCompleted) return;
    isReadingSessionCompleted = true;

    // 1. Dam bao da co phien doc activeReadingLogId
    if (activeReadingLogId == null || !AppConfig.isValidUuid(activeReadingLogId)) {
      if (_startSessionFuture != null) {
        await _startSessionFuture;
      }
      if (activeReadingLogId == null || !AppConfig.isValidUuid(activeReadingLogId)) {
        await startReadingSession();
      }
    }

    // 2. Goi PUT /api/reading-logs/{id}/complete
    if (activeReadingLogId != null && AppConfig.isValidUuid(activeReadingLogId)) {
      if (kDebugMode) {
        debugPrint('[StoryPlayerController] Hoan thanh truyen: goi PUT /api/reading-logs/$activeReadingLogId/complete');
      }
      await ReadingLogService.completeReadingSession(
        readingLogId: activeReadingLogId!,
        token: appState.authToken,
      );
    } else {
      if (kDebugMode) {
        debugPrint('[StoryPlayerController] Canh bao: activeReadingLogId null nen khong the goi PUT complete.');
      }
    }

    // 3. Danh dau hoan thanh cuc bo ngay lap tuc de UI duoc cap nhat tuc thi
    appState.markStoryCompleted(story.id);

    // 4. Dong bo danh sach completed va nhat ky su dung tu backend
    await appState.syncCompletedStoriesFromBackend();
    await appState.syncTodayDailyUsageFromBackend();
    appState.syncDailyUsageSummaryFromBackend();
  }

  void replayPageMotion() {
    if (activePageSlots.isEmpty) return;
    final currentPage = (pages.isNotEmpty && currentPageIndex < pages.length)
        ? pages[currentPageIndex]
        : null;
    if (currentPage == null) return;

    manualToyAction = null;
    userDraggedSlotIds.clear();
    activePageSlots = List<CharacterSlotTemplate>.from(originalPageSlots);
    activeAnimationClips = currentPage.animationClips.isNotEmpty
        ? currentPage.animationClips
        : StoryAnimationEngine.buildContextualClipsForSlots(
            slots: originalPageSlots,
            previousSlots: previousPageSlots,
            pageNumber: currentPage.pageNumber,
            storyTitle: story.title,
            characterAction: currentPage.characterAction,
          );
    startTimelineLoop();
    spawnFireflies();
    notifyListeners();
  }

  Future<void> loadStoryRolesAndMappings() async {
    try {
      final roles = await StoryService.fetchStoryRoles(
        story.id,
        token: appState.authToken,
        storyTitle: story.title,
      );
      if (roles.isNotEmpty) {
        storyRoles = roles;
        // Chỉ làm mới hiển thị cho trang hiện tại nếu trang hiện tại đã có slot;
        // TUYỆT ĐỐI KHÔNG ghi đè slotsCacheByPage của các trang chưa tải xong bằng fallback của Trang 1!
        if (pages.isNotEmpty && currentPageIndex < pages.length) {
          final current = pages[currentPageIndex];
          final currentKey = _pageSlotKey(current);
          final currentSlots = slotsCacheByPage[currentKey];
          if (currentSlots != null && currentSlots.isNotEmpty) {
            _applyPageSlots(current, currentSlots, restartTimeline: false);
          }
        }
        notifyListeners();
      }
    } catch (_) {}

    if (!isOriginalTemplate && AppConfig.isValidUuid(story.id)) {
      try {
        final effectiveGenId =
            appState.getCachedGeneratedStoryId(story.id) ?? story.id;
        final mappings = await CharacterMappingService.fetchMappingsByStory(
          effectiveGenId,
          token: appState.authToken,
        );
        if (mappings.isNotEmpty) {
          storyMappings = mappings;
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<void> ensureStoryPagesLoaded() async {
    final hasExistingPages = pages.isNotEmpty;
    // Chỉ hiển thị loading che màn hình nếu chưa có trang nào để đọc
    if (!hasExistingPages) {
      isLoadingPages = true;
      notifyListeners();
    }

    try {
      if (story.id.isNotEmpty && AppConfig.isValidUuid(story.id)) {
        final backendPages = await StoryService.fetchStoryTemplatePages(
          story.id,
          token: appState.authToken,
          storyTitle: story.title,
          totalPages: story.totalPages,
        );
        if (backendPages.isNotEmpty) {
          final mappedPages = backendPages.map((dto) {
            final bgMode = (dto.composition?.backgroundMode.isNotEmpty ?? false)
                ? dto.composition!.backgroundMode
                : 'native';
            final pageImg = bgMode == 'none'
                ? ''
                : ((dto.imageUrl.isNotEmpty &&
                        !dto.imageUrl.endsWith('/string') &&
                        dto.imageUrl.toLowerCase() != 'string' &&
                        dto.fullImageUrl.isNotEmpty)
                    ? dto.fullImageUrl
                    : (story.coverUrl.isNotEmpty &&
                            story.coverUrl.toLowerCase() != 'string'
                        ? story.coverUrl
                        : 'assets/images/Br.png'));
            final rawPageText = dto.rawText.trim();
            final pageText = (rawPageText.isNotEmpty &&
                    rawPageText.toLowerCase() != 'string' &&
                    rawPageText.toLowerCase() != 'null')
                ? rawPageText
                : '';
            final audioUrl = (dto.audioNarrationUrl != null &&
                    !dto.audioNarrationUrl!.endsWith('/string') &&
                    dto.audioNarrationUrl!.toLowerCase() != 'string')
                ? dto.audioNarrationUrl
                : AppConfig.fallbackAudioUrlForPage(dto.pageNumber);

            return StoryPage(
              id: dto.id,
              pageNumber: dto.pageNumber,
              imageUrl: pageImg,
              textContent: pageText,
              englishSubtitle: pageText,
              chapterTitle: 'Trang ${dto.pageNumber}: ${story.title}',
              narratorName: 'Chú Gấu Pô',
              audioNarrationUrl: audioUrl,
              slots: dto.slots,
              imageObjects: dto.composition?.imageObjects ?? const [],
              animationClips: dto.animationClips,
              subtitles: dto.composition?.subtitles ?? const [],
              slotExtensions: dto.composition?.slotExtensions ?? const {},
              backgroundMode: bgMode,
              backgroundScale: dto.composition?.backgroundScale ?? 1.0,
              backgroundOffsetX: dto.composition?.backgroundOffsetX ?? 0.0,
              backgroundOffsetY: dto.composition?.backgroundOffsetY ?? 0.0,
            );
          }).toList();

          mappedPages.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
          pages = mappedPages;
          if (pages.isNotEmpty && currentPageIndex < pages.length) {
            syncActionForCurrentPage(pages[currentPageIndex], fromInitState: false);
          }
        }
      }

      // Đảm bảo không còn trang nào mang ảnh/text là dummy "string"
      for (var i = 0; i < pages.length; i++) {
        final p = pages[i];
        final badImg = p.backgroundMode != 'none' &&
            (p.imageUrl.isEmpty ||
                p.imageUrl.toLowerCase() == 'string' ||
                p.imageUrl.endsWith('/string') ||
                p.imageUrl.toLowerCase().contains('story-page-default-background') ||
                p.imageUrl.toLowerCase() == 'null');
        final trimmedText = p.textContent.trim();
        final badText = trimmedText.toLowerCase() == 'string' ||
            trimmedText.toLowerCase() == 'null';
        if (badImg || badText) {
          final fallbackImg = (story.coverUrl.isNotEmpty &&
                  story.coverUrl.toLowerCase() != 'string' &&
                  !story.coverUrl.endsWith('/string'))
              ? story.coverUrl
              : 'assets/images/Br.png';
          pages[i] = StoryPage(
            id: p.id,
            pageNumber: p.pageNumber,
            imageUrl: badImg ? fallbackImg : p.imageUrl,
            textContent: badText ? '' : p.textContent,
            englishSubtitle: p.englishSubtitle,
            chapterTitle: p.chapterTitle,
            narratorName: p.narratorName,
            audioNarrationUrl: p.audioNarrationUrl ?? AppConfig.fallbackAudioUrlForPage(p.pageNumber),
            slots: p.slots,
            imageObjects: p.imageObjects,
            animationClips: p.animationClips,
            subtitles: p.subtitles,
            slotExtensions: p.slotExtensions,
            backgroundMode: p.backgroundMode,
            backgroundScale: p.backgroundScale,
            backgroundOffsetX: p.backgroundOffsetX,
            backgroundOffsetY: p.backgroundOffsetY,
          );
        }
      }

      if (pages.isNotEmpty) {
        currentPageIndex = (story.currentPage - 1).clamp(0, pages.length - 1);
        syncActionForCurrentPage(pages[currentPageIndex], fromInitState: true);
        _precacheNextPageArt(currentPageIndex, pages);
      }

      // Luôn gọi nạp Slots và Vocabularies từ server cho tất cả các trang
      await Future.wait([
        preloadAllStorySlots(),
        preloadAllStoryVocabularies(),
      ]);

      // Tải trước ngầm toàn bộ ảnh nhân vật và tranh nền vào RAM để chuyển trang tức thì
      _precacheAllStoryAssets();

      if (!hasExistingPages) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[StoryPlayerController] Error ensureStoryPagesLoaded: $e');
      }
    } finally {
      isLoadingPages = false;
      notifyListeners();
    }
  }

  /// Kiểm tra xem danh sách slot có phải là slot thật từ Backend (không phải slot tạm `auto-` hay `inherit-`) hay không
  bool _hasRealBackendSlots(List<CharacterSlotTemplate>? slots) {
    if (slots == null || slots.isEmpty) return false;
    return slots.any(
      (s) => !s.id.startsWith('auto-') && !s.id.startsWith('inherit-'),
    );
  }

  Future<void> preloadAllStorySlots() async {
    final futures = pages.map((page) async {
      final pageId = page.id;
      if (pageId == null || !AppConfig.isValidUuid(pageId)) return;
      final key = _pageSlotKey(page);
      // Đã nạp (kể cả 0 slot) hoặc đã nạp slot thật thì bỏ qua, không gọi API trùng lặp
      if (_fetchedSlotPageKeys.contains(key) || _hasRealBackendSlots(slotsCacheByPage[key])) {
        return;
      }
      _fetchedSlotPageKeys.add(key);
      try {
        final fetched = await StoryService.fetchPageSlotsCached(
          pageId,
          token: appState.authToken,
          pageNumber: page.pageNumber,
          storyId: story.id,
          storyTitle: story.title,
        );
        if (fetched.isNotEmpty) {
          slotsCacheByPage[key] = _mergeFetchedWithPageSlots(
            fetched,
            page.slots,
            slotExtensions: page.slotExtensions,
          );
        } else if (_hasRealBackendSlots(page.slots)) {
          slotsCacheByPage[key] = _mergeFetchedWithPageSlots(
            page.slots,
            const [],
            slotExtensions: page.slotExtensions,
          );
        } else {
          slotsCacheByPage[key] = const [];
        }
      } catch (_) {
        if (_hasRealBackendSlots(page.slots)) {
          slotsCacheByPage[key] = page.slots;
        } else {
          slotsCacheByPage[key] = const [];
        }
      }
    });

    await Future.wait(futures);

    // Cập nhật lại slots cho trang hiện tại sau khi nạp xong
    if (pages.isNotEmpty && currentPageIndex < pages.length) {
      final current = pages[currentPageIndex];
      final currentKey = _pageSlotKey(current);
      final loadedSlots = slotsCacheByPage[currentKey];
      if (loadedSlots != null &&
          (loadedSlots.isNotEmpty || current.imageObjects.isNotEmpty)) {
        _applyPageSlots(current, loadedSlots, restartTimeline: false);
      }
      notifyListeners();
    }
  }

  /// Khi trang truyện trên backend không có slot nhân vật, trả về danh sách rỗng (không tự sinh slot giả)
  /// Tìm danh sách Slot mẫu từ trang gần nhất (hoặc Trang 1) đã được CM thiết lập trên Backend,
  /// giúp các trang chưa có Slot tự động kế thừa vị trí nhân vật xuyên suốt cả cuốn truyện.
  List<CharacterSlotTemplate> _findReferenceBackendSlots(StoryPage targetPage) {
    // 1. Ưu tiên tìm ở các trang liền trước (từ trang hiện tại lùi về Trang 1)
    for (int i = pages.length - 1; i >= 0; i--) {
      final p = pages[i];
      if (p.pageNumber < targetPage.pageNumber) {
        final key = _pageSlotKey(p);
        final cached = slotsCacheByPage[key];
        final realSlots = (cached != null && cached.isNotEmpty)
            ? cached.where((s) => !s.id.startsWith('auto-') && !s.id.startsWith('inherit-')).toList()
            : p.slots;
        if (realSlots.isNotEmpty) return realSlots;
      }
    }
    // 2. Nếu các trang trước chưa có, tìm ở bất kỳ trang nào trong truyện đã có Slot từ Backend
    for (final p in pages) {
      final key = _pageSlotKey(p);
      final cached = slotsCacheByPage[key];
      final realSlots = (cached != null && cached.isNotEmpty)
          ? cached.where((s) => !s.id.startsWith('auto-') && !s.id.startsWith('inherit-')).toList()
          : p.slots;
      if (realSlots.isNotEmpty) return realSlots;
    }
    return const [];
  }

  /// Gộp thông tin `slotExtensions` (layer, rotation, anchor, assetUrl, roleId) và `animationClips`
  /// từ `compositionJson` sang danh sách `fetched` (từ API `/api/story-pages/{pageId}/slots`).
  List<CharacterSlotTemplate> _mergeFetchedWithPageSlots(
    List<CharacterSlotTemplate> fetched,
    List<CharacterSlotTemplate> pageSlots, {
    Map<String, StorySlotExtensionMeta> slotExtensions = const {},
  }) {
    if (fetched.isEmpty) return fetched;
    final usedPageSlotIndices = <int>{};
    final merged = <CharacterSlotTemplate>[];

    for (final rawFSlot in fetched) {
      var fSlot = rawFSlot;
      final ext = slotExtensions[fSlot.id.trim().toLowerCase()];
      if (ext != null) {
        fSlot = fSlot.copyWith(
          layer: ext.layer,
          rotation: ext.rotation,
          anchor: ext.anchor,
          storyRoleTemplateId:
              (fSlot.storyRoleTemplateId != null &&
                      fSlot.storyRoleTemplateId!.trim().isNotEmpty)
                  ? fSlot.storyRoleTemplateId
                  : ext.roleId,
          assetUrl:
              (fSlot.assetUrl != null && fSlot.assetUrl!.trim().isNotEmpty)
                  ? fSlot.assetUrl
                  : ext.assetUrl,
        );
      }

      if (pageSlots.isEmpty) {
        merged.add(fSlot);
        continue;
      }

      CharacterSlotTemplate? matchedCompSlot;
      final fRole = fSlot.storyRoleTemplateId?.trim().toLowerCase() ?? '';

      // 1. Ưu tiên khớp theo storyRoleTemplateId
      if (fRole.isNotEmpty) {
        for (var i = 0; i < pageSlots.length; i++) {
          if (usedPageSlotIndices.contains(i)) continue;
          final pRole = pageSlots[i].storyRoleTemplateId?.trim().toLowerCase() ?? '';
          if (pRole == fRole) {
            matchedCompSlot = pageSlots[i];
            usedPageSlotIndices.add(i);
            break;
          }
        }
      }

      // 2. Nếu chưa khớp, tìm theo khoảng cách (posX, posY) gần nhất (< 12% sân khấu)
      if (matchedCompSlot == null) {
        double bestDist = double.infinity;
        int? bestIdx;
        for (var i = 0; i < pageSlots.length; i++) {
          if (usedPageSlotIndices.contains(i)) continue;
          final dx = fSlot.posX - pageSlots[i].posX;
          final dy = fSlot.posY - pageSlots[i].posY;
          final dist = math.sqrt(dx * dx + dy * dy);
          if (dist < bestDist && dist <= 12.0) {
            bestDist = dist;
            bestIdx = i;
          }
        }
        if (bestIdx != null) {
          matchedCompSlot = pageSlots[bestIdx];
          usedPageSlotIndices.add(bestIdx);
        }
      }

      if (matchedCompSlot != null &&
          fSlot.animationClips.isEmpty &&
          matchedCompSlot.animationClips.isNotEmpty) {
        merged.add(
          fSlot.copyWith(
            animationClips: matchedCompSlot.animationClips
                .map((c) => c.copyWith(targetId: fSlot.id))
                .toList(),
          ),
        );
      } else {
        merged.add(fSlot);
      }
    }

    return merged;
  }

  /// Lấy danh sách các nhân vật duy nhất (theo character.id) mà bé đã chủ động gán cho truyện này
  List<MapEntry<String, KidCharacter>> _getActiveAssignedRoleCharacters() {
    if (isOriginalTemplate) return const [];
    final assignedByRole = <String, KidCharacter>{};
    final seenCharIds = <String>{};

    // 1. Kiểm tra theo danh sách storyRoles của truyện (gom theo nhân vật duy nhất)
    for (final role in storyRoles) {
      final char = appState.getMappedCharacterForRole(story.id, role.id);
      if (char != null &&
          char.isParentApproved &&
          seenCharIds.add(char.id)) {
        assignedByRole[role.id] = char;
      }
    }

    // 2. Kiểm tra từ storyMappings (Backend)
    for (final m in storyMappings) {
      if (!m.isApproved) continue;
      for (final c in appState.characters) {
        if (c.id == m.characterId &&
            c.isParentApproved &&
            seenCharIds.add(c.id)) {
          assignedByRole[m.storyRoleTemplateId] = c;
          break;
        }
      }
    }

    // 3. Kiểm tra nếu bé gán 1 nhân vật ở cấp toàn bộ truyện (storyId:*)
    final globalChar = appState.getGlobalMappedCharacterForStory(story.id);
    if (globalChar != null && seenCharIds.add(globalChar.id)) {
      final primaryRoleId = storyRoles.isNotEmpty
          ? storyRoles.first.id
          : AppState.kGlobalStoryRoleKey;
      assignedByRole[primaryRoleId] = globalChar;
    }

    return assignedByRole.entries.toList();
  }

  /// Giải quyết danh sách Slot hiệu lực cho một trang truyện:
  /// - Giữ nguyên 100% Slot gốc mà Content Manager thiết lập cho đúng trang đó trên Backend.
  /// - Gộp thêm `page.imageObjects` (ảnh phụ đặt trong compositionJson) để hiển thị và chạy chuyển động khớp CM Web.
  /// - Nếu trang đó không có Slot nhân vật nào từ CM, không tự sinh nhân vật fallback.
  List<CharacterSlotTemplate> _resolveEffectiveSlotsForPage(
    StoryPage page,
    List<CharacterSlotTemplate> rawSlots,
  ) {
    final result = <CharacterSlotTemplate>[];
    final seenIds = <String>{};
    for (final s in rawSlots) {
      if (s.id.startsWith('auto-') || s.id.startsWith('inherit-')) continue;
      if (seenIds.add(s.id.trim().toLowerCase())) {
        result.add(s);
      }
    }
    for (final imgObj in page.imageObjects) {
      if (seenIds.add(imgObj.id.trim().toLowerCase())) {
        result.add(imgObj);
      }
    }
    return result;
  }

  List<CharacterSlotTemplate> _generateFallbackSlotsForPage(StoryPage page) {
    return const [];
  }

  /// Làm mới đồng bộ Slot nhân vật trên toàn bộ các trang của truyện ngay khi bé thay đổi nhân vật
  void refreshAllPagesAfterRoleChange() {
    final keysToRemove = <String>[];
    for (final p in pages) {
      final key = _pageSlotKey(p);
      final existing = slotsCacheByPage[key];
      if (existing != null) {
        final rawOnly = existing
            .where((s) => !s.id.startsWith('auto-') && !s.id.startsWith('inherit-'))
            .toList();
        if (rawOnly.isNotEmpty) {
          slotsCacheByPage[key] = rawOnly;
        } else {
          keysToRemove.add(key);
        }
      }
    }
    for (final k in keysToRemove) {
      slotsCacheByPage.remove(k);
      _fetchedSlotPageKeys.remove(k);
    }
    if (pages.isNotEmpty && currentPageIndex < pages.length) {
      final current = pages[currentPageIndex];
      final key = _pageSlotKey(current);
      final cached = slotsCacheByPage[key];
      if (_hasRealBackendSlots(cached)) {
        _applyPageSlots(
          current,
          cached!,
          restartTimeline: false,
        );
      } else {
        _loadSlotsForPage(current, silentInitial: true);
      }
    }
    preloadAllStorySlots();
    _precacheAllStoryAssets();
    notifyListeners();
  }

  String _pageSlotKey(StoryPage page) => page.id ?? 'page-${page.pageNumber}';

  void syncActionForCurrentPage(
    StoryPage? page, {
    List<CharacterSlotTemplate>? previousSlots,
    bool fromInitState = false,
  }) {
    if (page == null) return;
    final nextPageKey = _pageSlotKey(page);
    _animatedOnceForPageKey = null;
    if (_backgroundReadyPageKey != nextPageKey ||
        _backgroundReadyImageUrl != page.imageUrl) {
      _backgroundReadyPageKey = null;
      _backgroundReadyImageUrl = null;
    }
    previousPageSlots = previousSlots != null
        ? List<CharacterSlotTemplate>.from(previousSlots)
        : const [];
    manualToyAction = null;
    manualScaleMultiplier = 1.0;
    manualFlipOverride = null;

    if (page.characterAction != null) {
      switch (page.characterAction!.toLowerCase()) {
        case 'dance':
          characterAction = CharacterAction.dance;
          break;
        case 'fly':
          characterAction = CharacterAction.fly;
          break;
        case 'stomp':
          characterAction = CharacterAction.stomp;
          break;
        case 'sleep':
          characterAction = CharacterAction.sleep;
          break;
        default:
          characterAction = CharacterAction.patrol;
      }
    } else {
      characterAction = CharacterAction.patrol;
    }

    _loadSlotsForPage(page, silentInitial: fromInitState);
    loadVocabulariesForPage(page);
    notifyListeners();
  }

  Future<void> _loadSlotsForPage(
    StoryPage page, {
    bool silentInitial = false,
  }) async {
    final key = _pageSlotKey(page);

    // 1. Nếu trang đã từng được nạp slots (kể cả 0 slot), dùng ngay từ cache, KHÔNG gọi lại API
    if (_fetchedSlotPageKeys.contains(key) && slotsCacheByPage.containsKey(key)) {
      final cached = slotsCacheByPage[key] ?? const [];
      _applyPageSlots(page, cached, restartTimeline: true);
      return;
    }

    // 2. Nếu định nghĩa trang đã có sẵn slots thật từ Backend
    if (_hasRealBackendSlots(page.slots)) {
      final enriched = _mergeFetchedWithPageSlots(
        page.slots,
        const [],
        slotExtensions: page.slotExtensions,
      );
      slotsCacheByPage[key] = enriched;
      _fetchedSlotPageKeys.add(key);
      _applyPageSlots(page, enriched, restartTimeline: true);
      return;
    }

    if (page.id == null || !AppConfig.isValidUuid(page.id)) {
      if (page.slots.isEmpty) {
        final fallback = _generateFallbackSlotsForPage(page);
        _applyPageSlots(page, fallback, restartTimeline: true);
      }
      return;
    }

    // Đánh dấu đã nạp để không bị gọi trùng lặp khi lật trang nhanh
    _fetchedSlotPageKeys.add(key);
    _applyPageSlots(page, const [], restartTimeline: false);

    List<CharacterSlotTemplate> resolvedForPage = const [];
    try {
      final fetched = await StoryService.fetchPageSlotsCached(
        page.id!,
        token: appState.authToken,
        pageNumber: page.pageNumber,
        storyId: story.id,
        storyTitle: story.title,
      );
      if (fetched.isNotEmpty) {
        resolvedForPage = _mergeFetchedWithPageSlots(
          fetched,
          page.slots,
          slotExtensions: page.slotExtensions,
        );
        slotsCacheByPage[key] = resolvedForPage;
      } else if (_hasRealBackendSlots(page.slots)) {
        resolvedForPage = _mergeFetchedWithPageSlots(
          page.slots,
          const [],
          slotExtensions: page.slotExtensions,
        );
        slotsCacheByPage[key] = resolvedForPage;
      } else {
        resolvedForPage = _generateFallbackSlotsForPage(page);
        slotsCacheByPage[key] = resolvedForPage;
      }
    } catch (_) {
      if (_hasRealBackendSlots(page.slots)) {
        resolvedForPage = page.slots;
        slotsCacheByPage[key] = resolvedForPage;
      } else {
        resolvedForPage = _generateFallbackSlotsForPage(page);
        slotsCacheByPage[key] = resolvedForPage;
      }
    }

    final currentPage = (pages.isNotEmpty && currentPageIndex < pages.length)
        ? pages[currentPageIndex]
        : null;
    if (currentPage != null && _pageSlotKey(currentPage) == key) {
      _applyPageSlots(currentPage, resolvedForPage, restartTimeline: true);
    }
  }

  void _applyPageSlots(
    StoryPage page,
    List<CharacterSlotTemplate> rawSlots, {
    bool restartTimeline = true,
  }) {
    // Giai quyet danh sach slot hieu luc (ke thua slot xuyen suot toan truyen neu trang sau chua co slot)
    final slots = _resolveEffectiveSlotsForPage(page, rawSlots);
    final explicitClips = <StoryAnimationClip>[
      ...page.animationClips,
      for (final s in slots) ...s.animationClips,
    ];
    final clips = explicitClips.isNotEmpty
        ? explicitClips
        : StoryAnimationEngine.buildContextualClipsForSlots(
            slots: slots,
            previousSlots: previousPageSlots,
            pageNumber: page.pageNumber,
            storyTitle: story.title,
            characterAction: page.characterAction,
          );
    final durationMs = StoryAnimationEngine.animationDuration(
      clips,
      slots: slots,
      minDurationMs: 1200.0,
      loopHoldMs: 0.0,
    );

    final subDuration = page.subtitles.isNotEmpty
        ? (page.subtitles.last.startMs + page.subtitles.last.durationMs)
        : 0.0;
    final effectiveDuration = math.max(durationMs, subDuration);

    originalPageSlots = List<CharacterSlotTemplate>.from(slots);
    activePageSlots = List<CharacterSlotTemplate>.from(slots);
    activeAnimationClips = clips;
    animationDurationMs = effectiveDuration;
    userDraggedSlotIds.clear();

    final pageKey = _pageSlotKey(page);
    if (slots.isNotEmpty && clips.isNotEmpty) {
      final isBgReadyForThisPage = _backgroundReadyPageKey == pageKey ||
          page.backgroundMode == 'none';
      if (isBgReadyForThisPage) {
        if (_animatedOnceForPageKey != pageKey) {
          _animatedOnceForPageKey = pageKey;
          startTimelineLoop();
        } else {
          playhead.duration = Duration(
            milliseconds: effectiveDuration.round().clamp(600, 60000),
          );
        }
      } else {
        // Giữ playhead tại 0ms cho đến khi ảnh nền trang hiện ra xong để animation không chạy mất lúc đang ẩn
        playhead
          ..stop()
          ..duration = Duration(
            milliseconds: effectiveDuration.round().clamp(600, 60000),
          )
          ..value = 0.0;
      }
    } else {
      if (_playheadController != null) {
        _playheadController!.stop();
      }
    }
    notifyListeners();
  }

  /// Được gọi từ StoryCanvasView ngay khi ảnh nền của trang hiện tại đã tải và hiển thị xong,
  /// đảm bảo mọi hiệu ứng chuyển động (phóng to/nhỏ, hiện dần, di chuyển...) chạy trọn vẹn trước mắt bé.
  void notifyPageBackgroundReady(StoryPage? page) {
    if (page == null) return;
    final currentPage = (pages.isNotEmpty && currentPageIndex < pages.length)
        ? pages[currentPageIndex]
        : null;
    if (currentPage == null) return;

    final pageKey = _pageSlotKey(page);
    if (_pageSlotKey(currentPage) != pageKey) return;

    _backgroundReadyPageKey = pageKey;
    _backgroundReadyImageUrl = page.imageUrl;

    if (activePageSlots.isNotEmpty &&
        activeAnimationClips.isNotEmpty &&
        _animatedOnceForPageKey != pageKey) {
      _animatedOnceForPageKey = pageKey;
      startTimelineLoop();
    }
  }

  /// Với mỗi nhân vật của bé, xác định nhóm vai (baseRoleName) của mapping mới nhất trên server
  Map<String, String> _latestServerBaseRoleByCharacter() {
    final result = <String, String>{};
    final latestTime = <String, DateTime>{};
    for (var i = 0; i < storyMappings.length; i++) {
      final m = storyMappings[i];
      if (!m.isApproved) continue;
      StoryRoleTemplate? role;
      for (final r in storyRoles) {
        if (r.id.toLowerCase() == m.storyRoleTemplateId.toLowerCase().trim()) {
          role = r;
          break;
        }
      }
      if (role == null) continue;
      final t = DateTime.tryParse(m.createdAt ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(i);
      final prev = latestTime[m.characterId];
      if (prev == null || !t.isBefore(prev)) {
        latestTime[m.characterId] = t;
        result[m.characterId] = role.baseRoleName.toLowerCase().trim();
      }
    }
    return result;
  }

  KidCharacter? resolveMappedKidCharacter({
    String? roleId,
    StoryRoleTemplate? matchedRole,
    int slotIndex = 0,
  }) {
    // 0. Khi dang xem mau truyen goc (Original Mode), luon tra ve null de hien thi 100% anh va vai goc tu CM
    if (isOriginalTemplate) return null;

    final cleanRoleId = roleId?.trim() ?? '';
    final effectiveRoleId = cleanRoleId.isNotEmpty
        ? cleanRoleId
        : (matchedRole?.id.trim() ?? '');

    // 1. Kiem tra mapping theo roleId truc tiep tu appState cho dung truyen nay
    if (cleanRoleId.isNotEmpty) {
      final fromState = appState.getMappedCharacterForRole(story.id, cleanRoleId);
      if (fromState != null && fromState.isParentApproved) return fromState;
    }

    // 2. Kiem tra mapping theo matchedRole.id tu appState cho dung truyen nay
    if (matchedRole != null &&
        matchedRole.id.isNotEmpty &&
        matchedRole.id != cleanRoleId) {
      final fromMatched = appState.getMappedCharacterForRole(
        story.id,
        matchedRole.id,
      );
      if (fromMatched != null && fromMatched.isParentApproved) {
        return fromMatched;
      }
    }

    // 2.5. Kiểm tra theo nhóm vai diễn cùng tên gốc (ví dụ: Thỏ 1, Thỏ 2, Thỏ 3 -> đều thuộc nhóm "Thỏ")
    if (matchedRole != null && matchedRole.baseRoleName.isNotEmpty) {
      final fromBaseKey = appState.getMappedCharacterForBaseRoleName(
        story.id,
        matchedRole.baseRoleName,
      );
      if (fromBaseKey != null && fromBaseKey.isParentApproved) {
        return fromBaseKey;
      }

      final targetBase = matchedRole.baseRoleName.toLowerCase().trim();
      for (final r in storyRoles) {
        if (r.baseRoleName.toLowerCase().trim() == targetBase) {
          final fromGroup = appState.getMappedCharacterForRole(story.id, r.id);
          if (fromGroup != null && fromGroup.isParentApproved) {
            return fromGroup;
          }
        }
      }
    }

    // 3. Kiểm tra từ storyMappings (Backend) CHỈ KHI trong phiên hiện tại bé chưa chủ động phân vai mới trong AppState
    // (Nếu bé đã chọn phân vai trong AppState, các vai bé không chọn tức là bé muốn để mặc định CM, không lấy lịch sử cũ trên server đè vào)
    if (effectiveRoleId.isNotEmpty) {
      final hasLocalSessionAssignments =
          appState.hasAnyLocalRoleMappingForStory(story.id);
      final isCleared = appState.isRoleExplicitlyCleared(
        story.id,
        effectiveRoleId,
        roleName: matchedRole?.baseRoleName,
      );
      if (!hasLocalSessionAssignments && !isCleared) {
        final targetBase = matchedRole?.baseRoleName.toLowerCase().trim() ?? '';
        final candidateRoleIds = <String>{
          effectiveRoleId.toLowerCase(),
          if (targetBase.isNotEmpty)
            for (final r in storyRoles)
              if (r.baseRoleName.toLowerCase().trim() == targetBase)
                r.id.toLowerCase(),
        };

        final latestBaseByChar = _latestServerBaseRoleByCharacter();
        for (final m in storyMappings) {
          if (!m.isApproved) continue;
          if (!candidateRoleIds.contains(
            m.storyRoleTemplateId.toLowerCase().trim(),
          )) {
            continue;
          }
          // Server không xóa mapping cũ khi bé đổi vai (ví dụ trước gán Thỏ, sau gán Rùa),
          // nên chỉ chấp nhận mapping thuộc nhóm vai MỚI NHẤT mà nhân vật này được gán.
          final latestBase = latestBaseByChar[m.characterId];
          if (latestBase != null &&
              targetBase.isNotEmpty &&
              latestBase != targetBase) {
            continue;
          }
          // Nếu nhân vật này đã được bé gán sang một vai khác ở phiên hiện tại, bỏ qua mapping cũ trên server
          if (appState.isCharacterAssignedToAnotherRoleInStory(
            storyId: story.id,
            characterId: m.characterId,
            currentRoleId: effectiveRoleId,
            currentBaseRoleName: matchedRole?.baseRoleName,
          )) {
            continue;
          }
          for (final c in appState.characters) {
            if (c.id == m.characterId && c.isParentApproved) return c;
          }
        }
      }

      // QUY TẮC QUAN TRỌNG:
      // Nếu slot trên trang này đã gắn với một roleId cụ thể (ví dụ slot của Rùa hoặc slot của Thỏ),
      // và bé KHÔNG gán nhân vật cho vai này (chỉ gán cho vai kia), thì PHẢI trả về null
      // để vai này giữ nguyên hình ảnh gốc của Content Manager tại đúng vị trí đó!
      // Tuyệt đối không lấy nhân vật đã gán của vai kia đắp sang slotIndex == 0.
      return null;
    }

    // 4. Chỉ khi slot trên trang này hoàn toàn KHÔNG có roleId cụ thể từ Backend:
    if (slotIndex == 0) {
      final globalChar = appState.getGlobalMappedCharacterForStory(story.id);
      if (globalChar != null && globalChar.isParentApproved) {
        return globalChar;
      }
      if (storyRoles.length <= 1) {
        final primaryChar = appState.getPrimaryMappedCharacterForStory(story.id);
        if (primaryChar != null && primaryChar.isParentApproved) {
          return primaryChar;
        }
      }
    }

    return null;
  }

  List<StoryStageSlotItem> buildStageSlotItems(StoryPage? currentPage) {
    if (activePageSlots.isEmpty) return const [];
    final pageNum = currentPage?.pageNumber ?? (currentPageIndex + 1);
    final items = <StoryStageSlotItem>[];
    final usedCharacterIdsOnPage = <String>{};

    for (var slotIndex = 0; slotIndex < activePageSlots.length; slotIndex++) {
      final rawSlot = activePageSlots[slotIndex];
      final effectiveSlot = rawSlot.copyWith(
        scale: (rawSlot.scale * manualScaleMultiplier).clamp(0.1, 5.0),
        flipHorizontal: manualFlipOverride ?? rawSlot.flipHorizontal,
      );

      final isDragged = userDraggedSlotIds.contains(rawSlot.id);
      final renderState = isDragged
          ? SlotRenderState(
              x: effectiveSlot.posX,
              y: effectiveSlot.posY,
              scale: effectiveSlot.scale,
              rotation: effectiveSlot.rotation,
              opacity: 1.0,
            )
          : StoryAnimationEngine.evaluateSlotAnimation(
              effectiveSlot,
              activeAnimationClips,
              playheadMs,
              slotIndex: slotIndex,
              totalSlots: activePageSlots.length,
              allPageSlots: activePageSlots,
            );

      // Ảnh phụ (imageObjects) từ compositionJson: hiển thị nguyên bản ảnh CM và chạy đúng animation,
      // không bao giờ gán đè bằng nhân vật của bé
      if (rawSlot.isImageObject) {
        items.add(
          StoryStageSlotItem(
            slot: effectiveSlot,
            renderState: renderState,
            imageUrl: effectiveSlot.fullAssetUrl,
            cmReferenceImageUrl: effectiveSlot.fullAssetUrl,
            isKidCharacter: false,
            fallbackAssetPath: null,
            displayName: rawSlot.displayLabel ?? 'Ảnh phụ',
            speechPhrase: '',
            flipHorizontal: effectiveSlot.flipHorizontal,
          ),
        );
        continue;
      }

      StoryRoleTemplate? matchedRole;
      final slotExt = currentPage?.slotExtensions[rawSlot.id.trim().toLowerCase()];
      final effectiveSlotRoleId =
          (rawSlot.storyRoleTemplateId != null &&
                  rawSlot.storyRoleTemplateId!.trim().isNotEmpty)
              ? rawSlot.storyRoleTemplateId!.trim()
              : (slotExt?.roleId ?? '');

      if (effectiveSlotRoleId.isNotEmpty) {
        for (final r in storyRoles) {
          if (r.id.toLowerCase() == effectiveSlotRoleId.toLowerCase()) {
            matchedRole = r;
            break;
          }
        }
        // Nếu danh sách storyRoles từ API /roles chưa kịp tải xong, dựng ngay thông tin vai chuẩn từ compositionJson.slotExtensions & assets
        if (matchedRole == null && slotExt != null) {
          matchedRole = StoryRoleTemplate(
            id: effectiveSlotRoleId,
            storyTemplateId: story.id,
            roleName: slotExt.roleName ?? 'Nhân vật',
            defaultAssetUrl: slotExt.assetUrl,
          );
        }
      } else if (storyRoles.length == 1) {
        matchedRole = storyRoles.first;
      }

      KidCharacter? activeKidChar = resolveMappedKidCharacter(
        roleId: effectiveSlotRoleId.isNotEmpty
            ? effectiveSlotRoleId
            : rawSlot.storyRoleTemplateId,
        matchedRole: matchedRole,
        slotIndex: slotIndex,
      );

      // Dam bao 1 nhan vat cua be khong bi ve trung 2 lan tren cung 1 trang
      if (activeKidChar != null) {
        if (usedCharacterIdsOnPage.contains(activeKidChar.id)) {
          activeKidChar = null;
        } else {
          usedCharacterIdsOnPage.add(activeKidChar.id);
        }
      }
      final displayName = activeKidChar?.name ?? matchedRole?.roleName ?? 'Nhân vật';
      final fallbackAsset = _localFallbackAssetForRole(
        matchedRole?.roleName ?? displayName,
        pageNum,
      );

      String? cmReferenceUrl;
      if (effectiveSlot.fullAssetUrl.isNotEmpty) {
        cmReferenceUrl = effectiveSlot.fullAssetUrl;
      } else if (matchedRole != null &&
          matchedRole.fullDefaultAssetUrl.isNotEmpty) {
        cmReferenceUrl = matchedRole.fullDefaultAssetUrl;
      } else if (fallbackAsset != null && fallbackAsset.isNotEmpty) {
        cmReferenceUrl = fallbackAsset;
      }

      final isKidCharacter =
          activeKidChar != null && activeKidChar.avatarAsset.isNotEmpty;

      String primaryUrl = '';
      if (isKidCharacter) {
        primaryUrl = activeKidChar.avatarAsset;
      } else if (cmReferenceUrl != null) {
        primaryUrl = cmReferenceUrl;
      }

      final speech = currentPage?.characterSpeech ??
          activeKidChar?.voicePhrase ??
          _contextualSpeechForRole(displayName, pageNum);

      items.add(
        StoryStageSlotItem(
          slot: effectiveSlot,
          renderState: renderState,
          imageUrl: primaryUrl,
          cmReferenceImageUrl: cmReferenceUrl,
          isKidCharacter: isKidCharacter,
          fallbackAssetPath: fallbackAsset,
          displayName: displayName,
          speechPhrase: speech,
          flipHorizontal: effectiveSlot.flipHorizontal,
        ),
      );

      if (kDebugMode) {
        debugPrint(
          '[StoryPlayer] Trang $pageNum Slot $slotIndex (Vai: "${matchedRole?.roleName ?? "Chưa rõ"}" - RoleId: ${rawSlot.storyRoleTemplateId ?? "null"}) -> '
          '${activeKidChar != null ? "Gán thành công nhân vật: \"${activeKidChar.name}\"" : "Dùng mẫu gốc Content Manager"}',
        );
      }
    }

    return items;
  }

  String? _localFallbackAssetForRole(String roleName, int pageNumber) {
    final lower = '${roleName.toLowerCase()} ${story.title.toLowerCase()}';
    if (lower.contains('bobby') || lower.contains('khu vườn')) {
      switch (pageNumber) {
        case 1:
          return 'assets/images/bobby-di-bo.webp';
        case 2:
          return 'assets/images/bobby-chinh-dien.webp';
        case 3:
          return 'assets/images/bobby-nhay.webp';
        case 4:
          return 'assets/images/bobby-dung-phai.webp';
        case 5:
          return 'assets/images/bobby-ngoi.webp';
        default:
          return 'assets/images/bobby-dung-phai.webp';
      }
    }
    return null;
  }

  String _contextualSpeechForRole(String roleName, int pageNumber) {
    if (roleName.toLowerCase().contains('bobby')) {
      switch (pageNumber) {
        case 1:
          return 'Gâu gâu! Chiếc lá vàng đang bay đi đâu thế nhỉ?';
        case 2:
          return 'Đi chậm lại một chút để không làm đổ chậu cây nhé!';
        case 3:
          return 'Ôi, có một mầm cây bé xíu bên lối đi kìa!';
        case 4:
          return 'Tớ sẽ đứng chắn gió bảo vệ mầm cây nhỏ!';
        case 5:
          return 'Biết quan tâm chăm sóc cũng là một món quà thật ấm áp!';
      }
    }
    return 'Chào bé! Cùng $roleName khám phá trang truyện này nhé!';
  }

  Future<void> loadVocabulariesForPage(StoryPage? page) async {
    if (page == null) return;
    final pageId = page.id ?? '';
    if (!AppConfig.isValidUuid(pageId)) return;

    isLoadingVocabularies = true;
    notifyListeners();

    try {
      final list = await VocabularyService.fetchPageVocabularies(
        pageId,
        token: appState.authToken,
        pageNumber: page.pageNumber,
        storyTitle: story.title,
      );
      pageVocabularies = list;
      for (final v in list) {
        allStoryVocabularies[v.id] = v;
      }
    } catch (_) {
    } finally {
      isLoadingVocabularies = false;
      notifyListeners();
    }
  }

  Future<void> preloadAllStoryVocabularies() async {
    final syncFuture = appState.ensureLearnedVocabulariesSynced(
      storyId: story.id,
    );
    final targetPages = pages.isNotEmpty ? pages : story.pages;
    for (final page in targetPages) {
      final pageId = page.id ?? '';
      if (!AppConfig.isValidUuid(pageId)) continue;
      try {
        final list = await VocabularyService.fetchPageVocabularies(
          pageId,
          token: appState.authToken,
          pageNumber: page.pageNumber,
          storyTitle: story.title,
        );
        for (final v in list) {
          allStoryVocabularies[v.id] = v;
        }
        if (pages.isNotEmpty &&
            currentPageIndex < pages.length &&
            pages[currentPageIndex].id == pageId &&
            list.isNotEmpty) {
          pageVocabularies = list;
        }
      } catch (_) {}
    }

    await syncFuture;

    final storyCompleted =
        story.isCompleted || appState.completedStoryIds.contains(story.id);
    final hasAnyLearnedInStory = allStoryVocabularies.values.any(
      (v) =>
          appState.learnedVocabIds.contains(v.id) ||
          appState.learnedVocabIds.contains(v.id.toLowerCase()),
    );
    if (storyCompleted &&
        !appState.hasServerSyncedVocabularies &&
        !hasAnyLearnedInStory &&
        allStoryVocabularies.isNotEmpty) {
      await appState.mergeRemoteLearnedVocabularies(
        allStoryVocabularies.values.toList(),
      );
    }

    for (final v in allStoryVocabularies.values) {
      if (appState.learnedVocabIds.contains(v.id) ||
          appState.learnedVocabIds.contains(v.id.toLowerCase())) {
        learnedVocabIds.add(v.id);
        learnedVocabIds.add(v.id.toLowerCase());
      }
    }
    notifyListeners();
  }

  void markVocabLearned(String vocabId) {
    learnedVocabIds.add(vocabId);
    learnedVocabIds.add(vocabId.toLowerCase());
    spawnFireflies();
    notifyListeners();
  }

  /// Goi GET /api/story-vocabulary/{id} de lay chi tiet tu vung khi be cham hoc
  Future<VocabularyTemplate> inspectVocabularyDetail(
    VocabularyTemplate vocab,
  ) async {
    if (AppConfig.isValidUuid(vocab.id)) {
      try {
        final detail = await VocabularyService.fetchVocabularyById(
          vocab.id,
          token: appState.authToken,
        );
        if (detail != null) {
          allStoryVocabularies[detail.id] = detail;
          final idx = pageVocabularies.indexWhere((v) => v.id == detail.id);
          if (idx >= 0) {
            pageVocabularies[idx] = detail;
          }
          notifyListeners();
          return detail;
        }
      } catch (_) {}
    }
    return vocab;
  }

  ReadingLogQuizSummary? activeQuizSummary;

  Future<void> preloadStoryQuizzesAndReadingLog() async {
    if (storyQuizzes.isEmpty) {
      isLoadingQuizzes = true;
      notifyListeners();
    }
    try {
      final fetched = await QuizService.fetchStoryQuizzes(
        story.id,
        token: appState.authToken,
        storyTitle: story.title,
      );
      if (fetched.isNotEmpty) {
        quizTemplates = fetched;
        storyQuizzes = fetched.map((q) => q.toQuizQuestion()).toList();
        if (currentTabQuizIndex >= storyQuizzes.length) {
          currentTabQuizIndex = 0;
        }
      }
    } catch (_) {
    } finally {
      isLoadingQuizzes = false;
      notifyListeners();
    }

    final childProfileId = appState.effectiveChildProfileId;

    // 1. Kiem tra danh sach truyen da doc xong tren Backend (GET /api/reading-logs/child-profiles/{childProfileId}/completed)
    if (AppConfig.isValidUuid(childProfileId)) {
      await appState.syncCompletedStoriesFromBackend();
    }

    // 2. Dam bao da bat dau phien doc
    if (activeReadingLogId == null || !AppConfig.isValidUuid(activeReadingLogId)) {
      if (_startSessionFuture != null) {
        await _startSessionFuture;
      }
      if (activeReadingLogId == null || !AppConfig.isValidUuid(activeReadingLogId)) {
        await startReadingSession();
      }
    }

    // 3. Tra cuu lich su lam quiz cua be neu chua co activeQuizSummary
    if (activeQuizSummary == null && AppConfig.isValidUuid(childProfileId)) {
      try {
        final history = await QuizService.fetchChildQuizHistory(
          childProfileId!,
          token: appState.authToken,
        );
        if (history.isNotEmpty) {
          final quizIds = quizTemplates.map((q) => q.id).toSet();
          ReadingLogQuizSummary? matched;
          for (final item in history) {
            if (!AppConfig.isValidUuid(item.readingLogId)) continue;
            final matchesStory = item.answers.any(
              (a) => quizIds.contains(a.storyQuizTemplateId),
            );
            if (matchesStory) {
              matched = item;
              break;
            }
          }
          if (matched != null) {
            activeQuizSummary = matched;
            notifyListeners();
          }
        }
      } catch (_) {}
    }

    // 4. Neu da co activeReadingLogId, kiem tra tom tat ket qua quiz cua phien doc nay
    // (GET /api/child-quiz-answers/reading-logs/{readingLogId})
    if (activeReadingLogId != null && AppConfig.isValidUuid(activeReadingLogId)) {
      try {
        final summary = await QuizService.fetchReadingLogSummary(
          activeReadingLogId!,
          token: appState.authToken,
        );
        if (summary != null) {
          activeQuizSummary = summary;
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  void selectTabQuizOption(int idx) {
    selectedTabQuizOption = idx;
    notifyListeners();
  }

  Future<void> checkTabQuizAnswer() async {
    if (isSubmittingTabQuiz || storyQuizzes.isEmpty) return;
    final idx = currentTabQuizIndex.clamp(0, storyQuizzes.length - 1);
    final currentQuiz = storyQuizzes[idx];
    final template = idx < quizTemplates.length ? quizTemplates[idx] : null;
    final elapsedSeconds = DateTime.now()
        .difference(tabQuizStartTime)
        .inSeconds
        .clamp(0, 600);

    // Đảm bảo có phiên đọc hợp lệ trước khi gửi đáp án lên backend
    if (activeReadingLogId == null || !AppConfig.isValidUuid(activeReadingLogId)) {
      if (_startSessionFuture != null) {
        await _startSessionFuture;
      }
      if (activeReadingLogId == null || !AppConfig.isValidUuid(activeReadingLogId)) {
        await startReadingSession();
      }
    }

    SubmitQuizAnswerResult? serverResult;
    final logIdToSend = (activeReadingLogId != null && AppConfig.isValidUuid(activeReadingLogId))
        ? activeReadingLogId!
        : '00000000-0000-0000-0000-000000000000';
    final quizIdToSend = (template != null && AppConfig.isValidUuid(template.id))
        ? template.id
        : (AppConfig.isValidUuid(story.id) ? story.id : '00000000-0000-0000-0000-000000000000');

    isSubmittingTabQuiz = true;
    notifyListeners();
    try {
      serverResult = await QuizService.submitAnswer(
        readingLogId: logIdToSend,
        storyQuizTemplateId: quizIdToSend,
        selectedOptionIndex: selectedTabQuizOption,
        responseTimeSeconds: elapsedSeconds,
        childProfileId: appState.effectiveChildProfileId,
        token: appState.authToken,
      );
    } finally {
      isSubmittingTabQuiz = false;
      notifyListeners();
    }

    if (serverResult != null) {
      final starsAwarded = serverResult.isQuizCompleted && serverResult.stars > 0
          ? serverResult.stars
          : (serverResult.isCorrect ? 5 : 0);
      if (starsAwarded > 0) {
        appState.addStars(starsAwarded);
        spawnFireflies();
      } else {
        triggerScreenShake();
      }
      tabQuizChecked = true;
      tabQuizIsCorrect = serverResult.isCorrect;
      tabQuizStars = starsAwarded;
      tabQuizFeedback = serverResult.message.isNotEmpty
          ? serverResult.message
          : (serverResult.isCorrect
              ? currentQuiz.celebrationMessage
              : 'Bé thử xem lại đáp án đúng màu xanh nhé!');

      // Đồng bộ ReadingLogQuizSummary từ GET /api/child-quiz-answers/reading-logs/{readingLogId}
      await appState.recordQuizAnswerLocally(
        readingLogId: (AppConfig.isValidUuid(logIdToSend) &&
                logIdToSend != '00000000-0000-0000-0000-000000000000')
            ? logIdToSend
            : 'local-quiz-${story.id}',
        story: story,
        storyQuizTemplateId: quizIdToSend,
        questionText: currentQuiz.questionText,
        questionPicUrl: currentQuiz.visualClueUrl,
        options: currentQuiz.options,
        selectedOptionIndex: selectedTabQuizOption,
        correctOptionIndex: serverResult.correctOptionIndex,
        isCorrect: serverResult.isCorrect,
        responseTimeSeconds: elapsedSeconds,
        totalQuestions: storyQuizzes.length,
      );

      if (AppConfig.isValidUuid(logIdToSend) &&
          logIdToSend != '00000000-0000-0000-0000-000000000000') {
        QuizService.fetchReadingLogSummary(
          logIdToSend,
          token: appState.authToken,
        ).then((summary) {
          if (summary != null) {
            final enriched = summary.copyWith(
              storyId: story.id,
              storyTitle: story.title,
            );
            activeQuizSummary = enriched;
            appState.mergeRemoteQuizHistory([enriched]);
            notifyListeners();
          }
        });
      }

      // Nếu hoàn thành toàn bộ quiz của truyện
      if (serverResult.isQuizCompleted) {
        appState.markStoryCompleted(story.id);
        appState.syncCompletedStoriesFromBackend();
        appState.syncQuizHistoryFromBackend();
      }

      notifyListeners();
      return;
    }

    // Local fallback
    final isCorrect = selectedTabQuizOption == currentQuiz.correctIndex;
    await appState.recordQuizAnswerLocally(
      readingLogId: (activeReadingLogId != null &&
              AppConfig.isValidUuid(activeReadingLogId))
          ? activeReadingLogId!
          : 'local-quiz-${story.id}',
      story: story,
      storyQuizTemplateId: quizIdToSend,
      questionText: currentQuiz.questionText,
      questionPicUrl: currentQuiz.visualClueUrl,
      options: currentQuiz.options,
      selectedOptionIndex: selectedTabQuizOption,
      correctOptionIndex: currentQuiz.correctIndex,
      isCorrect: isCorrect,
      responseTimeSeconds: elapsedSeconds,
      totalQuestions: storyQuizzes.length,
    );
    final localStars = isCorrect ? currentQuiz.rewardStars : 0;
    if (isCorrect) {
      appState.addStars(localStars);
      spawnFireflies();
    } else {
      triggerScreenShake();
    }
    tabQuizChecked = true;
    tabQuizIsCorrect = isCorrect;
    tabQuizStars = localStars;
    tabQuizFeedback = isCorrect
        ? currentQuiz.celebrationMessage
        : 'Chưa chính xác rồi! Đáp án đúng đã được tô sáng màu xanh lá cho bé nhé!';
    notifyListeners();
  }

  void nextTabQuiz(VoidCallback onOpenRewardScreen) {
    if (currentTabQuizIndex < storyQuizzes.length - 1) {
      currentTabQuizIndex++;
      selectedTabQuizOption = 0;
      tabQuizChecked = false;
      tabQuizIsCorrect = false;
      tabQuizStars = null;
      tabQuizFeedback = null;
      tabQuizStartTime = DateTime.now();
      spawnFireflies();
      notifyListeners();
    } else {
      onOpenRewardScreen();
    }
  }

  @override
  void dispose() {
    if (!isReadingSessionCompleted &&
        activeReadingLogId != null &&
        AppConfig.isValidUuid(activeReadingLogId)) {
      final duration = DateTime.now().difference(storySessionStartTime).inSeconds;
      ReadingLogService.updateProgress(
        readingLogId: activeReadingLogId!,
        currentPage: currentPageIndex + 1,
        readDurationSeconds: duration,
        token: appState.authToken,
      );
    }
    _autoAdvanceTimer?.cancel();
    _audioCompleteSub?.cancel();
    _audioPosSub?.cancel();
    _audioDurSub?.cancel();
    _audioStateSub?.cancel();
    _lastPageAudioTimer?.cancel();
    audioService.dispose();
    _playheadController?.dispose();
    super.dispose();
  }
}

