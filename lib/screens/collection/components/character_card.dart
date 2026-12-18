import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_loading.dart';
import '../../../widgets/kid_friendly_alert.dart';
import '../collection_styles.dart';

/// Card hien thi ban nho 3D trong Tu Do cua be
class CharacterCard extends StatelessWidget {
  final KidCharacter character;
  final VoidCallback onPlaySound;
  final VoidCallback onRoleplay;
  final VoidCallback? onRename;
  final VoidCallback? onContinuePreview;

  const CharacterCard({
    super.key,
    required this.character,
    required this.onPlaySound,
    required this.onRoleplay,
    this.onRename,
    this.onContinuePreview,
  });

  @override
  Widget build(BuildContext context) {
    final status = character.status ??
        (character.isParentApproved
            ? CharacterStatus.approved
            : CharacterStatus.pending);
    final isApproved =
        character.isParentApproved || status == CharacterStatus.approved;
    final isPreview = status == CharacterStatus.preview;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isPreview ? onContinuePreview : null,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: CollectionStyles.characterCardDecoration(
          isApproved: isApproved,
          status: status,
        ),
      child: Row(
        children: [
          // Avatar 3D
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: character.avatar3dUrl.startsWith('assets/')
                ? Image.asset(
                    character.avatar3dUrl,
                    width: 90,
                    height: 90,
                    fit: BoxFit.contain,
                  )
                : Image.network(
                    character.avatar3dUrl,
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    loadingBuilder: appImageLoadingBuilder,
                    errorBuilder: (_, _, _) => Container(
                      width: 90,
                      height: 90,
                      color: AppColors.primaryContainer,
                      child: const Icon(
                        Icons.cruelty_free_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 12),

          // Thông tin & Nút Đóng vai truyện
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStatusBadge(status),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        character.name,
                        style: AppTypography.headlineSm(color: AppColors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (onRename != null && !isPreview)
                      GestureDetector(
                        onTap: onRename,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  character.title,
                  style: AppTypography.bodySm(color: AppColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Nút hành động: Đóng vai truyện (Approved) / Tiếp tục (Preview) / Trạng thái khác
                Squishy3DButton(
                  height: 36,
                  depth: 2.5,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  backgroundColor: isApproved
                      ? AppColors.primaryContainer
                      : (isPreview
                            ? const Color(0xFF6366F1)
                            : AppColors.surfaceContainerHigh),
                  bevelColor: isApproved
                      ? const Color(0xFFD97706)
                      : (isPreview
                            ? const Color(0xFF4F46E5)
                            : AppColors.surfaceDim),
                  onPressed: isApproved
                      ? onRoleplay
                      : (isPreview && onContinuePreview != null
                            ? onContinuePreview!
                            : () {
                                final String msg;
                                switch (status) {
                                  case CharacterStatus.preview:
                                    msg =
                                        'Đây là bản xem trước, bé bấm Tiếp tục để gửi Ba Mẹ duyệt nhé!';
                                    break;
                                  case CharacterStatus.pending:
                                    msg =
                                        'Nhân vật đang chờ Ba Mẹ phê duyệt nhé bé!';
                                    break;
                                  case CharacterStatus.rejected:
                                    msg =
                                        'Nhân vật chưa được phê duyệt, bé hãy thử vẽ lại nhé!';
                                    break;
                                  case CharacterStatus.hidden:
                                    msg = 'Nhân vật này đã bị ẩn.';
                                    break;
                                  case CharacterStatus.approved:
                                    msg = '';
                                    break;
                                }
                                if (msg.isNotEmpty) {
                                  KidFriendlyAlert.showToast(
                                    context,
                                    message: msg,
                                    duration: const Duration(seconds: 2),
                                  );
                                }
                              }),
                  child: Center(
                    child: Text(
                      isApproved
                          ? 'Đóng vai truyện'
                          : _getActionButtonLabel(status),
                      style: AppTypography.labelSm(
                        color: (isApproved || isPreview)
                            ? Colors.white
                            : AppColors.onSurfaceVariant,
                      ),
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

  Widget _buildStatusBadge(CharacterStatus? status) {
    final effective = status ?? CharacterStatus.pending;
    final Color bgColor;
    final Color textColor;
    final Color borderColor;
    final String label;

    switch (effective) {
      case CharacterStatus.approved:
        bgColor = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF15803D);
        borderColor = const Color(0xFF86EFAC);
        label = 'Ba Mẹ đã duyệt';
        break;
      case CharacterStatus.pending:
        bgColor = const Color(0xFFFEF3C7);
        textColor = const Color(0xFFB45309);
        borderColor = const Color(0xFFFCD34D);
        label = 'Đang chờ duyệt';
        break;
      case CharacterStatus.preview:
        bgColor = const Color(0xFFE0E7FF);
        textColor = const Color(0xFF4338CA);
        borderColor = const Color(0xFFA5B4FC);
        label = 'Bản xem trước';
        break;
      case CharacterStatus.rejected:
        bgColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFB91C1C);
        borderColor = const Color(0xFFFCA5A5);
        label = 'Chưa được duyệt';
        break;
      case CharacterStatus.hidden:
        bgColor = const Color(0xFFF3F4F6);
        textColor = const Color(0xFF4B5563);
        borderColor = const Color(0xFFD1D5DB);
        label = 'Đã ẩn';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  String _getActionButtonLabel(CharacterStatus? status) {
    final effective = status ?? CharacterStatus.pending;
    switch (effective) {
      case CharacterStatus.approved:
        return 'Đóng vai truyện';
      case CharacterStatus.preview:
        return 'Tiếp tục';
      case CharacterStatus.pending:
        return 'Chờ duyệt';
      case CharacterStatus.rejected:
        return 'Cần vẽ lại';
      case CharacterStatus.hidden:
        return 'Đã ẩn';
    }
  }
}

