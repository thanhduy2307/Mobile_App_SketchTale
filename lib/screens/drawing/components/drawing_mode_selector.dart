import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

/// Header gọn 1 hàng ngang & Bộ chuyển chế độ vẽ (Vẽ tay vs Tải ảnh lên)
class DrawingModeSelector extends StatelessWidget {
  final String kidName;
  final String? avatarAsset;
  final int activeDrawMode;
  final int parentCredits;
  final int remainingLimit;
  final ValueChanged<int> onModeChanged;
  final VoidCallback onCameraTap;
  final VoidCallback? onBack;

  const DrawingModeSelector({
    super.key,
    required this.kidName,
    this.avatarAsset,
    required this.activeDrawMode,
    required this.parentCredits,
    required this.remainingLimit,
    required this.onModeChanged,
    required this.onCameraTap,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 650;

    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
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
          Expanded(
            child: Row(
              children: [
                if (onBack != null) ...[
                  Tooltip(
                    message: 'Quay về',
                    child: Material(
                      color: AppColors.surfaceContainerLow,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: onBack,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.outline,
                              width: 1.2,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (!isMobile) ...[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFCD34D),
                        width: 1.8,
                      ),
                    ),
                    child: ClipOval(
                      child: (avatarAsset != null && avatarAsset!.startsWith('http'))
                          ? Image.network(
                              avatarAsset!,
                              width: 42,
                              height: 42,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.child_care_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            )
                          : Image.asset(
                              (avatarAsset != null && avatarAsset!.isNotEmpty)
                                  ? avatarAsset!
                                  : 'assets/images/rabbit.webp',
                              width: 42,
                              height: 42,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.palette_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      kidName.trim().isNotEmpty ? kidName.trim() : 'Bé Yêu',
                      style: AppTypography.headlineSm(
                        color: AppColors.onSurface,
                      ).copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFFCD34D),
                        width: 1.0,
                      ),
                    ),
                    child: Text(
                      isMobile
                          ? 'Còn $remainingLimit lượt'
                          : 'Còn $remainingLimit lượt tạo hôm nay',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Bộ chuyển chế độ (Vẽ tay vs Tải ảnh lên)
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(
                color: AppColors.outline,
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => onModeChanged(0),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: activeDrawMode == 0
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Text(
                      'Vẽ tay',
                      style: AppTypography.labelSm(
                        color: activeDrawMode == 0
                            ? AppColors.onPrimary
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    onModeChanged(1);
                    onCameraTap();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: activeDrawMode == 1
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_upload_outlined,
                          size: 15,
                          color: activeDrawMode == 1
                              ? AppColors.onPrimary
                              : AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Tải ảnh lên',
                          style: AppTypography.labelSm(
                            color: activeDrawMode == 1
                                ? AppColors.onPrimary
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
