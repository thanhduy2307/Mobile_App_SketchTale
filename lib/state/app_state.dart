import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/child_profile_service.dart';
import '../services/generated_story_service.dart';
import '../services/story_service.dart';
import '../services/auth_service.dart';
import '../services/character_mapping_service.dart';
import '../services/char_type_service.dart';
import '../services/content_report_service.dart';
import '../services/reading_log_service.dart';
import '../services/character_service.dart';
import '../services/vocabulary_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_config.dart';

import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  static AppState? current;
  // Kid Profile Data
  String kidName = 'Bé Bống';
  int stars = 120;
  int streakDays = 3;
  int screenTimeMinutesAllowed = 45;
  int screenTimeUsedToday = 20;
  int remainingTimeMinutesAllowed = 45;
  int dailyCharacterLimit = 5;
  int remainingCharacterLimit = 5;
  int parentCredits =
      3690; // Parent balance for AI Vision (-30) & Character Gen (-150 / -50)
  bool isLoggedIn = false;
  bool isInitializingSession = true;
  String? authToken;
  String? refreshToken;
  String userRole = 'Child'; // "Child", "Parent", "Admin", "ContentManager"
  String? childUsername;
  UserProfile? userProfile;
  String? selectedGenderTheme; // 'boy' hoac 'girl'

  bool get hasSelectedGenderTheme =>
      selectedGenderTheme != null && selectedGenderTheme!.isNotEmpty;

  void selectGenderTheme(String theme) {
    selectedGenderTheme = theme;
    notifyListeners();
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString('sketchtale_gender_theme', theme);
    }).catchError((_) {});
  }

  void resetGenderTheme() {
    selectedGenderTheme = null;
    notifyListeners();
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove('sketchtale_gender_theme');
    }).catchError((_) {});
  }

  /// ID (GUID) của tài khoản User đang đăng nhập (lấy từ UserProfile, giải mã JWT token, hoặc Active Profile)
  String? get currentUserId =>
      (userProfile?.id != null && AppConfig.isValidUuid(userProfile!.id))
      ? userProfile!.id
      : (AppConfig.extractUserIdFromJwt(authToken) ??
            (AppConfig.isValidUuid(activeChildProfile?.id)
                ? activeChildProfile?.id
                : null));

  // Active Child Profile from Swagger /api/child-profiles
  ChildProfile? activeChildProfile;
  List<ChildProfile> childProfiles = [];
  bool isLoadingProfiles = false;
  String? customAvatarPath;

  /// Đường dẫn ảnh đại diện của bé đồng bộ theo cài đặt của Phụ Huynh / Bé
  String get childAvatarAsset {
    if (customAvatarPath != null && customAvatarPath!.isNotEmpty) {
      return customAvatarPath!;
    }
    if (activeChildProfile != null) {
      return activeChildProfile!.avatarAssetPath;
    }
    final lower = kidName.toLowerCase();
    if (lower.contains('bống') ||
        lower.contains('đổng') ||
        lower.contains('bong') ||
        lower.contains('dong')) {
      return 'assets/images/child-avatars/child-01.png';
    }
    if (lower.contains('bo') || lower.contains('bơ') || lower.contains('bảo')) {
      return 'assets/images/child-avatars/child-02.png';
    }
    if (lower.contains('mimi') ||
        lower.contains('mi mi') ||
        lower.contains('mây') ||
        lower.contains('may')) {
      return 'assets/images/child-avatars/child-03.png';
    }
    return 'assets/images/child-avatars/child-01.png';
  }

  void setCustomAvatar(String path) {
    customAvatarPath = path;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) {
          prefs.setString('sketchtale_child_avatar', path);
        })
        .catchError((_) {});
  }

  /// ID hợp lệ của hồ sơ trẻ em (ChildProfileId) dùng cho các API
  String? get effectiveChildProfileId {
    if (activeChildProfile != null &&
        AppConfig.isValidUuid(activeChildProfile!.id)) {
      return activeChildProfile!.id;
    }
    for (final p in childProfiles) {
      if (AppConfig.isValidUuid(p.id) &&
          p.id != '00000000-0000-0000-0000-000000000000') {
        return p.id;
      }
    }
    return AppConfig.extractUserIdFromJwt(authToken);
  }

  // Character Types loaded from /api/char-types
  List<CharType> charTypes = [];
  bool isLoadingCharTypes = false;

  // Selected Story for Reading & Role assignment
  late Story currentStory;

  // Character Roles Assignment
  KidCharacter? heroCharacter;
  KidCharacter? companionCharacter;
  final Map<String, UserStoryCharacterMapping> storyRoleMappings = {};

  // List of kid's characters
  List<KidCharacter> characters = [];

  /// Danh sách các nhân vật đã được Ba Mẹ phê duyệt
  List<KidCharacter> get approvedCharacters =>
      characters.where((c) => c.isParentApproved).toList();

  // List of all interactive stories
  List<Story> stories = [];

  // Story Templates & Education Themes loaded from API
  List<StoryTemplate> storyTemplates = [];
  List<EducationTheme> educationThemes = [];
  List<EducationTheme> childAllowedThemes = [];
  List<StoryTemplate> parentRecommendedStoryTemplates = [];
  List<GeneratedStoryModel> childGeneratedStories = [];
  final Map<String, String> generatedStoryIdByTemplateId = {};
  bool isLoadingStories = false;
  bool isLoadingStoryPages = false;
  String? storyLoadError;

  /// True whenever any global backend fetch is in flight
  bool get isAnyLoading =>
      isLoadingStories ||
      isLoadingProfiles ||
      isLoadingCharTypes ||
      isLoadingStoryPages;

  // Filter for Library
  String selectedCategory = 'Tất Cả';

  // ==========================================
  // FALLBACK & OFFLINE RESILIENCE STATUS
  // ==========================================
  final Map<String, bool> _fallbackStatus = {
    'Hồ Sơ Của Bé': false,
    'Thư Viện Truyện': false,
    'Chủng Loại Nhân Vật': false,
  };

  Map<String, bool> get fallbackStatus => Map.unmodifiable(_fallbackStatus);

  /// Whether any active service is currently operating in fallback mode
  bool get isFallbackMode =>
      _fallbackStatus.values.any((isFallback) => isFallback);

  /// List of features currently running in fallback mode
  List<String> get activeFallbackFeatures =>
      _fallbackStatus.entries.where((e) => e.value).map((e) => e.key).toList();

  void setFallbackStatus(String feature, bool isFallback) {
    if (_fallbackStatus[feature] != isFallback) {
      _fallbackStatus[feature] = isFallback;
      notifyListeners();
    }
  }

  /// Refreshes all core backend data at once and updates fallback status
  Future<void> syncAllData() async {
    await Future.wait([
      fetchChildProfiles(),
      fetchStoryTemplates(),
      fetchCharTypes(),
      if (authToken != null && authToken!.isNotEmpty) fetchUserProfile(),
    ]);
  }

  // Drawing Canvas State
  List<List<DrawingPoint>> strokeLines = [];
  Color currentBrushColor = const Color(0xFFF59E0B);
  double currentBrushSize = 8.0;
  bool isEraserMode = false;
  bool isCameraScannerMode = false;
  String selectedPersonality = 'Dũng Sĩ'; // 'Dũng Sĩ', 'Thú Cưng', 'Phù Thủy'

  /// Whether the child has daily character creation attempts left
  bool get canCreateCharacter =>
      activeChildProfile?.canCreateCharacter ?? (remainingCharacterLimit > 0);

  /// Whether parent has enough credit for Stage 1 vision analysis (30 credits)
  bool get canAffordAnalyze => parentCredits >= 30;

  /// Whether parent has enough credit for Stage 2 character generation (150 credits)
  bool get canAffordGenerate => parentCredits >= 150;

  /// Whether parent has enough credit for character regeneration (50 credits)
  bool get canAffordRegenerate => parentCredits >= 50;

  /// Whether parent has sufficient credits for full 2-stage creation (180 credits)
  bool get canAffordFullCreation => parentCredits >= 180;

  /// Whether the child has remaining screen time today
  bool get hasRemainingScreenTime =>
      activeChildProfile?.hasRemainingTime ?? (remainingTimeMinutesAllowed > 0);

  static const emptyQuiz = QuizQuestion(
    questionText: '',
    visualClueUrl: '',
    options: [],
    optionEmojis: [],
    correctIndex: 0,
    celebrationTitle: '',
    celebrationMessage: '',
  );

  static const emptyStory = Story(
    id: '',
    title: 'Chưa có câu chuyện',
    subtitle: '',
    coverUrl: '',
    ageRange: '',
    category: '',
    totalPages: 0,
    currentPage: 0,
    isCompleted: false,
    durationMinutes: 0,
    rating: 0.0,
    narrator: '',
    characterName: '',
    pages: [],
    quiz: emptyQuiz,
  );

  AppState() {
    current = this;
    _initializeInitialData();
    restoreSession();
  }

  Timer? _tokenRefreshTimer;

  void _startTokenRefreshTimer() {
    _tokenRefreshTimer?.cancel();
    // Token co thoi han song 60 phut theo Section 1 cua AUTH_CONTROLLER_README.md.
    // Chu dong lam moi moi 45 phut khi nguoi dung dang hoat dong de tranh bi het han dot ngot.
    _tokenRefreshTimer = Timer.periodic(const Duration(minutes: 45), (timer) async {
      if (isLoggedIn && (authToken != null || refreshToken != null)) {
        if (kDebugMode) {
          debugPrint('[AppState] Dinh ky 45 phut: Chu dong lam moi token ngam...');
        }
        await refreshSession();
      } else {
        timer.cancel();
      }
    });
  }

  void _stopTokenRefreshTimer() {
    _tokenRefreshTimer?.cancel();
    _tokenRefreshTimer = null;
  }

  void _initializeInitialData() {
    characters = [];
    _completedStoryIds.clear();
    heroCharacter = null;
    companionCharacter = null;

    storyTemplates = [];
    stories = [];
    currentStory = emptyStory;
  }

  Future<void> login(
    String name, {
    String? token,
    String? refreshToken,
    String? username,
    String? role,
    UserProfile? profile,
    String? avatarPath,
  }) async {
    // Dọn sạch dữ liệu bộ nhớ của tài khoản trước đó để không bị rò rỉ
    characters = [];
    _completedStoryIds.clear();
    stories = stories.map((s) => s.copyWith(isCompleted: false)).toList();
    selectedGenderTheme = null; // Yeu cau chon khong gian khi dang nhap moi

    if (name.trim().isNotEmpty) {
      kidName = name.trim();
    }
    if (avatarPath != null && avatarPath.isNotEmpty) {
      customAvatarPath = avatarPath;
    }
    if (token != null) {
      authToken = token;
    }
    if (refreshToken != null) {
      this.refreshToken = refreshToken;
    }
    if (username != null) {
      childUsername = username;
    }
    if (role != null) {
      userRole = role;
    }
    if (profile != null) {
      userProfile = profile;
    }
    isLoggedIn = true;

    // Immediately resolve child ID from JWT token so ChildProfileId is never empty or fallback
    final extractedUserId = AppConfig.extractUserIdFromJwt(token);
    if (extractedUserId != null) {
      if (activeChildProfile == null ||
          !AppConfig.isValidUuid(activeChildProfile?.id)) {
        activeChildProfile = ChildProfile(
          id: extractedUserId,
          nickName: kidName,
          dailyTimeLimit: screenTimeMinutesAllowed,
          remainingTimeLimit: remainingTimeMinutesAllowed,
          dailyCharacterLimit: dailyCharacterLimit,
          remainingCharacterLimit: remainingCharacterLimit,
          stars: stars,
          streakDays: streakDays,
        );
      }
    }

    notifyListeners();
    ApiClient.instance.updateToken(authToken);
    _startTokenRefreshTimer();

    // Persist session to SharedPreferences (LocalStorage on Web)
    try {
      WidgetsFlutterBinding.ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sketchtale_logged_in', true);
      if (authToken != null)
        await prefs.setString('sketchtale_auth_token', authToken!);
      if (this.refreshToken != null)
        await prefs.setString('sketchtale_refresh_token', this.refreshToken!);
      if (childUsername != null)
        await prefs.setString('sketchtale_username', childUsername!);
      await prefs.setString('sketchtale_nickname', kidName);
      if (customAvatarPath != null)
        await prefs.setString('sketchtale_child_avatar', customAvatarPath!);
      if (userRole.isNotEmpty)
        await prefs.setString('sketchtale_role', userRole);
    } catch (e) {
      debugPrint('[AppState] Lỗi lưu phiên đăng nhập: $e');
    }

    _loadCharactersFromPrefs();
    _loadCompletedStoriesFromPrefs();
    fetchStoryTemplates();
    fetchChildProfiles();
    fetchUserProfile();
    fetchCharTypes();
  }

  /// Khôi phục phiên đăng nhập từ LocalStorage / SharedPreferences khi mở ứng dụng
  Future<void> restoreSession() async {
    isInitializingSession = true;
    final startTime = DateTime.now();
    try {
      WidgetsFlutterBinding.ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final savedLoggedIn = prefs.getBool('sketchtale_logged_in') ?? false;
      final savedToken = prefs.getString('sketchtale_auth_token');
      final savedUsername = prefs.getString('sketchtale_username');
      final savedNickname = prefs.getString('sketchtale_nickname');
      final savedRole = prefs.getString('sketchtale_role');
      final savedAvatar = prefs.getString('sketchtale_child_avatar');
      final savedTheme = prefs.getString('sketchtale_gender_theme');
      if (savedTheme != null && savedTheme.isNotEmpty) {
        selectedGenderTheme = savedTheme;
      }
      if (savedAvatar != null && savedAvatar.isNotEmpty) {
        customAvatarPath = savedAvatar;
      }

      if (savedLoggedIn && savedToken != null && savedToken.isNotEmpty) {
        authToken = savedToken;
        refreshToken = prefs.getString('sketchtale_refresh_token');
        if (savedUsername != null && savedUsername.isNotEmpty) {
          childUsername = savedUsername;
        }
        if (savedNickname != null && savedNickname.isNotEmpty) {
          kidName = savedNickname;
        }
        if (savedRole != null && savedRole.isNotEmpty) {
          userRole = savedRole;
        }
        isLoggedIn = true;

        // Immediately resolve child ID from JWT token on restore
        final extractedUserId = AppConfig.extractUserIdFromJwt(authToken);
        if (extractedUserId != null) {
          if (activeChildProfile == null ||
              !AppConfig.isValidUuid(activeChildProfile?.id)) {
            activeChildProfile = ChildProfile(
              id: extractedUserId,
              nickName: kidName,
              dailyTimeLimit: screenTimeMinutesAllowed,
              remainingTimeLimit: remainingTimeMinutesAllowed,
              dailyCharacterLimit: dailyCharacterLimit,
              remainingCharacterLimit: remainingCharacterLimit,
              stars: stars,
              streakDays: streakDays,
            );
          }
        }

        notifyListeners();
        ApiClient.instance.updateToken(authToken);
        _startTokenRefreshTimer();

        // Tải lại dữ liệu đúng tài khoản sau khi khôi phục phiên
        await _loadCharactersFromPrefs();
        await _loadCompletedStoriesFromPrefs();
        fetchStoryTemplates();
        fetchChildProfiles();
        fetchUserProfile();
        fetchCharTypes();
      } else {
        // Chưa đăng nhập -> dọn sạch bộ nhớ
        characters = [];
        _completedStoryIds.clear();
      }
    } catch (e) {
      debugPrint('[AppState] Lỗi khôi phục phiên: $e');
    } finally {
      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      if (elapsed < 1200) {
        await Future.delayed(Duration(milliseconds: 1200 - elapsed));
      }
      isInitializingSession = false;
      notifyListeners();
    }
  }

  /// Tải danh sách hồ sơ của bé từ GET /api/child-profiles
  Future<void> fetchChildProfiles() async {
    isLoadingProfiles = true;
    notifyListeners();

    try {
      final profiles = await ChildProfileService.fetchChildProfiles(
        token: authToken,
      );
      final jwtUserId = AppConfig.extractUserIdFromJwt(authToken);
      final effectiveUserId = currentUserId ?? jwtUserId;

      if (profiles.isNotEmpty) {
        setFallbackStatus('Hồ Sơ Của Bé', false);
        childProfiles = profiles;

        // 1. Khớp theo userId tài khoản
        ChildProfile? matched;
        if (effectiveUserId != null && effectiveUserId.isNotEmpty) {
          matched = childProfiles
              .where(
                (p) =>
                    (p.userId != null &&
                        p.userId!.toLowerCase() ==
                            effectiveUserId.toLowerCase()) ||
                    p.id.toLowerCase() == effectiveUserId.toLowerCase(),
              )
              .firstOrNull;
        }

        // 2. Khớp theo username hoặc tên bé nếu chưa khớp
        if (matched == null &&
            childUsername != null &&
            childUsername!.isNotEmpty) {
          matched = childProfiles
              .where(
                (p) => p.nickName.toLowerCase() == childUsername!.toLowerCase(),
              )
              .firstOrNull;
        }

        if (matched == null &&
            kidName.isNotEmpty &&
            kidName != 'Bé Bống' &&
            kidName != 'Bé Đổng') {
          matched = childProfiles
              .where((p) => p.nickName.toLowerCase() == kidName.toLowerCase())
              .firstOrNull;
        }

        // 3. Nếu tìm thấy đúng hồ sơ của tài khoản đang đăng nhập -> gán activeChildProfile
        if (matched != null) {
          activeChildProfile = matched;
          kidName = matched.nickName;
          screenTimeMinutesAllowed = matched.dailyTimeLimit;
          remainingTimeMinutesAllowed = matched.remainingTimeLimit;
          dailyCharacterLimit = matched.dailyCharacterLimit;
          remainingCharacterLimit = matched.remainingCharacterLimit;
        } else if (activeChildProfile == null &&
            userRole.toLowerCase() == 'parent') {
          // Chỉ phụ huynh quản lý nhiều con thì mới mặc định chọn bé đầu tiên
          activeChildProfile = childProfiles.first;
          kidName = childProfiles.first.nickName;
        }
        // Lưu ý: Nếu là tài khoản Trẻ em không khớp danh sách, KHÔNG tự ý lấy childProfiles.first
        // để tránh tình trạng đăng nhập tài khoản khác nhưng bị ghi đè thông tin bé khác.

        final rec = recommendedStories;
        if (rec.isNotEmpty) {
          currentStory = rec.first;
        }
        syncChildProfileExtras();
      } else {
        childProfiles = [];
      }
    } catch (_) {
      childProfiles = [];
    } finally {
      isLoadingProfiles = false;
      notifyListeners();
    }
  }

  /// Cập nhật hồ sơ bé lên Swagger API (PUT /api/child-profiles/{id})
  Future<bool> updateActiveProfile(ChildProfile updated) async {
    activeChildProfile = updated;
    kidName = updated.nickName;
    screenTimeMinutesAllowed = updated.dailyTimeLimit;
    remainingTimeMinutesAllowed = updated.remainingTimeLimit;
    dailyCharacterLimit = updated.dailyCharacterLimit;
    remainingCharacterLimit = updated.remainingCharacterLimit;
    notifyListeners();

    if (updated.id.isNotEmpty && !updated.id.startsWith('local-')) {
      final success = await ChildProfileService.updateChildProfile(
        updated.id,
        updated.toUpdateDto(),
        token: authToken,
      );
      if (success) {
        final idx = childProfiles.indexWhere((p) => p.id == updated.id);
        if (idx != -1) {
          childProfiles[idx] = updated;
        }
      }
      return success;
    }
    return true;
  }

  /// Nhóm tuổi số tương ứng trong StoryTemplate (1: 3-5 tuổi, 2: 6-8 tuổi, 3: 9-12 tuổi)
  int get currentChildAgeGroup {
    if (activeChildProfile != null) {
      return activeChildProfile!.matchedStoryAgeGroup;
    }
    return 2;
  }

  /// Tên nhãn độ tuổi thân thiện của bé
  String get childAgeGroupLabel {
    switch (currentChildAgeGroup) {
      case 1:
        return '3 - 5 tuổi';
      case 2:
        return '6 - 8 tuổi';
      case 3:
        return '9 - 12 tuổi';
      default:
        return 'Nhóm $currentChildAgeGroup';
    }
  }

  /// Đồng bộ các API mới dành riêng cho hồ sơ của bé:
  /// 1. GET /api/child-profiles/{id}/allowed-themes
  /// 2. GET /api/child-profiles/{id}/story-recommends
  /// 3. GET /api/generated-stories/child-profiles/{childProfileId}
  Future<void> syncChildProfileExtras() async {
    final childId = effectiveChildProfileId;
    if (childId == null || !AppConfig.isValidUuid(childId)) return;

    final themesMap = <String, EducationTheme>{
      for (final t in educationThemes) t.id: t,
    };

    try {
      final results = await Future.wait([
        ChildProfileService.fetchAllowedThemes(childId, token: authToken),
        ChildProfileService.fetchStoryRecommends(
          childId,
          token: authToken,
          themesMap: themesMap.isNotEmpty ? themesMap : null,
        ),
        GeneratedStoryService.fetchGeneratedStoriesByChildProfile(
          childId,
          token: authToken,
        ),
      ]);

      final allowed = results[0] as List<EducationTheme>;
      final recommends = results[1] as List<StoryTemplate>;
      final genStories = results[2] as List<GeneratedStoryModel>;

      childAllowedThemes = allowed;
      parentRecommendedStoryTemplates = recommends;
      childGeneratedStories = genStories;

      for (final g in genStories) {
        if (AppConfig.isValidUuid(g.id) &&
            AppConfig.isValidUuid(g.storyTemplateId)) {
          generatedStoryIdByTemplateId[g.storyTemplateId.toLowerCase().trim()] =
              g.id.trim();
        }
        for (final m in g.mappings) {
          final roleKey = m.storyRoleTemplateId.toLowerCase().trim();
          storyRoleMappings['${g.id.toLowerCase().trim()}:$roleKey'] = m;
          if (g.storyTemplateId.isNotEmpty) {
            storyRoleMappings[
                '${g.storyTemplateId.toLowerCase().trim()}:$roleKey'] = m;
          }
        }
      }

      if (parentRecommendedStoryTemplates.isNotEmpty &&
          (currentStory.id.isEmpty || currentStory.title == 'Chưa có câu chuyện')) {
        currentStory = parentRecommendedStoryTemplates.first.toStory();
      } else {
        final rec = recommendedStories;
        if (rec.isNotEmpty &&
            (currentStory.id.isEmpty || currentStory.title == 'Chưa có câu chuyện')) {
          currentStory = rec.first;
        }
      }
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AppState] Error syncChildProfileExtras: $e');
      }
    }
  }

  /// Lấy GeneratedStoryId đã cache cho một StoryTemplateId (nếu có)
  String? getCachedGeneratedStoryId(String storyIdOrTemplateId) {
    final clean = storyIdOrTemplateId.toLowerCase().trim();
    if (clean.isEmpty) return null;
    for (final g in childGeneratedStories) {
      if (g.id.toLowerCase().trim() == clean) return g.id;
    }
    return generatedStoryIdByTemplateId[clean];
  }

  /// Đảm bảo bé đã có một bản ghi GeneratedStory trên Backend cho truyện này
  /// (POST /api/generated-stories/generate) trước khi phân vai hoặc tạo ReadingLog
  Future<String?> ensureGeneratedStoryId(String storyIdOrTemplateId) async {
    if (!AppConfig.isValidUuid(storyIdOrTemplateId)) return null;
    final cached = getCachedGeneratedStoryId(storyIdOrTemplateId);
    if (cached != null && AppConfig.isValidUuid(cached)) {
      return cached;
    }

    final created = await GeneratedStoryService.generateStory(
      storyTemplateId: storyIdOrTemplateId,
      childProfileId: effectiveChildProfileId,
      token: authToken,
    );
    if (created != null && AppConfig.isValidUuid(created.id)) {
      generatedStoryIdByTemplateId[
          storyIdOrTemplateId.toLowerCase().trim()] = created.id.trim();
      childGeneratedStories.insert(0, created);
      notifyListeners();
      return created.id.trim();
    }
    return null;
  }

  /// Danh sách StoryTemplate được sắp xếp ưu tiên theo truyện phụ huynh đề xuất, chủ đề cho phép và độ tuổi của bé
  List<StoryTemplate> get recommendedStoryTemplates {
    final targetAge = currentChildAgeGroup;
    final allowedThemeIds = childAllowedThemes
        .map((t) => t.id.toLowerCase().trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    final parentRecIds = parentRecommendedStoryTemplates
        .map((t) => t.id.toLowerCase().trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    var list = List<StoryTemplate>.from(
      storyTemplates.where((t) => t.status == 2 && (t.parentAllow ?? true)),
    );
    if (allowedThemeIds.isNotEmpty) {
      final filtered = list
          .where((t) =>
              allowedThemeIds.contains(t.educationThemeId.toLowerCase().trim()))
          .toList();
      if (filtered.isNotEmpty) {
        list = filtered;
      }
    }

    list.sort((a, b) {
      final aParentRec =
          parentRecIds.contains(a.id.toLowerCase().trim()) ? 0 : 1;
      final bParentRec =
          parentRecIds.contains(b.id.toLowerCase().trim()) ? 0 : 1;
      if (aParentRec != bParentRec) return aParentRec.compareTo(bParentRec);

      final aMatch = (a.ageGroup == targetAge) ? 0 : 1;
      final bMatch = (b.ageGroup == targetAge) ? 0 : 1;
      if (aMatch != bMatch) return aMatch.compareTo(bMatch);
      final aDist = (a.ageGroup - targetAge).abs();
      final bDist = (b.ageGroup - targetAge).abs();
      if (aDist != bDist) return aDist.compareTo(bDist);
      return a.title.compareTo(b.title);
    });
    return list;
  }

  /// Danh sách Story được sắp xếp ưu tiên theo truyện phụ huynh đề xuất (/story-recommends), chủ đề cho phép (/allowed-themes) và độ tuổi của bé
  List<Story> get recommendedStories {
    final targetAge = currentChildAgeGroup;
    final allowedThemeIds = childAllowedThemes
        .map((t) => t.id.toLowerCase().trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    final parentRecIds = parentRecommendedStoryTemplates
        .map((t) => t.id.toLowerCase().trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    var list = List<Story>.from(stories);
    if (allowedThemeIds.isNotEmpty) {
      final filtered = list.where((s) {
        final tmpl = storyTemplates
            .where((t) => t.id == s.id)
            .firstOrNull;
        if (tmpl == null) return false;
        return allowedThemeIds
            .contains(tmpl.educationThemeId.toLowerCase().trim());
      }).toList();
      if (filtered.isNotEmpty) {
        list = filtered;
      }
    }

    list.sort((a, b) {
      final aParentRec =
          parentRecIds.contains(a.id.toLowerCase().trim()) ? 0 : 1;
      final bParentRec =
          parentRecIds.contains(b.id.toLowerCase().trim()) ? 0 : 1;
      if (aParentRec != bParentRec) return aParentRec.compareTo(bParentRec);

      final tA = storyTemplates.firstWhere(
        (t) => t.id == a.id,
        orElse: () => StoryTemplate(
          id: a.id,
          educationThemeId: '',
          title: a.title,
          description: a.subtitle,
          ageGroup: _inferAgeGroupFromRange(a.ageRange),
          coverImageUrl: '',
          totalPageNumbers: 2,
          status: 2,
        ),
      );
      final tB = storyTemplates.firstWhere(
        (t) => t.id == b.id,
        orElse: () => StoryTemplate(
          id: b.id,
          educationThemeId: '',
          title: b.title,
          description: b.subtitle,
          ageGroup: _inferAgeGroupFromRange(b.ageRange),
          coverImageUrl: '',
          totalPageNumbers: 2,
          status: 2,
        ),
      );
      final aMatch = (tA.ageGroup == targetAge) ? 0 : 1;
      final bMatch = (tB.ageGroup == targetAge) ? 0 : 1;
      if (aMatch != bMatch) return aMatch.compareTo(bMatch);
      final aDist = (tA.ageGroup - targetAge).abs();
      final bDist = (tB.ageGroup - targetAge).abs();
      if (aDist != bDist) return aDist.compareTo(bDist);
      return a.title.compareTo(b.title);
    });
    return list;
  }

  int _inferAgeGroupFromRange(String range) {
    if (range.contains('3') || range.contains('4') || range.contains('5'))
      return 1;
    if (range.contains('6') || range.contains('7') || range.contains('8'))
      return 2;
    if (range.contains('9') ||
        range.contains('10') ||
        range.contains('11') ||
        range.contains('12'))
      return 3;
    return 2;
  }

  /// Đổi bé đang sử dụng ứng dụng
  void selectChildProfile(ChildProfile profile) {
    activeChildProfile = profile;
    kidName = profile.nickName;
    screenTimeMinutesAllowed = profile.dailyTimeLimit;
    remainingTimeMinutesAllowed = profile.remainingTimeLimit;
    dailyCharacterLimit = profile.dailyCharacterLimit;
    remainingCharacterLimit = profile.remainingCharacterLimit;
    final rec = recommendedStories;
    if (rec.isNotEmpty) {
      currentStory = rec.first;
    }
    syncCompletedStoriesFromBackend();
    syncCharactersFromBackend();
    syncChildProfileExtras();
    notifyListeners();
  }

  /// Fetches story templates and education themes from backend API,
  /// sorting them strictly by ageGroup ascending (từ thấp đến cao).
  Future<void> fetchStoryTemplates() async {
    // If not logged in and no token, avoid making protected calls that return 401
    if (!isLoggedIn && (authToken == null || authToken!.isEmpty)) {
      return;
    }

    isLoadingStories = true;
    storyLoadError = null;
    notifyListeners();

    try {
      final result = await StoryService.fetchStoriesSortedByAgeGroup(
        token: authToken,
      );
      if (result.templates.isNotEmpty) {
        setFallbackStatus('Thư Viện Truyện', false);
        storyTemplates = result.templates;
        educationThemes = result.themes;
        final convertedStories = storyTemplates
            .where((t) => t.status == 2 && (t.parentAllow ?? true))
            .map((t) => t.toStory())
            .map(
              (s) => s.copyWith(isCompleted: _completedStoryIds.contains(s.id)),
            )
            .toList();
        if (convertedStories.isNotEmpty) {
          stories = convertedStories;
          final rec = recommendedStories;
          final unreadStory = rec.firstWhere(
            (s) => !s.isCompleted && !_completedStoryIds.contains(s.id),
            orElse: () => rec.isNotEmpty ? rec.first : stories[0],
          );
          currentStory = unreadStory;
          syncCompletedStoriesFromBackend();
        }
      } else {
        storyTemplates = [];
        stories = [];
        setFallbackStatus('Thư Viện Truyện', false);
        if (result.errorMessage != null) {
          storyLoadError = result.errorMessage;
        }
      }
    } catch (e) {
      storyTemplates = [];
      stories = [];
      setFallbackStatus('Thư Viện Truyện', false);
      storyLoadError = e.toString();
    } finally {
      isLoadingStories = false;
      notifyListeners();
    }
  }

  /// Fetches pages for a story template and updates state
  Future<StoryTemplate> loadStoryTemplatePages(StoryTemplate template) async {
    if (template.pages.isNotEmpty &&
        template.pages.length >= template.totalPageNumbers) {
      return template;
    }
    isLoadingStoryPages = true;
    notifyListeners();
    try {
      final pages = await StoryService.fetchStoryTemplatePages(
        template.id,
        token: authToken,
        storyTitle: template.title,
        totalPages: template.totalPageNumbers,
      );
      if (pages.isNotEmpty) {
        final updated = template.copyWith(pages: pages);
        final idx = storyTemplates.indexWhere((t) => t.id == template.id);
        if (idx != -1) {
          storyTemplates[idx] = updated;
        }
        final storyIdx = stories.indexWhere((s) => s.id == template.id);
        if (storyIdx != -1) {
          stories[storyIdx] = updated.toStory();
        } else {
          stories.add(updated.toStory());
        }
        if (currentStory.id == template.id) {
          currentStory = updated.toStory();
        }
        return updated;
      }
    } catch (_) {
    } finally {
      isLoadingStoryPages = false;
      notifyListeners();
    }
    return template;
  }

  /// Implements Section 3: Logout & JWT Blacklist
  Future<void> logout() async {
    _stopTokenRefreshTimer();
    ApiClient.instance.updateToken(null);
    final tokenToInvalidate = authToken;
    isLoggedIn = false;
    authToken = null;
    refreshToken = null;
    childUsername = null;
    userProfile = null;
    activeChildProfile = null;
    customAvatarPath = null;
    kidName = '';
    childProfiles = [];
    characters = [];
    _completedStoryIds.clear();
    _learnedVocabularies.clear();
    stories = stories.map((s) => s.copyWith(isCompleted: false)).toList();
    userRole = 'Child';
    selectedGenderTheme = null;
    notifyListeners();

    // Clear saved session from SharedPreferences
    try {
      WidgetsFlutterBinding.ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('sketchtale_logged_in');
      await prefs.remove('sketchtale_auth_token');
      await prefs.remove('sketchtale_refresh_token');
      await prefs.remove('sketchtale_gender_theme');
      await prefs.remove('sketchtale_username');
      await prefs.remove('sketchtale_nickname');
      await prefs.remove('sketchtale_role');
      await prefs.remove('sketchtale_child_avatar');
      // Xóa bỏ key toàn cục cũ để tránh rò rỉ nhân vật sang tài khoản khác
      await prefs.remove('sketchtale_characters_v2');
    } catch (e) {
      debugPrint('[AppState] Lỗi xóa phiên: $e');
    }

    if (tokenToInvalidate != null && tokenToInvalidate.isNotEmpty) {
      await AuthService.logout(token: tokenToInvalidate);
    }
  }

  /// Implements Section 4: Refresh Token Rotation
  Future<bool> refreshSession() async {
    final token = await ApiClient.instance.refreshToken();
    return token != null && token.isNotEmpty;
  }

  @override
  void dispose() {
    _stopTokenRefreshTimer();
    if (identical(current, this)) {
      current = null;
    }
    super.dispose();
  }

  /// Fetches User Profile from GET /api/auth/profile
  Future<void> fetchUserProfile() async {
    if (authToken == null || authToken!.isEmpty) return;
    try {
      final profile = await AuthService.getProfile(token: authToken!);
      if (profile != null) {
        userProfile = profile;
        userRole = profile.role;
        if (profile.parentProfile != null) {
          parentCredits = profile.parentProfile!.remainingMonthlyCreditLimit;
        }

        // Đồng bộ chuẩn xác thông tin tài khoản đang đăng nhập
        if (profile.isChild) {
          if (profile.childProfile != null &&
              profile.childProfile!.isNotEmpty) {
            final child = ChildProfile.fromJson(profile.childProfile!);
            activeChildProfile = child;
            if (child.nickName.isNotEmpty) {
              kidName = child.nickName;
            }
            screenTimeMinutesAllowed = child.dailyTimeLimit;
            remainingTimeMinutesAllowed = child.remainingTimeLimit;
            dailyCharacterLimit = child.dailyCharacterLimit;
            remainingCharacterLimit = child.remainingCharacterLimit;
          } else {
            if (profile.displayName.isNotEmpty) {
              kidName = profile.displayName;
            } else if (profile.username.isNotEmpty) {
              kidName = profile.username;
            }
          }
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  final Set<String> _completedStoryIds = {};
  Set<String> get completedStoryIds => Set.unmodifiable(_completedStoryIds);

  List<Story> get completedStories {
    return stories
        .where((s) => s.isCompleted || _completedStoryIds.contains(s.id))
        .toList();
  }

  void markStoryCompleted(String storyId) {
    _completedStoryIds.add(storyId);
    final idx = stories.indexWhere((s) => s.id == storyId);
    if (idx != -1) {
      stories[idx] = stories[idx].copyWith(isCompleted: true);
    }
    if (currentStory.id == storyId) {
      currentStory = currentStory.copyWith(isCompleted: true);
    }
    _saveCompletedStoriesToPrefs();
    notifyListeners();
  }

  void selectStory(Story story) => setCurrentStory(story);

  void setCurrentStory(Story story) {
    currentStory = story;
    notifyListeners();
  }

  void assignHeroCharacter(KidCharacter? character) {
    if (character != null && !character.isParentApproved) return;
    heroCharacter = character;
    notifyListeners();
  }

  void assignCompanionCharacter(KidCharacter? character) {
    if (character != null && !character.isParentApproved) return;
    companionCharacter = character;
    notifyListeners();
  }

  void setHeroCharacter(KidCharacter? character) =>
      assignHeroCharacter(character);

  void setCompanionCharacter(KidCharacter? character) =>
      assignCompanionCharacter(character);

  void setSelectedCategory(String category) {
    selectedCategory = category;
    notifyListeners();
  }

  void setPersonality(String personality) {
    selectedPersonality = personality;
    notifyListeners();
  }

  void addStars(int count) {
    stars += count;
    notifyListeners();
  }

  void addStrokeLine(List<DrawingPoint> line) {
    strokeLines.add(line);
    notifyListeners();
  }

  void undoLastStroke() {
    if (strokeLines.isNotEmpty) {
      strokeLines.removeLast();
      notifyListeners();
    }
  }

  void clearCanvas() {
    strokeLines.clear();
    notifyListeners();
  }

  void setBrushColor(Color color) {
    currentBrushColor = color;
    isEraserMode = false;
    notifyListeners();
  }

  void setEraserMode(bool enabled) {
    isEraserMode = enabled;
    notifyListeners();
  }

  void setCameraScannerMode(bool enabled) {
    isCameraScannerMode = enabled;
    notifyListeners();
  }

  String get _userStorageSuffix {
    if (currentUserId != null && currentUserId!.isNotEmpty) {
      return currentUserId!;
    }
    if (childUsername != null && childUsername!.isNotEmpty) {
      return childUsername!;
    }
    if (kidName.isNotEmpty && kidName != 'Bé Bống' && kidName != 'Bé Đổng') {
      return kidName;
    }
    return 'guest';
  }

  String get _charactersStorageKey =>
      'sketchtale_characters_$_userStorageSuffix';
  String get _completedStoriesStorageKey =>
      'sketchtale_completed_stories_$_userStorageSuffix';

  Future<void> _loadCompletedStoriesFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_completedStoriesStorageKey);
      _completedStoryIds.clear();
      if (list != null && list.isNotEmpty) {
        _completedStoryIds.addAll(list);
        for (var i = 0; i < stories.length; i++) {
          if (_completedStoryIds.contains(stories[i].id)) {
            stories[i] = stories[i].copyWith(isCompleted: true);
          }
        }
        if (_completedStoryIds.contains(currentStory.id)) {
          currentStory = currentStory.copyWith(isCompleted: true);
        }
      } else {
        for (var i = 0; i < stories.length; i++) {
          stories[i] = stories[i].copyWith(isCompleted: false);
        }
        if (currentStory.isCompleted) {
          currentStory = currentStory.copyWith(isCompleted: false);
        }
      }
      notifyListeners();
      // Đồng bộ thêm từ máy chủ Backend nếu có hồ sơ bé
      syncCompletedStoriesFromBackend();
    } catch (e) {
      debugPrint('[AppState] Lỗi tải truyện hoàn thành: $e');
    }
  }

  Future<void> _saveCompletedStoriesToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _completedStoriesStorageKey,
        _completedStoryIds.toList(),
      );
    } catch (e) {
      debugPrint('[AppState] Lỗi lưu truyện hoàn thành: $e');
    }
  }

  String get _learnedVocabulariesStorageKey =>
      'sketchtale_learned_vocabularies_$_userStorageSuffix';

  final Map<String, VocabularyTemplate> _learnedVocabularies = {};

  /// Danh sách từ vựng bé đã học kèm định nghĩa và thông tin truyện
  Map<String, VocabularyTemplate> get learnedVocabularies =>
      Map.unmodifiable(_learnedVocabularies);

  /// Set id hoặc từ khóa của các từ vựng đã học (phục vụ highlight nhanh trên trang đọc)
  Set<String> get learnedVocabIds {
    final set = <String>{};
    for (final entry in _learnedVocabularies.entries) {
      if (entry.value.id.isNotEmpty) {
        set.add(entry.value.id);
      }
      if (entry.value.word.isNotEmpty) {
        set.add(entry.value.word.toLowerCase());
      }
    }
    return set;
  }

  /// Ghi nhận từ vựng bé đã học: cập nhật UI ngay lập tức, lưu SharedPreferences
  /// và đồng bộ lên Backend API (GET /api/story-vocabulary/{id} & PUT /api/reading-logs/{id}/progress).
  Future<void> markVocabularyLearned(
    VocabularyTemplate vocab, {
    String? storyId,
    String? storyTitle,
    String? readingLogId,
    int? currentPage,
    int? readDurationSeconds,
  }) async {
    final nowStr = DateTime.now().toIso8601String();
    final updated = vocab.copyWith(
      storyId: storyId ?? vocab.storyId,
      storyTitle: storyTitle ?? vocab.storyTitle,
      learnedAt: nowStr,
    );
    final key = updated.id.isNotEmpty ? updated.id : updated.word.toLowerCase();
    _learnedVocabularies[key] = updated;
    if (updated.word.isNotEmpty) {
      _learnedVocabularies[updated.word.toLowerCase()] = updated;
    }
    notifyListeners();
    await _saveLearnedVocabulariesToPrefs();

    // Đồng bộ với Backend API trong nền
    try {
      final synced = await VocabularyService.syncMarkVocabularyLearned(
        vocab: updated,
        storyId: storyId,
        storyTitle: storyTitle,
        readingLogId: readingLogId,
        currentPage: currentPage,
        readDurationSeconds: readDurationSeconds,
        token: authToken,
      );
      final syncedKey =
          synced.id.isNotEmpty ? synced.id : synced.word.toLowerCase();
      _learnedVocabularies[syncedKey] = synced;
      if (synced.word.isNotEmpty) {
        _learnedVocabularies[synced.word.toLowerCase()] = synced;
      }
      await _saveLearnedVocabulariesToPrefs();
      notifyListeners();
    } catch (e) {
      debugPrint('[AppState] Lỗi đồng bộ từ vựng đã học với server: $e');
    }
  }

  Future<void> _saveLearnedVocabulariesToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final mapList =
          _learnedVocabularies.values.map((v) => v.toJson()).toList();
      await prefs.setString(
        _learnedVocabulariesStorageKey,
        jsonEncode(mapList),
      );
    } catch (e) {
      debugPrint('[AppState] Lỗi lưu từ vựng vào SharedPreferences: $e');
    }
  }

  Future<void> _loadLearnedVocabulariesFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_learnedVocabulariesStorageKey);
      _learnedVocabularies.clear();
      if (str != null && str.isNotEmpty) {
        final decoded = jsonDecode(str);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic> || item is Map) {
              final v = VocabularyTemplate.fromJson(
                Map<String, dynamic>.from(item),
              );
              final k = v.id.isNotEmpty ? v.id : v.word.toLowerCase();
              _learnedVocabularies[k] = v;
              if (v.word.isNotEmpty) {
                _learnedVocabularies[v.word.toLowerCase()] = v;
              }
            }
          }
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[AppState] Lỗi nạp từ vựng đã học từ SharedPreferences: $e');
    }
  }

  /// Danh sách phiên đọc đã hoàn thành trên Backend
  List<CompletedReadingLog> completedReadingLogs = [];

  /// Đồng bộ danh sách truyện đã hoàn thành từ Backend API
  /// GET /api/reading-logs/child-profiles/{childProfileId}/completed
  Future<void> syncCompletedStoriesFromBackend() async {
    var childId = effectiveChildProfileId;
    if (childId == null || !AppConfig.isValidUuid(childId)) {
      if (childProfiles.isEmpty && isLoggedIn) {
        await fetchChildProfiles();
        childId = effectiveChildProfileId;
      }
    }
    if (childId == null || !AppConfig.isValidUuid(childId)) {
      if (kDebugMode) {
        debugPrint('[AppState] Khong the syncCompletedStories: childId khong hop le ($childId)');
      }
      return;
    }

    try {
      if (kDebugMode) {
        debugPrint('[AppState] Dong bo truyen da doc GET /api/reading-logs/child-profiles/$childId/completed');
      }
      final remoteCompleted = await ReadingLogService.fetchCompletedStories(
        childProfileId: childId,
        token: authToken,
      );

      completedReadingLogs = remoteCompleted;

      if (remoteCompleted.isNotEmpty) {
        bool hasChanges = false;
        for (final item in remoteCompleted) {
          if (item.isCompleted &&
              item.storyTemplateId.isNotEmpty &&
              !_completedStoryIds.contains(item.storyTemplateId)) {
            _completedStoryIds.add(item.storyTemplateId);
            hasChanges = true;
          }
          if (item.isCompleted &&
              item.generatedStoryId.isNotEmpty &&
              !_completedStoryIds.contains(item.generatedStoryId)) {
            _completedStoryIds.add(item.generatedStoryId);
            hasChanges = true;
          }
        }

        if (hasChanges) {
          for (var i = 0; i < stories.length; i++) {
            if (_completedStoryIds.contains(stories[i].id)) {
              stories[i] = stories[i].copyWith(isCompleted: true);
            }
          }
          if (_completedStoryIds.contains(currentStory.id)) {
            currentStory = currentStory.copyWith(isCompleted: true);
          }
          await _saveCompletedStoriesToPrefs();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('[AppState] Lỗi đồng bộ truyện đã đọc từ Backend: $e');
    }
  }

  Future<void> _saveCharactersToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listJson = jsonEncode(characters.map((c) => c.toJson()).toList());
      await prefs.setString(_charactersStorageKey, listJson);
    } catch (e) {
      debugPrint('[AppState] Lỗi lưu nhân vật vào LocalStorage: $e');
    }
  }

  Future<void> _loadCharactersFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_charactersStorageKey);
      if (str != null && str.isNotEmpty) {
        final decoded = jsonDecode(str);
        if (decoded is List) {
          characters = decoded
              .whereType<Map<String, dynamic>>()
              .map((j) => KidCharacter.fromJson(j))
              .toList();
          notifyListeners();
          syncCharactersFromBackend();
          return;
        }
      }
      // Nếu tài khoản này chưa có nhân vật riêng thì đặt rỗng, không mượn nhân vật tài khoản khác
      characters = [];
      notifyListeners();
      syncCharactersFromBackend();
    } catch (e) {
      debugPrint('[AppState] Lỗi tải nhân vật từ LocalStorage: $e');
      characters = [];
    }
  }

  Future<void> reloadUserLocalData() async {
    await _loadCharactersFromPrefs();
    await _loadCompletedStoriesFromPrefs();
    await _loadLearnedVocabulariesFromPrefs();
    syncCharactersFromBackend();
    notifyListeners();
  }

  /// Đồng bộ danh sách nhân vật của bé từ Backend API
  /// GET /api/characters/child-profiles/{childId}
  Future<void> syncCharactersFromBackend() async {
    final childId = activeChildProfile?.id;
    if (childId == null || !AppConfig.isValidUuid(childId)) return;

    try {
      final remoteList = await CharacterService.fetchCharactersByChildId(
        childId: childId,
        token: authToken,
      );

      if (remoteList.isNotEmpty) {
        characters = remoteList;
        await _saveCharactersToPrefs();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AppState] Lỗi đồng bộ nhân vật từ Backend: $e');
    }
  }

  void addNewCharacter(KidCharacter char) {
    final idx = characters.indexWhere((c) => c.id == char.id);
    if (idx != -1) {
      characters[idx] = char;
    } else {
      characters.insert(0, char);
    }
    // KHÔNG tự động gán làm heroCharacter khi chưa được phụ huynh duyệt
    // heroCharacter chỉ được gán khi bé chủ động chọn vào vai diễn trong truyện
    _saveCharactersToPrefs();
    notifyListeners();
  }

  Future<void> updateCharacterName(String charId, String newName) async {
    final idx = characters.indexWhere((c) => c.id == charId);
    if (idx != -1) {
      characters[idx] = characters[idx].copyWith(name: newName);
      _saveCharactersToPrefs();
      notifyListeners();
    }
    if (AppConfig.isValidUuid(charId)) {
      try {
        await CharacterService.updateCharacterName(
          characterId: charId,
          newName: newName,
          token: authToken,
        );
      } catch (e) {
        debugPrint('[AppState] Lỗi gọi updateCharacterName API: $e');
      }
    }
  }

  void removeCharacter(String charId) {
    characters.removeWhere((c) => c.id == charId);
    _saveCharactersToPrefs();
    notifyListeners();
  }

  void addCharacter(KidCharacter char) => addNewCharacter(char);

  void setScreenTimeLimit(int minutes) {
    screenTimeMinutesAllowed = minutes;
    notifyListeners();
  }

  void appendPointToLastStroke(DrawingPoint point) {
    if (strokeLines.isNotEmpty) {
      strokeLines.last.add(point);
      notifyListeners();
    }
  }

  void approveCharacter(String charId) {
    final idx = characters.indexWhere((c) => c.id == charId);
    if (idx != -1) {
      characters[idx] = characters[idx].copyWith(isParentApproved: true);
      _saveCharactersToPrefs();
      notifyListeners();
    }
  }

  // ==========================================
  // WORKFLOW 3: CHARACTER CREATION & LIMITS
  // ==========================================
  /// Deduct 1 character creation attempt
  void useCharacterCreationAttempt() {
    if (remainingCharacterLimit > 0) {
      remainingCharacterLimit -= 1;
      if (activeChildProfile != null) {
        activeChildProfile = activeChildProfile!.copyWith(
          remainingCharacterLimit: remainingCharacterLimit,
        );
      }
      notifyListeners();
    }
  }

  /// Restore 1 character creation attempt (e.g. if kid cancels or generation fails)
  void restoreCharacterCreationAttempt() {
    remainingCharacterLimit += 1;
    if (activeChildProfile != null) {
      activeChildProfile = activeChildProfile!.copyWith(
        remainingCharacterLimit: remainingCharacterLimit,
      );
    }
    notifyListeners();
  }

  /// Synchronizes parent credits and daily limits after Stage 1 or Stage 2 AI calls
  void updateCreditsAndLimits({int? remainingCredits, int? remainingLimit}) {
    bool hasChanged = false;
    if (remainingCredits != null && remainingCredits != parentCredits) {
      parentCredits = remainingCredits;
      hasChanged = true;
    }
    if (remainingLimit != null && remainingLimit != remainingCharacterLimit) {
      remainingCharacterLimit = remainingLimit;
      if (activeChildProfile != null) {
        activeChildProfile = activeChildProfile!.copyWith(
          remainingCharacterLimit: remainingLimit,
        );
      }
      hasChanged = true;
    }
    if (hasChanged) {
      notifyListeners();
    }
  }

  /// Tải danh mục loại nhân vật (CharTypes) từ backend
  Future<void> fetchCharTypes() async {
    if (!isLoggedIn && (authToken == null || authToken!.isEmpty)) {
      charTypes = [];
      return;
    }

    isLoadingCharTypes = true;
    notifyListeners();
    try {
      charTypes = await CharTypeService.fetchCharTypes(token: authToken);
    } catch (_) {
      charTypes = [];
    } finally {
      isLoadingCharTypes = false;
      notifyListeners();
    }
  }

  // ==========================================
  // WORKFLOW 2: ROLE ASSIGNMENT MAPPING
  // ==========================================
  static const String kGlobalStoryRoleKey = '*';
  static const String kBaseRolePrefix = 'base:';

  /// Danh sách các khóa `storyId:roleId` mà bé đã chủ động gỡ về nhân vật gốc của CM
  /// để tránh dữ liệu mapping cũ từ Backend ghi đè lại lựa chọn hiện tại.
  final Set<String> clearedStoryRoleKeys = {};

  static String _normalizeBaseRoleKey(String storyId, String baseRoleName) {
    final storyClean = storyId.toLowerCase().trim();
    final baseClean = StoryRoleTemplate.extractBaseRoleName(baseRoleName)
        .toLowerCase()
        .trim();
    return '$storyClean:$kBaseRolePrefix$baseClean';
  }

  bool isRoleExplicitlyCleared(String storyId, String? roleId, {String? roleName}) {
    final storyClean = storyId.toLowerCase().trim();
    if (clearedStoryRoleKeys.contains('$storyClean:$kGlobalStoryRoleKey')) {
      return true;
    }
    if (roleId != null && roleId.trim().isNotEmpty) {
      if (clearedStoryRoleKeys.contains(
        '$storyClean:${roleId.toLowerCase().trim()}',
      )) {
        return true;
      }
    }
    if (roleName != null && roleName.trim().isNotEmpty) {
      if (clearedStoryRoleKeys.contains(
        _normalizeBaseRoleKey(storyId, roleName),
      )) {
        return true;
      }
    }
    return false;
  }

  /// Kiểm tra xem một nhân vật có đang được gán ở vai diễn/nhóm vai khác trong cùng cuốn truyện hay không
  bool isCharacterAssignedToAnotherRoleInStory({
    required String storyId,
    required String characterId,
    String? currentRoleId,
    String? currentBaseRoleName,
  }) {
    final storyClean = storyId.toLowerCase().trim();
    final prefix = '$storyClean:';
    final cleanCurrentRole = currentRoleId?.toLowerCase().trim() ?? '';
    final cleanCurrentBase = currentBaseRoleName != null && currentBaseRoleName.trim().isNotEmpty
        ? '$kBaseRolePrefix${StoryRoleTemplate.extractBaseRoleName(currentBaseRoleName).toLowerCase().trim()}'
        : '';

    bool hasAnyLocalMappingForChar = false;
    bool matchesCurrentRole = false;

    for (final entry in storyRoleMappings.entries) {
      if (!entry.key.startsWith(prefix) || !entry.value.isApproved) continue;
      if (entry.value.characterId != characterId) continue;
      final rolePart = entry.key.substring(prefix.length);
      if (rolePart == kGlobalStoryRoleKey) continue;
      hasAnyLocalMappingForChar = true;
      if (cleanCurrentRole.isNotEmpty && rolePart == cleanCurrentRole) {
        matchesCurrentRole = true;
      }
      if (cleanCurrentBase.isNotEmpty && rolePart == cleanCurrentBase) {
        matchesCurrentRole = true;
      }
    }

    return hasAnyLocalMappingForChar && !matchesCurrentRole;
  }

  /// Kiểm tra xem trong phiên hiện tại bé đã chủ động phân vai cục bộ cho cuốn truyện này chưa
  bool hasAnyLocalRoleMappingForStory(String storyId) {
    final storyClean = storyId.toLowerCase().trim();
    if (storyClean.isEmpty) return false;
    final prefix = '$storyClean:';
    for (final entry in storyRoleMappings.entries) {
      if (entry.key.startsWith(prefix) && entry.value.isApproved) {
        return true;
      }
    }
    final cachedGenId = getCachedGeneratedStoryId(storyId);
    if (cachedGenId != null && cachedGenId.isNotEmpty) {
      final genPrefix = '${cachedGenId.toLowerCase().trim()}:';
      for (final entry in storyRoleMappings.entries) {
        if (entry.key.startsWith(genPrefix) && entry.value.isApproved) {
          return true;
        }
      }
    }
    return false;
  }

  /// Gán 1 nhân vật của bé xuất hiện xuyên suốt toàn bộ cuốn truyện (mọi trang, mọi vai diễn chính)
  Future<void> assignCharacterToEntireStory({
    required String storyId,
    required String characterId,
    List<StoryRoleTemplate> roles = const [],
  }) async {
    final storyClean = storyId.toLowerCase().trim();
    if (storyClean.isEmpty) return;

    clearedStoryRoleKeys.remove('$storyClean:$kGlobalStoryRoleKey');

    // 1. Lưu khóa toàn cục của truyện (storyId:*) để áp dụng cho mọi trang dù trang có hay không có role/slot
    final globalKey = '$storyClean:$kGlobalStoryRoleKey';
    final globalLocalMapping = UserStoryCharacterMapping(
      id: 'local_global_${DateTime.now().millisecondsSinceEpoch}',
      generatedStoryId: storyId,
      storyRoleTemplateId: kGlobalStoryRoleKey,
      characterId: characterId,
      parentApprovalStatus: ParentApprovalStatus.approved,
    );
    storyRoleMappings[globalKey] = globalLocalMapping;

    // 2. Nếu truyện có danh sách vai diễn (storyRoles), gán nhân vật này vào nhóm vai chính (hoặc nhóm vai đầu tiên)
    final groups = StoryRoleGroup.groupRoles(roles);
    StoryRoleGroup? primaryGroup;
    for (final g in groups) {
      if (g.primaryRole.storyRoleType == StoryRoleType.mainCharacter) {
        primaryGroup = g;
        break;
      }
    }
    primaryGroup ??= groups.isNotEmpty ? groups.first : null;

    if (primaryGroup != null) {
      // Gỡ nhân vật này khỏi các nhóm vai phụ khác để 2 nhân vật trên trang không bị trùng hình
      for (final otherGroup in groups) {
        if (otherGroup.baseName.toLowerCase() !=
            primaryGroup.baseName.toLowerCase()) {
          final otherBaseKey = _normalizeBaseRoleKey(storyId, otherGroup.baseName);
          if (storyRoleMappings[otherBaseKey]?.characterId == characterId) {
            storyRoleMappings.remove(otherBaseKey);
            clearedStoryRoleKeys.add(otherBaseKey);
          }
          for (final otherRole in otherGroup.roles) {
            final otherKey = '$storyClean:${otherRole.id.toLowerCase().trim()}';
            if (storyRoleMappings[otherKey]?.characterId == characterId) {
              storyRoleMappings.remove(otherKey);
              clearedStoryRoleKeys.add(otherKey);
            }
          }
        }
      }

      final baseKey = _normalizeBaseRoleKey(storyId, primaryGroup.baseName);
      clearedStoryRoleKeys.remove(baseKey);
      storyRoleMappings[baseKey] = UserStoryCharacterMapping(
        id: 'local_base_${DateTime.now().millisecondsSinceEpoch}',
        generatedStoryId: storyId,
        storyRoleTemplateId: primaryGroup.primaryRole.id,
        characterId: characterId,
        parentApprovalStatus: ParentApprovalStatus.approved,
      );

      for (final role in primaryGroup.roles) {
        final roleClean = role.id.toLowerCase().trim();
        final roleKey = '$storyClean:$roleClean';
        clearedStoryRoleKeys.remove(roleKey);
        storyRoleMappings[roleKey] = UserStoryCharacterMapping(
          id: 'local_${DateTime.now().millisecondsSinceEpoch}_$roleClean',
          generatedStoryId: storyId,
          storyRoleTemplateId: role.id,
          characterId: characterId,
          parentApprovalStatus: ParentApprovalStatus.approved,
        );
      }
    }

    // Cập nhật heroCharacter để đồng bộ hiển thị
    for (final c in characters) {
      if (c.id == characterId && c.isParentApproved) {
        heroCharacter = c;
        break;
      }
    }
    notifyListeners();

    // 3. Đồng bộ lên Backend API cho vai chính (nếu có UUID hợp lệ)
    try {
      final effectiveGeneratedStoryId =
          await ensureGeneratedStoryId(storyId) ?? storyId;
      final genClean = effectiveGeneratedStoryId.toLowerCase().trim();
      storyRoleMappings['$genClean:$kGlobalStoryRoleKey'] = globalLocalMapping;

      final primaryRole = primaryGroup?.primaryRole;
      if (primaryRole != null && AppConfig.isValidUuid(primaryRole.id)) {
        final result = await CharacterMappingService.assignCharacterToRole(
          generatedStoryId: effectiveGeneratedStoryId,
          storyRoleTemplateId: primaryRole.id,
          characterId: characterId,
          token: authToken,
        );
        if (result != null) {
          final roleClean = primaryRole.id.toLowerCase().trim();
          storyRoleMappings['$storyClean:$roleClean'] = result;
          storyRoleMappings['$genClean:$roleClean'] = result;
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  /// Gán nhân vật vào vai diễn truyện (POST /api/user-story-character-mappings)
  Future<UserStoryCharacterMapping?> assignCharacterRole({
    required String storyId,
    required String storyRoleTemplateId,
    required String characterId,
    String? roleName,
  }) async {
    final roleClean = storyRoleTemplateId.toLowerCase().trim();
    final storyClean = storyId.toLowerCase().trim();
    final key = '$storyClean:$roleClean';
    clearedStoryRoleKeys.remove('$storyClean:$kGlobalStoryRoleKey');
    clearedStoryRoleKeys.remove(key);

    // 1. Luu ngay mapping cuc bo vao bo nho de StoryPlayer hien thi tuc thi
    final localMapping = UserStoryCharacterMapping(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      generatedStoryId: storyId,
      storyRoleTemplateId: storyRoleTemplateId,
      characterId: characterId,
      parentApprovalStatus: ParentApprovalStatus.approved,
    );
    storyRoleMappings[key] = localMapping;

    if (roleName != null && roleName.trim().isNotEmpty) {
      final baseKey = _normalizeBaseRoleKey(storyId, roleName);
      clearedStoryRoleKeys.remove(baseKey);
      storyRoleMappings[baseKey] = localMapping;
    }

    notifyListeners();

    // 2. Dam bao co GeneratedStoryId that tren Backend truoc khi luu mapping
    try {
      final effectiveGeneratedStoryId =
          await ensureGeneratedStoryId(storyId) ?? storyId;
      final genClean = effectiveGeneratedStoryId.toLowerCase().trim();
      if (roleName != null && roleName.trim().isNotEmpty) {
        final genBaseKey = _normalizeBaseRoleKey(
          effectiveGeneratedStoryId,
          roleName,
        );
        clearedStoryRoleKeys.remove(genBaseKey);
        storyRoleMappings[genBaseKey] = localMapping;
      }
      final result = await CharacterMappingService.assignCharacterToRole(
        generatedStoryId: effectiveGeneratedStoryId,
        storyRoleTemplateId: storyRoleTemplateId,
        characterId: characterId,
        token: authToken,
      );
      if (result != null) {
        storyRoleMappings[key] = result;
        storyRoleMappings['$genClean:$roleClean'] = result;
        notifyListeners();
      }
      return result ?? localMapping;
    } catch (_) {
      return localMapping;
    }
  }

  /// Lấy nhân vật đã được gán ở cấp toàn bộ truyện (storyId:*) nếu có
  KidCharacter? getGlobalMappedCharacterForStory(String storyId) {
    final storyClean = storyId.toLowerCase().trim();
    if (storyClean.isEmpty) return null;
    final mapping = storyRoleMappings['$storyClean:$kGlobalStoryRoleKey'];
    if (mapping == null || !mapping.isApproved) return null;
    for (final c in characters) {
      if (c.id == mapping.characterId && c.isParentApproved) {
        return c;
      }
    }
    return null;
  }

  /// Lấy nhân vật chính bất kỳ đã được bé gán cho cuốn truyện này (ưu tiên global, sau đó đến role đã gán)
  KidCharacter? getPrimaryMappedCharacterForStory(String storyId) {
    final globalChar = getGlobalMappedCharacterForStory(storyId);
    if (globalChar != null) return globalChar;

    final prefix = '${storyId.toLowerCase().trim()}:';
    for (final entry in storyRoleMappings.entries) {
      if (entry.key.startsWith(prefix) && entry.value.isApproved) {
        for (final c in characters) {
          if (c.id == entry.value.characterId && c.isParentApproved) {
            return c;
          }
        }
      }
    }
    return null;
  }

  /// Lấy danh sách tất cả các cặp (roleId -> KidCharacter) đã được bé gán cho cuốn truyện này
  Map<String, KidCharacter> getAllMappedCharactersForStory(String storyId) {
    final result = <String, KidCharacter>{};
    final prefix = '${storyId.toLowerCase().trim()}:';
    for (final entry in storyRoleMappings.entries) {
      if (entry.key.startsWith(prefix) && entry.value.isApproved) {
        final rolePart = entry.key.substring(prefix.length);
        if (rolePart.startsWith(kBaseRolePrefix)) continue;
        for (final c in characters) {
          if (c.id == entry.value.characterId && c.isParentApproved) {
            result[rolePart] = c;
            break;
          }
        }
      }
    }
    return result;
  }

  /// Resolves a custom `KidCharacter` ONLY if the child explicitly assigned one to `(storyId, roleId)`
  /// AND the character has been verified and approved by the parent (`isParentApproved == true`).
  KidCharacter? getMappedCharacterForRole(String storyId, String? roleId) {
    if (roleId == null || roleId.isEmpty) return null;
    final key =
        '${storyId.toLowerCase().trim()}:${roleId.toLowerCase().trim()}';
    final mapping = storyRoleMappings[key];
    if (mapping != null && mapping.isApproved) {
      for (final c in characters) {
        if (c.id == mapping.characterId && c.isParentApproved) {
          return c;
        }
      }
    }
    return null;
  }

  /// Tra cứu nhân vật của bé đã gán theo tên gốc của nhóm vai diễn (ví dụ: "Thỏ" hoặc "Rùa")
  KidCharacter? getMappedCharacterForBaseRoleName(
    String storyId,
    String? roleName,
  ) {
    if (roleName == null || roleName.trim().isEmpty) return null;
    final key = _normalizeBaseRoleKey(storyId, roleName);
    final mapping = storyRoleMappings[key];
    if (mapping != null && mapping.isApproved) {
      for (final c in characters) {
        if (c.id == mapping.characterId && c.isParentApproved) {
          return c;
        }
      }
    }
    return null;
  }

  /// Khôi phục vai diễn về mẫu gốc của Content Manager (CM)
  void clearRoleMapping(String storyId, String roleId, {String? roleName}) {
    final storyClean = storyId.toLowerCase().trim();
    final key = '$storyClean:${roleId.toLowerCase().trim()}';
    final removed = storyRoleMappings.remove(key);
    if (removed != null && AppConfig.isValidUuid(removed.id)) {
      CharacterMappingService.deleteMapping(removed.id, token: authToken);
    }
    final cachedGenId = getCachedGeneratedStoryId(storyId);
    if (cachedGenId != null && cachedGenId.isNotEmpty) {
      final genKey =
          '${cachedGenId.toLowerCase().trim()}:${roleId.toLowerCase().trim()}';
      final genRemoved = storyRoleMappings.remove(genKey);
      if (genRemoved != null && AppConfig.isValidUuid(genRemoved.id)) {
        CharacterMappingService.deleteMapping(genRemoved.id, token: authToken);
      }
    }
    storyRoleMappings.remove('$storyClean:$kGlobalStoryRoleKey');
    clearedStoryRoleKeys.add(key);
    if (roleName != null && roleName.trim().isNotEmpty) {
      final baseKey = _normalizeBaseRoleKey(storyId, roleName);
      storyRoleMappings.remove(baseKey);
      clearedStoryRoleKeys.add(baseKey);
      if (cachedGenId != null && cachedGenId.isNotEmpty) {
        final genBaseKey = _normalizeBaseRoleKey(cachedGenId, roleName);
        storyRoleMappings.remove(genBaseKey);
        clearedStoryRoleKeys.add(genBaseKey);
      }
    }
    notifyListeners();
  }

  /// Khôi phục toàn bộ các vai diễn trong truyện về mẫu gốc của Content Manager (CM)
  void resetRoleMappingsForStory(String storyId) {
    final storyClean = storyId.toLowerCase().trim();
    final prefix = '$storyClean:';
    for (final entry in storyRoleMappings.entries) {
      if (entry.key.startsWith(prefix) && AppConfig.isValidUuid(entry.value.id)) {
        CharacterMappingService.deleteMapping(entry.value.id, token: authToken);
      }
    }
    storyRoleMappings.removeWhere((key, _) => key.startsWith(prefix));
    clearedStoryRoleKeys.add('$storyClean:$kGlobalStoryRoleKey');
    final cachedGenId = getCachedGeneratedStoryId(storyId);
    if (cachedGenId != null && cachedGenId.isNotEmpty) {
      final genClean = cachedGenId.toLowerCase().trim();
      final genPrefix = '$genClean:';
      for (final entry in storyRoleMappings.entries) {
        if (entry.key.startsWith(genPrefix) &&
            AppConfig.isValidUuid(entry.value.id)) {
          CharacterMappingService.deleteMapping(
            entry.value.id,
            token: authToken,
          );
        }
      }
      storyRoleMappings.removeWhere((key, _) => key.startsWith(genPrefix));
      clearedStoryRoleKeys.add('$genClean:$kGlobalStoryRoleKey');
    }
    heroCharacter = null;
    companionCharacter = null;
    notifyListeners();
  }

  // ==========================================
  // LUỒNG 8: BÁO CÁO NỘI DUNG AN TOÀN CHO BÉ
  // ==========================================
  /// Gửi báo cáo nội dung không phù hợp (POST /api/content-reports)
  Future<ContentReportResult> reportContent({
    required ReportTargetType targetType,
    required String targetId,
    required String reason,
  }) async {
    return await ContentReportService.reportContent(
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      token: authToken,
    );
  }
}
