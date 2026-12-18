import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/story_service.dart';
import '../../state/app_state.dart';
import '../../widgets/kid_friendly_alert.dart';
import '../story_player/story_player_screen.dart';
import 'dialogs/role_unapproved_warning_dialog.dart';

/// Controller Quản Lý Phân Vai Nhân Vật Trong Truyện (RoleAssignmentController)
/// Tự động gom nhóm các vai diễn cùng tên qua các trang (ví dụ: Thỏ 1, Thỏ 2, Thỏ 3 -> Thỏ)
/// để bé chỉ cần gán 1 lần là nhân vật xuất hiện xuyên suốt toàn bộ các trang của cuốn truyện.
class RoleAssignmentController extends ChangeNotifier {
  int targetSlotIndex = 0;
  List<StoryRoleTemplate> storyRoles = [];
  List<StoryRoleGroup> roleGroups = [];
  bool isLoadingRoles = false;

  int get targetSlot => targetSlotIndex + 1;

  void setTargetSlot(int index) {
    final maxIndex = roleGroups.isNotEmpty ? roleGroups.length - 1 : 0;
    final clamped = index.clamp(0, maxIndex);
    if (targetSlotIndex == clamped) return;
    targetSlotIndex = clamped;
    notifyListeners();
  }

  Future<void> loadStoryRoles({
    required String storyId,
    String? token,
    String? storyTitle,
  }) async {
    isLoadingRoles = true;
    notifyListeners();
    try {
      final roles = await StoryService.fetchStoryRoles(
        storyId,
        token: token,
        storyTitle: storyTitle,
      );
      if (roles.isNotEmpty) {
        storyRoles = roles;
      } else {
        storyRoles = StoryService.getDefaultRolesForStory(
          storyId,
          storyTitle: storyTitle,
        );
      }
    } catch (e) {
      debugPrint('[RoleAssignmentController] Error loading roles: $e');
      storyRoles = StoryService.getDefaultRolesForStory(
        storyId,
        storyTitle: storyTitle,
      );
    } finally {
      roleGroups = StoryRoleGroup.groupRoles(storyRoles);
      isLoadingRoles = false;
      if (roleGroups.isNotEmpty && targetSlotIndex >= roleGroups.length) {
        targetSlotIndex = 0;
      }
      notifyListeners();
    }
  }

  /// Trả về bạn nhỏ đang được gán cho nhóm vai diễn này
  KidCharacter? getAssignedCharacterForGroup(
    AppState state,
    StoryRoleGroup group,
    int index,
  ) {
    final byBase = state.getMappedCharacterForBaseRoleName(
      state.currentStory.id,
      group.baseName,
    );
    if (byBase != null && byBase.isParentApproved) return byBase;

    for (final role in group.roles) {
      final mapped = state.getMappedCharacterForRole(
        state.currentStory.id,
        role.id,
      );
      if (mapped != null && mapped.isParentApproved) return mapped;
    }
    return null;
  }

  /// Trả về bạn nhỏ được gán cho vai diễn đơn lẻ (tương thích ngược)
  KidCharacter? getAssignedCharacterForRole(
    AppState state,
    StoryRoleTemplate role,
    int index,
  ) {
    if (index < roleGroups.length) {
      return getAssignedCharacterForGroup(state, roleGroups[index], index);
    }
    final mapped = state.getMappedCharacterForRole(
      state.currentStory.id,
      role.id,
    );
    if (mapped != null && mapped.isParentApproved) return mapped;
    return null;
  }

  /// Kiểm tra bạn nhỏ này có đang đóng nhóm vai nào trong truyện này không
  StoryRoleTemplate? getAssignedRoleForCharacter(
    AppState state,
    String characterId,
  ) {
    for (var i = 0; i < roleGroups.length; i++) {
      final group = roleGroups[i];
      final assigned = getAssignedCharacterForGroup(state, group, i);
      if (assigned != null && assigned.id == characterId) {
        return group.primaryRole;
      }
    }
    return null;
  }

  /// Gán bạn nhỏ vào nhóm vai đang chọn (áp dụng xuyên suốt tất cả các trang có nhân vật đó)
  Future<void> assignCharacterToTargetSlot({
    required BuildContext context,
    required AppState state,
    required KidCharacter character,
  }) async {
    if (!character.isParentApproved) {
      RoleUnapprovedWarningDialog.show(context, character.name);
      return;
    }

    if (roleGroups.isEmpty) {
      final res = await state.assignCharacterToEntireStory(
        storyId: state.currentStory.id,
        characterId: character.id,
        roles: storyRoles,
      );
      if (res.isValidationRejected && context.mounted) {
        KidFriendlyAlert.showToast(
          context,
          message:
              res.errorMessage ??
              'Bạn nhỏ này chưa phù hợp với vai diễn này, bé chọn bạn khác nhé!',
        );
      }
      notifyListeners();
      return;
    }

    final effectiveIndex = targetSlotIndex.clamp(0, roleGroups.length - 1);
    final targetGroup = roleGroups[effectiveIndex];

    // 1. Xác thực vai chính của nhóm với Backend trước (Category / CanFly / CanSwim / Approved)
    // để nếu không khớp thì KHÔNG gỡ các vai khác và thông báo thân thiện ngay cho bé
    if (targetGroup.roles.isNotEmpty) {
      final primaryCheck = await state.assignCharacterRoleValidated(
        storyId: state.currentStory.id,
        storyRoleTemplateId: targetGroup.roles.first.id,
        characterId: character.id,
        roleName: targetGroup.baseName,
      );
      if (primaryCheck.isValidationRejected) {
        if (context.mounted) {
          KidFriendlyAlert.showToast(
            context,
            message:
                primaryCheck.errorMessage ??
                'Bạn nhỏ này chưa phù hợp với vai "${targetGroup.baseName}", bé chọn bạn khác nhé!',
          );
        }
        return;
      }
    }

    // 2. Nếu bạn nhỏ này đang được gán ở một nhóm vai khác (ví dụ đang ở vai Rùa mà chuyển sang đóng vai Thỏ),
    // gỡ bạn nhỏ khỏi nhóm vai cũ để 2 nhân vật khác nhau trong truyện không bị trùng cùng 1 hình
    for (var i = 0; i < roleGroups.length; i++) {
      if (i != effectiveIndex) {
        final otherGroup = roleGroups[i];
        final otherAssigned = getAssignedCharacterForGroup(state, otherGroup, i);
        if (otherAssigned != null && otherAssigned.id == character.id) {
          for (final r in otherGroup.roles) {
            state.clearRoleMapping(
              state.currentStory.id,
              r.id,
              roleName: otherGroup.baseName,
            );
          }
          if (i == 0) state.assignHeroCharacter(null);
          if (i == 1) state.assignCompanionCharacter(null);
        }
      }
    }

    // 3. Gán bạn nhỏ cho các roleId còn lại thuộc cùng nhóm vai (ví dụ Thỏ 2, Thỏ 3, Thỏ 4, Thỏ 5)
    // để nhân vật xuất hiện xuyên suốt ở tất cả các trang của cuốn truyện!
    for (var idx = 1; idx < targetGroup.roles.length; idx++) {
      final role = targetGroup.roles[idx];
      await state.assignCharacterRoleValidated(
        storyId: state.currentStory.id,
        storyRoleTemplateId: role.id,
        characterId: character.id,
        roleName: targetGroup.baseName,
      );
    }

    if (effectiveIndex == 0) {
      state.assignHeroCharacter(character);
    } else if (effectiveIndex == 1) {
      state.assignCompanionCharacter(character);
    }

    notifyListeners();
  }

  /// Trả nhóm vai diễn về nhân vật gốc của truyện
  void resetGroupToDefault({
    required AppState state,
    required StoryRoleGroup group,
    required int index,
  }) {
    for (final role in group.roles) {
      state.clearRoleMapping(
        state.currentStory.id,
        role.id,
        roleName: group.baseName,
      );
    }
    if (index == 0) {
      state.assignHeroCharacter(null);
    } else if (index == 1) {
      state.assignCompanionCharacter(null);
    }
    notifyListeners();
  }

  /// Trả vai diễn về mặc định (tương thích ngược)
  void resetRoleToDefault({
    required AppState state,
    required StoryRoleTemplate role,
    required int index,
  }) {
    if (index < roleGroups.length) {
      resetGroupToDefault(
        state: state,
        group: roleGroups[index],
        index: index,
      );
      return;
    }
    state.clearRoleMapping(
      state.currentStory.id,
      role.id,
      roleName: role.baseRoleName,
    );
    notifyListeners();
  }

  void startStory(BuildContext context, AppState state) {
    for (var i = 0; i < roleGroups.length; i++) {
      final group = roleGroups[i];
      final assigned = getAssignedCharacterForGroup(state, group, i);
      if (assigned != null && !assigned.isParentApproved) {
        RoleUnapprovedWarningDialog.show(context, assigned.name);
        return;
      }
    }

    // Truyền đầy đủ danh sách storyRoles đã nạp vào StoryPlayerScreen để hiển thị đúng vai ngay từ frame đầu tiên
    final storyWithRoles = storyRoles.isNotEmpty
        ? state.currentStory.copyWith(roles: storyRoles)
        : state.currentStory;
    state.currentStory = storyWithRoles;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StoryPlayerScreen(
          appState: state,
          story: storyWithRoles,
        ),
      ),
    );
  }
}
