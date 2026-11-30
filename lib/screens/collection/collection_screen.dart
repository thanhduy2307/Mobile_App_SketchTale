import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/kid_friendly_alert.dart';
import '../role_assignment/role_assignment_screen.dart';
import '../story_player/story_player_screen.dart';
import 'collection_controller.dart';
import 'collection_styles.dart';
import 'components/character_card.dart';
import 'components/collection_achievements_view.dart';
import 'components/collection_hero_header.dart';
import 'components/collection_segment_bar.dart';
import 'components/completed_story_card.dart';
import 'dialogs/select_story_for_roleplay_sheet.dart';

export 'collection_controller.dart';
export 'collection_styles.dart';

/// Man hinh Tu Do & Goc Cua Be (Clean View Component)
/// Cau truc theo mo hinh React JSX + CSS:
/// - Controller [CollectionController] quan ly State & Logic
/// - Stylesheet [CollectionStyles] quan ly dinh dang Box/Text
/// - Giao dien tinh gian, hien thi 3 Segment: Nhan vat 3D, Truyen da doc, Thanh tich
class CollectionScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onOpenDrawing;
  final VoidCallback? onOpenLibrary;

  const CollectionScreen({
    super.key,
    required this.appState,
    required this.onOpenDrawing,
    this.onOpenLibrary,
  });

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  late final CollectionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CollectionController();
    _controller.loadAllAchievementStats(widget.appState);
    _controller.loadCreditLogs(widget.appState.authToken);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    KidFriendlyAlert.showToast(context, message: message);
  }

  void _playSound(KidCharacter char) {
    _showToast('${char.name}: "${char.voicePhrase}"');
  }

  void _onRoleplay(KidCharacter char) {
    // Lấy danh sách truyện hợp lệ cho phép bé đọc
    final availableStories = widget.appState.stories.isNotEmpty
        ? widget.appState.stories
        : widget.appState.storyTemplates
            .where((t) => t.status == 2 && (t.parentAllow ?? true))
            .map((t) => t.toStory())
            .toList();

    // Mở bảng chọn truyện để bé tự do chọn truyện muốn cùng nhân vật tham gia
    SelectStoryForRoleplaySheet.show(
      context,
      character: char,
      stories: availableStories,
      onStorySelected: (selectedStory) {
        widget.appState.setHeroCharacter(char);
        widget.appState.setCurrentStory(selectedStory);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RoleAssignmentScreen(
              appState: widget.appState,
              story: selectedStory,
            ),
          ),
        );
      },
    );
  }

  void _onRenameCharacter(KidCharacter char) {
    final textController = TextEditingController(text: char.name);
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF8),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFFCD34D), width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28001050),
                  offset: Offset(0, 10),
                  blurRadius: 26,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFF59E0B),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: char.avatarAsset.startsWith('assets/')
                        ? Image.asset(char.avatarAsset, fit: BoxFit.contain)
                        : Image.network(
                            char.avatarAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.pets_rounded,
                              color: Color(0xFFD97706),
                              size: 36,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Đặt Tên Mới Cho Bạn Nhỏ',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF92400E),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Bé hãy đặt một cái tên thật đáng yêu cho người bạn 3D này nhé!',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: textController,
                  autofocus: true,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Nhập tên mới cho bạn nhỏ...',
                    prefixIcon: const Icon(
                      Icons.badge_rounded,
                      color: Color(0xFFD97706),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFFCD34D)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Color(0xFFFCD34D),
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Color(0xFFF59E0B),
                        width: 2.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Color(0xFFFCD34D),
                            width: 1.8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Để Sau',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Squishy3DButton(
                        onPressed: () async {
                          final newName = textController.text.trim();
                          if (newName.isNotEmpty) {
                            Navigator.of(ctx).pop();
                            await widget.appState.updateCharacterName(
                              char.id,
                              newName,
                            );
                            _showToast(
                              'Đã đổi tên bạn nhỏ thành "$newName"!',
                            );
                          }
                        },
                        height: 46,
                        depth: 3.5,
                        backgroundColor: const Color(0xFFF59E0B),
                        bevelColor: const Color(0xFFD97706),
                        child: const Center(
                          child: Text(
                            'Lưu Tên Mới',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCharactersTab(AppState state, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Quick Action: Vẽ thêm bạn 3D
        GestureDetector(
          onTap: widget.onOpenDrawing,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFFE4E2DD),
                  offset: Offset(0, 3),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFFD99800),
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Vẽ thêm bạn 3D mới ngay',
                        style: AppTypography.headlineSm(
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'Biến nét vẽ của bé thành nhân vật sống động',
                        style: AppTypography.bodySm(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.primary,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Danh sách nhân vật
        if (state.characters.isEmpty)
          AppEmptyState(
            icon: Icons.palette_outlined,
            title: 'Chưa có nhân vật nào!',
            message: 'Bé hãy vào mục Bé Vẽ Tranh để tạo nhân vật đầu tiên nhé!',
            actionLabel: 'Vẽ Bạn Mới Ngay',
            onAction: widget.onOpenDrawing,
          )
        else if (isTablet)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: Responsive.gridColumns(
                context,
                mobile: 1,
                tablet: 2,
                desktop: 3,
              ),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 155,
            ),
            itemCount: state.characters.length,
            itemBuilder: (_, idx) => CharacterCard(
              character: state.characters[idx],
              onPlaySound: () => _playSound(state.characters[idx]),
              onRoleplay: () => _onRoleplay(state.characters[idx]),
              onRename: () => _onRenameCharacter(state.characters[idx]),
            ),
          )
        else
          Column(
            children: state.characters.map((char) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CharacterCard(
                  character: char,
                  onPlaySound: () => _playSound(char),
                  onRoleplay: () => _onRoleplay(char),
                  onRename: () => _onRenameCharacter(char),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  void _openStory(Story story) {
    widget.appState.setCurrentStory(story);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StoryPlayerScreen(
          story: story,
          appState: widget.appState,
        ),
      ),
    );
  }

  Widget _buildCompletedStoriesTab() {
    final completedStories = widget.appState.completedStories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (completedStories.isEmpty)
          AppEmptyState(
            icon: Icons.menu_book_rounded,
            title: 'Chưa có câu chuyện nào đã đọc!',
            message: 'Bé hãy chọn một câu chuyện trong Kho Truyện để cùng đọc và phiêu lưu nhé!',
            actionLabel: 'Khám Phá Kho Truyện',
            onAction: widget.onOpenLibrary,
          )
        else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Truyện Bé Đã Hoàn Thành (${completedStories.length})',
              style: AppTypography.headlineSm(color: AppColors.onSurface),
            ),
          ),
          ...completedStories.map(
            (s) => CompletedStoryCard(
              title: s.title,
              artist: s.characterName.isNotEmpty ? s.characterName : widget.appState.kidName,
              imageUrl: s.coverUrl,
              onReplay: () => _openStory(s),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final isTablet = Responsive.isTabletOrDesktop(context);

    final activeProfile = state.activeChildProfile ??
        ChildProfile(
          id: 'local-child',
          nickName: state.kidName,
          dailyTimeLimit: state.screenTimeMinutesAllowed,
          stars: state.stars,
          streakDays: state.streakDays,
        );

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: () => _controller.refreshProfile(
            state,
            onToast: _showToast,
          ),
          color: AppColors.primaryContainer,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            child: ResponsiveContainer(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.horizontalPadding(context),
                vertical: 14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Unified Hero Profile Header Card
                  CollectionHeroHeader(
                    profile: activeProfile,
                    state: state,
                    isRefreshing: _controller.isRefreshing,
                    onRefresh: () => _controller.refreshProfile(
                      state,
                      onToast: _showToast,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Segment Switcher (Nhân vật | Truyện đã đọc | Thành tích)
                  CollectionSegmentBar(
                    activeSegment: _controller.activeSegment,
                    characterCount: state.characters.length,
                    onSegmentChanged: (idx) =>
                        _controller.setSegment(idx, state),
                  ),

                  const SizedBox(height: 18),

                  // 3. Tab Contents
                  if (_controller.activeSegment == 0)
                    _buildCharactersTab(state, isTablet)
                  else if (_controller.activeSegment == 1)
                    _buildCompletedStoriesTab()
                  else
                    CollectionAchievementsView(
                      profile: activeProfile,
                      state: state,
                      quizHistory: _controller.quizHistory,
                      correctAnswersCount:
                          _controller.realCorrectQuizAnswersCount,
                      vocabularyCount: _controller.realVocabularyCount,
                      learnedVocabularies: _controller.learnedVocabularies,
                      creditLogs: _controller.creditLogs,
                      isLoadingCreditLogs: _controller.isLoadingCreditLogs,
                    ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

