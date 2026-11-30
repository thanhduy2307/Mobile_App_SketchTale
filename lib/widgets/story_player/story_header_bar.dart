import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Top Action Bar for Story Player: Back, Title, Progress Dots, Bilingual Switch, Report
class StoryHeaderBar extends StatelessWidget {
  final String title;
  final int currentPageIndex;
  final int totalPages;
  final ValueChanged<int> onPageDotTap;
  final bool showEnglish;
  final VoidCallback onToggleEnglish;
  final VoidCallback onReportTap;
  final VoidCallback onBackPressed;
  final bool showAnimationStudio;
  final VoidCallback? onToggleAnimationStudio;
  final VoidCallback? onRolesTap;
  final bool showRolesButton;
  final bool showLanguageSwitch;

  const StoryHeaderBar({
    super.key,
    required this.title,
    required this.currentPageIndex,
    required this.totalPages,
    required this.onPageDotTap,
    required this.showEnglish,
    required this.onToggleEnglish,
    required this.onReportTap,
    required this.onBackPressed,
    this.showAnimationStudio = false,
    this.onToggleAnimationStudio,
    this.onRolesTap,
    this.showRolesButton = false,
    this.showLanguageSwitch = false,
  });

  @override
  Widget build(BuildContext context) {
    final int safeTotal = totalPages > 0 ? totalPages : 1;

    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
          // 1. Bên trái: Nút "< Thư viện"
          GestureDetector(
            onTap: onBackPressed,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: AppColors.outline, width: 1.2),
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
                    'Thư viện',
                    style: AppTypography.labelMd(color: AppColors.secondary)
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),

          // 2. Ở giữa: Tên truyện ("Thỏ và rùa") và thanh tiến độ trang dạng chấm tròn ("1/5")
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: AppTypography.headlineSm(color: AppColors.onSurface)
                        .copyWith(fontSize: 17, fontWeight: FontWeight.w900),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < safeTotal; i++)
                        GestureDetector(
                          onTap: () => onPageDotTap(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: (i == currentPageIndex) ? 16 : 7,
                            height: 6,
                            decoration: BoxDecoration(
                              color: (i < currentPageIndex)
                                  ? AppColors.secondary
                                  : (i == currentPageIndex)
                                      ? AppColors.primaryContainer
                                      : AppColors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      Text(
                        '${currentPageIndex + 1}/$safeTotal',
                        style: AppTypography.labelSm(
                          color: AppColors.onSurfaceVariant,
                        ).copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 3. Bên phải: Nút "Nhân vật"
          if (showRolesButton && onRolesTap != null)
            GestureDetector(
              onTap: onRolesTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(color: const Color(0xFFFCD34D), width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      offset: Offset(0, 2),
                      blurRadius: 0,
                    ),
                  ],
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
                      'Nhân vật',
                      style: AppTypography.labelMd(
                        color: const Color(0xFF92400E),
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            )
          else
            const SizedBox(width: 96),
        ],
      ),
    );
  }
}
