import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/character_cutout_image.dart';
import '../role_assignment_styles.dart';

/// Thẻ vị trí vai diễn trong truyện (đã tinh giản các nội dung kỹ thuật thừa, thân thiện với bé)
class RoleSlotCard extends StatelessWidget {
  final String title;
  final String description;
  final KidCharacter? assignedCharacter;
  final StoryRoleTemplate? roleTemplate;
  final bool isTarget;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final VoidCallback onResetDefault;

  const RoleSlotCard({
    super.key,
    required this.title,
    required this.description,
    required this.assignedCharacter,
    required this.roleTemplate,
    required this.isTarget,
    required this.onTap,
    required this.onClear,
    required this.onResetDefault,
  });

  Widget _buildDefaultPlaceholder() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.secondaryFixed,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(
        Icons.theater_comedy_rounded,
        color: AppColors.onSecondaryFixed,
        size: 28,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasChar = assignedCharacter != null;
    final cleanRoleName = roleTemplate?.baseRoleName.isNotEmpty == true
        ? roleTemplate!.baseRoleName
        : 'Nhân vật';

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: RoleAssignmentStyles.roleSlotDecoration(
          isTarget: isTarget,
          hasCharacter: hasChar,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Header: Huy hiệu Vai diễn & Nút đặt lại nhân vật gốc
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isTarget
                            ? AppColors.primary
                            : AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        title,
                        style: AppTypography.labelSm(
                          color: isTarget
                              ? Colors.white
                              : AppColors.onSurfaceVariant,
                        ).copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    if (isTarget) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Text(
                          'ĐANG CHỌN',
                          style: AppTypography.labelSm(
                            color: const Color(0xFFB45309),
                          ).copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (hasChar)
                  TextButton.icon(
                    onPressed: onResetDefault,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 15,
                      color: AppColors.secondary,
                    ),
                    label: Text(
                      'Nhân vật gốc',
                      style: AppTypography.labelSm(
                        color: AppColors.secondary,
                      ).copyWith(fontSize: 11.5),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // 2. Nội dung nhân vật trong vai diễn
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: hasChar
                    ? const Color(0xFFFFFBEB)
                    : AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: hasChar
                      ? const Color(0xFFFCD34D)
                      : (isTarget
                          ? AppColors.primary.withValues(alpha: 0.5)
                          : AppColors.outlineVariant),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: hasChar
                        ? CharacterCutoutImage(
                            imageUrl: assignedCharacter!.avatar3dUrl,
                            width: 64,
                            height: 64,
                            fit: BoxFit.contain,
                            errorFallbackBuilder: _buildDefaultPlaceholder,
                          )
                        : ((roleTemplate != null &&
                                roleTemplate!.fullDefaultAssetUrl.isNotEmpty)
                            ? CharacterCutoutImage(
                                imageUrl: roleTemplate!.fullDefaultAssetUrl,
                                width: 64,
                                height: 64,
                                fit: BoxFit.contain,
                                errorFallbackBuilder: _buildDefaultPlaceholder,
                              )
                            : _buildDefaultPlaceholder()),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                hasChar
                                    ? assignedCharacter!.name
                                    : cleanRoleName,
                                style: AppTypography.headlineSm(
                                  color: AppColors.onSurface,
                                ).copyWith(fontWeight: FontWeight.w900),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: hasChar
                                    ? const Color(0xFFFEF3C7)
                                    : AppColors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Text(
                                hasChar ? 'Tranh của bé' : 'Nhân vật gốc',
                                style: AppTypography.labelSm(
                                  color: hasChar
                                      ? const Color(0xFFB45309)
                                      : AppColors.onSurfaceVariant,
                                ).copyWith(fontSize: 10.5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (roleTemplate != null &&
                            roleTemplate!.traitBadges.isNotEmpty) ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: roleTemplate!.traitBadges
                                .map(
                                  (trait) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0F2FE),
                                      borderRadius: BorderRadius.circular(9999),
                                    ),
                                    child: Text(
                                      trait,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0369A1),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          hasChar
                              ? 'Đồng hành xuyên suốt toàn bộ truyện'
                              : (isTarget
                                  ? 'Chạm bạn nhỏ bên dưới để đóng vai này'
                                  : 'Chạm vào thẻ này nếu muốn đổi nhân vật'),
                          style: AppTypography.bodySm(
                            color: hasChar
                                ? const Color(0xFF92400E)
                                : (isTarget
                                    ? AppColors.primary
                                    : AppColors.onSurfaceVariant),
                          ).copyWith(
                            fontSize: 12.5,
                            fontWeight:
                                hasChar ? FontWeight.w700 : FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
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
}
