import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/app_screen_background.dart';
import 'components/role_character_shelf.dart';
import 'components/role_slot_card.dart';
import 'components/role_story_summary.dart';
import 'role_assignment_controller.dart';

export 'role_assignment_controller.dart';
export 'role_assignment_styles.dart';

/// Màn hình Phân Vai Nhân Vật Vào Truyện (RoleAssignmentScreen)
/// Đã tinh giản gọn đẹp: Bỏ huy hiệu Sao, bỏ hộp hướng dẫn thừa và tự động gộp nhóm vai diễn
/// (ví dụ: Thỏ 1..5 -> Vai Thỏ, Rùa 1..5 -> Vai Rùa) để bé gán 1 lần áp dụng cho toàn bộ truyện.
class RoleAssignmentScreen extends StatefulWidget {
  final AppState appState;
  final Story? story;

  const RoleAssignmentScreen({
    super.key,
    required this.appState,
    this.story,
  });

  @override
  State<RoleAssignmentScreen> createState() => _RoleAssignmentScreenState();
}

class _RoleAssignmentScreenState extends State<RoleAssignmentScreen> {
  late final RoleAssignmentController _controller;

  Story get _effectiveStory => widget.story ?? widget.appState.currentStory;

  @override
  void initState() {
    super.initState();
    if (widget.story != null) {
      widget.appState.setCurrentStory(widget.story!);
    }
    _controller = RoleAssignmentController();
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
    _controller.loadStoryRoles(
      storyId: _effectiveStory.id,
      token: widget.appState.authToken,
      storyTitle: _effectiveStory.title,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final story = _effectiveStory;
    final isTablet = Responsive.isTabletOrDesktop(context);

    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(74),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: Responsive.kMaxContentWidth,
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    Responsive.horizontalPadding(context),
                    8,
                    Responsive.horizontalPadding(context),
                    4,
                  ),
                  child: Container(
                    height: 62,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.outline, width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A001050),
                          offset: Offset(0, 2),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // 1. Bên trái: Nút "< Quay lại" (chuẩn pill badge đồng bộ)
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(9999),
                              border: Border.all(
                                color: AppColors.outline,
                                width: 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x08001050),
                                  offset: Offset(0, 1),
                                  blurRadius: 3,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 14,
                                  color: AppColors.secondary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Quay lại',
                                  style: AppTypography.labelMd(
                                    color: AppColors.secondary,
                                  ).copyWith(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 2. Ở giữa: Tiêu đề "Phân Vai Nhân Vật" & tên câu chuyện
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Phân Vai Nhân Vật',
                                  style:
                                      AppTypography.headlineSm(
                                        color: AppColors.onSurface,
                                      ).copyWith(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  story.title.isNotEmpty
                                      ? 'Truyện: ${story.title}'
                                      : 'Hóa thân nhân vật vào thế giới cổ tích',
                                  style: AppTypography.labelSm(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 3. Bên phải: Huy hiệu số vai diễn
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(
                              color: const Color(0xFFFCD34D),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.theater_comedy_rounded,
                                size: 16,
                                color: Color(0xFF92400E),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${_controller.roleGroups.length} vai',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ResponsiveContainer(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.horizontalPadding(context),
              vertical: 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Thẻ tóm tắt truyện gọn gàng
                RoleStorySummary(
                  story: story,
                  rolesCount: _controller.roleGroups.length,
                ),
                const SizedBox(height: 16),

                // 2. Danh sách các nhóm vai diễn của câu chuyện (đã gộp theo nhân vật xuyên suốt truyện)
                if (_controller.isLoadingRoles)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: AppLoadingLogo(size: 48),
                    ),
                  )
                else
                  _buildRoleSlotsList(state, isTablet),

                const SizedBox(height: 20),

                // 3. Tiêu đề Kho Bạn Bè Của Bé
                Row(
                  children: [
                    Text(
                      'Kho Bạn Bè Của Bé',
                      style: AppTypography.headlineSm(
                        color: AppColors.onSurface,
                      ).copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryFixed,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        '${state.approvedCharacters.length} bạn nhỏ',
                        style: AppTypography.labelSm(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 4. Danh sách nhân vật bé đã vẽ
                RoleCharacterShelf(
                  state: state,
                  isTablet: isTablet,
                  controller: _controller,
                  onSelectCharacter: (char) =>
                      _controller.assignCharacterToTargetSlot(
                        context: context,
                        state: state,
                        character: char,
                      ),
                ),

                const SizedBox(height: 22),

                // 5. Nút Khởi hành chuyến phiêu lưu
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isTablet ? 460 : double.infinity,
                    ),
                    child: Squishy3DButton.primary(
                      height: 54,
                      depth: 4.5,
                      onPressed: () => _controller.startStory(context, state),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.auto_stories_rounded,
                            size: 22,
                            color: AppColors.onPrimary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Bắt Đầu Đọc Truyện',
                            style: AppTypography.headlineSm(
                              color: AppColors.onPrimary,
                            ).copyWith(fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSlotsList(AppState state, bool isTablet) {
    final groups = _controller.roleGroups;

    if (groups.isEmpty) {
      return isTablet
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildSlotCardForIndex(state, 0, null)),
                  const SizedBox(width: 14),
                  Expanded(child: _buildSlotCardForIndex(state, 1, null)),
                ],
              ),
            )
          : Column(
              children: [
                _buildSlotCardForIndex(state, 0, null),
                const SizedBox(height: 12),
                _buildSlotCardForIndex(state, 1, null),
              ],
            );
    }

    if (isTablet && groups.length > 1) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = (constraints.maxWidth - 14) / 2;
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (var i = 0; i < groups.length; i++)
                SizedBox(
                  width: itemWidth > 300 ? itemWidth : constraints.maxWidth,
                  child: _buildSlotCardForIndex(state, i, groups[i]),
                ),
            ],
          );
        },
      );
    }

    return Column(
      children: [
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildSlotCardForIndex(state, i, groups[i]),
        ],
      ],
    );
  }

  Widget _buildSlotCardForIndex(
    AppState state,
    int index,
    StoryRoleGroup? group,
  ) {
    final effectiveGroup =
        group ??
        (index < _controller.roleGroups.length
            ? _controller.roleGroups[index]
            : null);

    final assignedChar = effectiveGroup != null
        ? _controller.getAssignedCharacterForGroup(state, effectiveGroup, index)
        : (index == 0 ? state.heroCharacter : state.companionCharacter);

    final roleName =
        effectiveGroup?.baseName ??
        (index == 0
            ? 'Nhân Vật Chính'
            : (index == 1 ? 'Bạn Đồng Hành' : 'Vai ${index + 1}'));

    final title = 'VAI ${index + 1}: ${roleName.toUpperCase()}';

    return RoleSlotCard(
      title: title,
      description: '',
      assignedCharacter: assignedChar,
      roleTemplate: effectiveGroup?.primaryRole,
      isTarget: _controller.targetSlotIndex == index,
      onTap: () => _controller.setTargetSlot(index),
      onClear: () {
        if (effectiveGroup != null) {
          _controller.resetGroupToDefault(
            state: state,
            group: effectiveGroup,
            index: index,
          );
        } else {
          if (index == 0) state.assignHeroCharacter(null);
          if (index == 1) state.assignCompanionCharacter(null);
        }
      },
      onResetDefault: () {
        if (effectiveGroup != null) {
          _controller.resetGroupToDefault(
            state: state,
            group: effectiveGroup,
            index: index,
          );
        } else {
          if (index == 0) state.assignHeroCharacter(null);
          if (index == 1) state.assignCompanionCharacter(null);
        }
      },
    );
  }
}
