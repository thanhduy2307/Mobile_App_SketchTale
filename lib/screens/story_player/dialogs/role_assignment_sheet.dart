import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_loading.dart';
import '../../role_assignment/dialogs/role_unapproved_warning_dialog.dart';
import '../story_player_styles.dart';

/// BottomSheet: Gán nhân vật của bé vào vai diễn xuyên suốt toàn bộ các trang truyện
/// Cho phép bé chọn 1 nhân vật đồng hành xuyên suốt tất cả các trang từ đầu đến cuối truyện,
/// hoặc phân vai chi tiết từng nhân vật, hoặc quay về mẫu nhân vật gốc của Content Manager (CM).
class RoleAssignmentSheet extends StatefulWidget {
  final AppState appState;
  final Story story;
  final List<StoryRoleTemplate> storyRoles;
  final List<UserStoryCharacterMapping> storyMappings;
  final void Function(String msg) onShowToast;
  final VoidCallback onRolesChanged;

  const RoleAssignmentSheet({
    super.key,
    required this.appState,
    required this.story,
    required this.storyRoles,
    required this.storyMappings,
    required this.onShowToast,
    required this.onRolesChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required AppState appState,
    required Story story,
    required List<StoryRoleTemplate> storyRoles,
    required List<UserStoryCharacterMapping> storyMappings,
    required void Function(String msg) onShowToast,
    required VoidCallback onRolesChanged,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoleAssignmentSheet(
        appState: appState,
        story: story,
        storyRoles: storyRoles,
        storyMappings: storyMappings,
        onShowToast: onShowToast,
        onRolesChanged: onRolesChanged,
      ),
    );
  }

  @override
  State<RoleAssignmentSheet> createState() => _RoleAssignmentSheetState();
}

class _RoleAssignmentSheetState extends State<RoleAssignmentSheet> {
  KidCharacter? _resolveMappedKidCharacter(StoryRoleTemplate role) {
    // 1. Kiem tra mapping theo roleId truc tiep tu appState cho dung vai nay
    final fromState = widget.appState.getMappedCharacterForRole(
      widget.story.id,
      role.id,
    );
    if (fromState != null && fromState.isParentApproved) return fromState;

    // 1.5. Kiem tra mapping theo ten nhom vai (vi du: "Thỏ" hoac "Rùa")
    final fromBase = widget.appState.getMappedCharacterForBaseRoleName(
      widget.story.id,
      role.baseRoleName,
    );
    if (fromBase != null && fromBase.isParentApproved) return fromBase;

    // Neu vai nay da duoc be chu dong go ve mac dinh CM thi khong lay mapping cu tu may chu
    if (widget.appState.isRoleExplicitlyCleared(
      widget.story.id,
      role.id,
      roleName: role.baseRoleName,
    )) {
      return null;
    }

    // 2. Kiem tra mapping tu may chu cho dung vai nay
    for (final m in widget.storyMappings) {
      if (m.isApproved &&
          m.storyRoleTemplateId.toLowerCase() == role.id.toLowerCase()) {
        if (widget.appState.isCharacterAssignedToAnotherRoleInStory(
          storyId: widget.story.id,
          characterId: m.characterId,
          currentRoleId: role.id,
          currentBaseRoleName: role.baseRoleName,
        )) {
          continue;
        }
        for (final c in widget.appState.characters) {
          if (c.id == m.characterId && c.isParentApproved) return c;
        }
      }
    }

    // Neu vai nay chua duoc gan rieng, tra ve null de he thong tu dong lay anh goc tu CM
    return null;
  }

  KidCharacter? _resolveGlobalStoryCharacter() {
    final globalChar = widget.appState.getGlobalMappedCharacterForStory(
      widget.story.id,
    );
    if (globalChar != null && globalChar.isParentApproved) return globalChar;

    // Nếu truyện chỉ có 1 vai diễn và vai đó đã được gán nhân vật, hiển thị đồng bộ ở thẻ toàn truyện
    if (widget.storyRoles.length == 1) {
      return _resolveMappedKidCharacter(widget.storyRoles.first);
    }
    return null;
  }

  Widget _buildGlobalWholeStoryAssignmentCard() {
    final globalChar = _resolveGlobalStoryCharacter();
    final isGlobalMapped = globalChar != null;
    final totalPages = widget.story.totalPages > 0
        ? widget.story.totalPages
        : (widget.story.pages.isNotEmpty ? widget.story.pages.length : 1);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isGlobalMapped
              ? const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)]
              : const [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isGlobalMapped
              ? const Color(0xFFF59E0B)
              : const Color(0xFF7DD3FC),
          width: 1.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12001050),
            offset: Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isGlobalMapped
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF0284C7),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        'Toàn bộ truyện ($totalPages trang)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Text(
                      'Gán 1 Nhân Vật Xuyên Suốt Truyện',
                      style: AppTypography.headlineSm(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              if (isGlobalMapped)
                TextButton.icon(
                  onPressed: () {
                    widget.appState.resetRoleMappingsForStory(widget.story.id);
                    widget.storyMappings.clear();
                    setState(() {});
                    widget.onRolesChanged();
                    widget.onShowToast(
                      'Đã đặt lại nhân vật nguyên bản của câu chuyện.',
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 14),
                  label: const Text(
                    'Nhân vật gốc',
                    style: TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isGlobalMapped
                ? 'Bạn "${globalChar.name}" đang đồng hành xuyên suốt tất cả $totalPages trang của truyện.'
                : 'Chọn 1 bạn nhỏ dưới đây để bạn ấy xuất hiện xuyên suốt ở tất cả các trang của cuốn truyện nhé!',
            style: TextStyle(
              fontSize: 12,
              fontWeight: isGlobalMapped ? FontWeight.w800 : FontWeight.w600,
              color: isGlobalMapped
                  ? const Color(0xFF92400E)
                  : AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          if (widget.appState.approvedCharacters.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Chưa có nhân vật nào được Ba Mẹ duyệt. Bé hãy nhờ Ba Mẹ duyệt nhân vật ở Tủ Đồ nhé.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            )
          else
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: widget.appState.approvedCharacters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final char = widget.appState.approvedCharacters[idx];
                  final isAssignedHere = globalChar?.id == char.id;
                  final isApproved = char.isParentApproved;

                  return GestureDetector(
                    onTap: () async {
                      if (!isApproved) return;
                      final res = await widget.appState
                          .assignCharacterToEntireStory(
                            storyId: widget.story.id,
                            characterId: char.id,
                            roles: widget.storyRoles,
                          );
                      if (!mounted) return;
                      if (res.isValidationRejected) {
                        widget.onShowToast(
                          res.errorMessage ??
                              'Bạn nhỏ này chưa phù hợp với vai diễn chính, bé chọn bạn khác nhé!',
                        );
                        return;
                      }
                      setState(() {});
                      widget.onRolesChanged();
                      widget.onShowToast(
                        'Đã gán bạn "${char.name}" xuất hiện xuyên suốt tất cả $totalPages trang truyện!',
                      );
                    },
                    child: Container(
                      width: 94,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isAssignedHere
                            ? const Color(0xFFFEF3C7)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isAssignedHere
                              ? const Color(0xFFD97706)
                              : AppColors.outlineVariant,
                          width: isAssignedHere ? 2.2 : 1.0,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: char.avatar3dUrl.startsWith('assets/')
                                  ? Image.asset(
                                      char.avatar3dUrl,
                                      fit: BoxFit.contain,
                                    )
                                  : Image.network(
                                      char.avatar3dUrl,
                                      fit: BoxFit.cover,
                                      loadingBuilder: appImageLoadingBuilder,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.cruelty_free_rounded,
                                        size: 28,
                                        color: AppColors.primary,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            char.name,
                            style: AppTypography.labelSm(
                              color: isAssignedHere
                                  ? const Color(0xFF92400E)
                                  : AppColors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            isAssignedHere ? 'Toàn truyện' : 'Chọn toàn truyện',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: isAssignedHere
                                  ? const Color(0xFFB45309)
                                  : AppColors.onSurfaceVariant,
                              fontWeight: isAssignedHere
                                  ? FontWeight.w900
                                  : FontWeight.normal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRoleGroupAssignmentItem(StoryRoleGroup group) {
    final role = group.primaryRole;
    KidCharacter? mappedChar;
    for (final r in group.roles) {
      mappedChar = _resolveMappedKidCharacter(r);
      if (mappedChar != null) break;
    }
    final isRoleMapped = mappedChar != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: StoryPlayerStyles.roleCardDecoration(isRoleMapped: isRoleMapped),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: StoryPlayerStyles.roleBadgeDecoration,
                    child: Text(
                      role.storyRoleType == StoryRoleType.mainCharacter
                          ? 'Vai diễn'
                          : 'Bạn đồng hành',
                      style: AppTypography.labelSm(color: AppColors.secondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    group.baseName,
                    style: AppTypography.headlineSm(color: AppColors.onSurface),
                  ),
                ],
              ),
              if (isRoleMapped)
                TextButton.icon(
                  onPressed: () {
                    for (final r in group.roles) {
                      widget.appState.clearRoleMapping(
                        widget.story.id,
                        r.id,
                        roleName: group.baseName,
                      );
                      widget.storyMappings.removeWhere(
                        (m) =>
                            m.storyRoleTemplateId.toLowerCase() ==
                            r.id.toLowerCase(),
                      );
                    }
                    setState(() {});
                    widget.onRolesChanged();
                    widget.onShowToast(
                      'Đã chuyển vai "${group.baseName}" về nhân vật gốc của truyện.',
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 14),
                  label: const Text('Nhân vật gốc', style: TextStyle(fontSize: 11)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isRoleMapped
                ? 'Bạn nhỏ đang đóng vai: ${mappedChar.name} (xuyên suốt toàn truyện)'
                : 'Đang dùng: Nhân vật gốc của câu chuyện',
            style: TextStyle(
              fontSize: 12,
              fontWeight: isRoleMapped ? FontWeight.bold : FontWeight.normal,
              color: isRoleMapped ? AppColors.secondary : AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          if (widget.appState.approvedCharacters.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Chưa có nhân vật nào được Ba Mẹ duyệt. Bé hãy nhờ Ba Mẹ duyệt nhân vật ở Tủ Đồ nhé.',
                style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
              ),
            )
          else
            SizedBox(
              height: 106,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: widget.appState.approvedCharacters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final char = widget.appState.approvedCharacters[idx];
                  final isAssignedHere = mappedChar?.id == char.id;
                  final isApproved = char.isParentApproved;

                  return GestureDetector(
                    onTap: () async {
                      if (!isApproved) {
                        RoleUnapprovedWarningDialog.show(context, char.name);
                        return;
                      }

                      // Xác thực vai đầu tiên của nhóm với Backend trước (Category / CanFly / CanSwim)
                      if (group.roles.isNotEmpty) {
                        final firstRes = await widget.appState
                            .assignCharacterRoleValidated(
                              storyId: widget.story.id,
                              storyRoleTemplateId: group.roles.first.id,
                              characterId: char.id,
                              roleName: group.baseName,
                            );
                        if (!mounted) return;
                        if (firstRes.isValidationRejected) {
                          widget.onShowToast(
                            firstRes.errorMessage ??
                                'Bạn nhỏ này chưa phù hợp với vai "${group.baseName}", bé chọn bạn khác nhé!',
                          );
                          return;
                        }
                      }

                      // Gỡ nhân vật này khỏi các nhóm vai khác (nếu đang đóng vai khác)
                      final allGroups = StoryRoleGroup.groupRoles(widget.storyRoles);
                      for (final otherGroup in allGroups) {
                        if (otherGroup.baseName.toLowerCase() !=
                            group.baseName.toLowerCase()) {
                          for (final otherRole in otherGroup.roles) {
                            final otherAssigned = _resolveMappedKidCharacter(
                              otherRole,
                            );
                            if (otherAssigned != null &&
                                otherAssigned.id == char.id) {
                              widget.appState.clearRoleMapping(
                                widget.story.id,
                                otherRole.id,
                                roleName: otherGroup.baseName,
                              );
                            }
                            widget.storyMappings.removeWhere(
                              (m) =>
                                  m.storyRoleTemplateId.toLowerCase() ==
                                      otherRole.id.toLowerCase() &&
                                  m.characterId == char.id,
                            );
                          }
                        }
                      }

                      // Gán nhân vật này cho các role còn lại thuộc nhóm vai (ví dụ Thỏ 2..Thỏ 5)
                      for (var idx = 1; idx < group.roles.length; idx++) {
                        final r = group.roles[idx];
                        await widget.appState.assignCharacterRoleValidated(
                          storyId: widget.story.id,
                          storyRoleTemplateId: r.id,
                          characterId: char.id,
                          roleName: group.baseName,
                        );
                      }
                      if (!mounted) return;
                      setState(() {});
                      widget.onRolesChanged();
                      widget.onShowToast(
                        'Đã chọn bạn "${char.name}" vào vai "${group.baseName}" xuyên suốt toàn truyện!',
                      );
                    },
                    child: Container(
                      width: 90,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isAssignedHere
                            ? AppColors.secondaryFixedDim.withValues(alpha: 0.3)
                            : AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isAssignedHere
                              ? AppColors.secondary
                              : AppColors.outlineVariant,
                          width: isAssignedHere ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: char.avatar3dUrl.startsWith('assets/')
                                  ? Image.asset(
                                      char.avatar3dUrl,
                                      fit: BoxFit.contain,
                                    )
                                  : Image.network(
                                      char.avatar3dUrl,
                                      fit: BoxFit.cover,
                                      loadingBuilder: appImageLoadingBuilder,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.cruelty_free_rounded,
                                        size: 28,
                                        color: AppColors.primary,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            char.name,
                            style: AppTypography.labelSm(
                              color: isAssignedHere
                                  ? AppColors.secondary
                                  : AppColors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            isAssignedHere ? 'Đang chọn' : 'Chọn bạn',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: isAssignedHere
                                  ? AppColors.secondary
                                  : AppColors.onSurfaceVariant,
                              fontWeight: isAssignedHere
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRoleAssignmentItem(StoryRoleTemplate role) {
    final mappedChar = _resolveMappedKidCharacter(role);
    final isRoleMapped = mappedChar != null;
    final directlyMapped = widget.appState.getMappedCharacterForRole(
      widget.story.id,
      role.id,
    );
    final isDirectlyMapped = directlyMapped != null && directlyMapped.isParentApproved;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: StoryPlayerStyles.roleCardDecoration(isRoleMapped: isRoleMapped),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: StoryPlayerStyles.roleBadgeDecoration,
                    child: Text(
                      role.storyRoleType == StoryRoleType.mainCharacter
                          ? 'Vai chính'
                          : 'Bạn đồng hành',
                      style: AppTypography.labelSm(color: AppColors.secondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    role.roleName,
                    style: AppTypography.headlineSm(color: AppColors.onSurface),
                  ),
                ],
              ),
              if (isRoleMapped)
                TextButton.icon(
                  onPressed: () {
                    widget.appState.clearRoleMapping(widget.story.id, role.id);
                    widget.storyMappings.removeWhere(
                      (m) =>
                          m.storyRoleTemplateId.toLowerCase() ==
                          role.id.toLowerCase(),
                    );
                    if (role.storyRoleType == StoryRoleType.mainCharacter) {
                      widget.appState.assignHeroCharacter(null);
                    } else if (role.storyRoleType == StoryRoleType.companion) {
                      widget.appState.assignCompanionCharacter(null);
                    }
                    setState(() {});
                    widget.onRolesChanged();
                    widget.onShowToast(
                      'Đã chuyển vai "${role.roleName}" về nhân vật gốc của truyện.',
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 14),
                  label: const Text('Nhân vật gốc', style: TextStyle(fontSize: 11)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isRoleMapped
                ? 'Bạn nhỏ đang đóng vai: ${mappedChar.name}'
                : 'Đang dùng: Mẫu nhân vật gốc từ Content Manager (CM)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: isRoleMapped ? FontWeight.bold : FontWeight.normal,
              color: isRoleMapped ? AppColors.secondary : AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),

          // Danh sách bạn nhỏ của bé
          if (widget.appState.approvedCharacters.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Chưa có nhân vật nào được Ba Mẹ duyệt. Bé hãy nhờ Ba Mẹ duyệt nhân vật ở Tủ Đồ nhé.',
                style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
              ),
            )
          else ...[
            Text(
              'Chọn bạn nhỏ của bé vào vai này:',
              style: AppTypography.labelSm(color: AppColors.onSurface),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: widget.appState.approvedCharacters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final char = widget.appState.approvedCharacters[idx];
                  final isAssignedHere = mappedChar?.id == char.id;
                  final isApproved = char.isParentApproved;

                  return GestureDetector(
                    onTap: () async {
                      if (!isApproved) {
                        RoleUnapprovedWarningDialog.show(context, char.name);
                        return;
                      }

                      // Gán vai và kiểm tra điều kiện Category / CanFly / CanSwim với Backend trước
                      final res = await widget.appState
                          .assignCharacterRoleValidated(
                            storyId: widget.story.id,
                            storyRoleTemplateId: role.id,
                            characterId: char.id,
                          );
                      if (!mounted) return;
                      if (res.isValidationRejected) {
                        widget.onShowToast(
                          res.errorMessage ??
                              'Bạn nhỏ này chưa phù hợp với vai "${role.roleName}", bé chọn bạn khác nhé!',
                        );
                        return;
                      }

                      // Neu ban nho nay da duoc gan cho vai khac trong truyen, go vai cu ve mac dinh CM
                      for (final otherRole in widget.storyRoles) {
                        if (otherRole.id != role.id) {
                          final otherAssigned = widget.appState.getMappedCharacterForRole(
                            widget.story.id,
                            otherRole.id,
                          );
                          if (otherAssigned != null && otherAssigned.id == char.id) {
                            widget.appState.clearRoleMapping(widget.story.id, otherRole.id);
                          }
                        }
                      }

                      if (role.storyRoleType == StoryRoleType.mainCharacter) {
                        widget.appState.assignHeroCharacter(char);
                      } else if (role.storyRoleType == StoryRoleType.companion) {
                        widget.appState.assignCompanionCharacter(char);
                      }
                      setState(() {});
                      widget.onRolesChanged();
                      widget.onShowToast(
                        'Đã chọn bạn "${char.name}" vào vai "${role.roleName}".',
                      );
                    },
                    child: Container(
                      width: 90,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isAssignedHere
                            ? AppColors.secondaryFixedDim.withValues(alpha: 0.3)
                            : AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isAssignedHere
                              ? AppColors.secondary
                              : (isApproved
                                  ? AppColors.outlineVariant
                                  : const Color(0xFFFCD34D)),
                          width: isAssignedHere ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: char.avatar3dUrl.startsWith('assets/')
                                      ? Image.asset(
                                          char.avatar3dUrl,
                                          fit: BoxFit.contain,
                                        )
                                      : Image.network(
                                          char.avatar3dUrl,
                                          fit: BoxFit.cover,
                                          loadingBuilder: appImageLoadingBuilder,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.cruelty_free_rounded,
                                            size: 28,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                ),
                                if (!isApproved)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.lock_clock_rounded,
                                        color: Colors.amber,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            char.name,
                            style: AppTypography.labelSm(
                              color: isAssignedHere
                                  ? AppColors.secondary
                                  : AppColors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            isAssignedHere
                                ? 'Đang chọn'
                                : (isApproved ? 'Chọn bạn' : 'Chờ duyệt'),
                            style: TextStyle(
                              fontSize: 9.5,
                              color: isAssignedHere
                                  ? AppColors.secondary
                                  : (isApproved
                                      ? AppColors.onSurfaceVariant
                                      : const Color(0xFFB45309)),
                              fontWeight: isAssignedHere
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: StoryPlayerStyles.bottomSheetDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thanh gạt modal
          Center(child: StoryPlayerStyles.sheetDragHandle),
          const SizedBox(height: 14),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.theater_comedy_rounded, size: 22, color: AppColors.secondary),
                  SizedBox(width: 8),
                  Text(
                    'Hóa Thân Nhân Vật Vào Truyện',
                    style: StoryPlayerStyles.sheetTitle,
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Text(
            'Bé có thể chọn người bạn nhỏ đáng yêu để cùng đóng vai trong truyện, hoặc giữ nguyên nhân vật của câu chuyện nhé.',
            style: StoryPlayerStyles.sheetSubtitle,
          ),
          const SizedBox(height: 14),

          Expanded(
            child: Builder(
              builder: (context) {
                final groups = StoryRoleGroup.groupRoles(widget.storyRoles);
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    if (groups.isEmpty)
                      _buildGlobalWholeStoryAssignmentCard()
                    else
                      for (final group in groups) ...[
                        _buildRoleGroupAssignmentItem(group),
                        const SizedBox(height: 14),
                      ],
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 10),
          // Nút hành động phía dưới
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    widget.appState.resetRoleMappingsForStory(widget.story.id);
                    widget.storyMappings.clear();
                    setState(() {});
                    widget.onRolesChanged();
                    widget.onShowToast(
                      'Đã đặt lại nhân vật nguyên bản của câu chuyện.',
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Nhân Vật Gốc Của Truyện',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Đọc Truyện Tiếp',
                    style: TextStyle(fontSize: 12, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

