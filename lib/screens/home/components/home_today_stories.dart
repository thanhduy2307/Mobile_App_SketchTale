import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/responsive.dart';
import '../../../widgets/app_loading.dart';
import '../home_styles.dart';

/// Muc Truyen Doc Hom Nay (Thiet ke nho gon, vua van tam mat)
class HomeTodayStories extends StatelessWidget {
  final String? childAgeGroupLabel;
  final Story story1;
  final Story story2;
  final bool isStory1Completed;
  final bool isStory2Completed;
  final ValueChanged<Story> onStorySelected;
  final VoidCallback onOpenLibrary;

  const HomeTodayStories({
    super.key,
    this.childAgeGroupLabel,
    required this.story1,
    required this.story2,
    this.isStory1Completed = false,
    this.isStory2Completed = false,
    required this.onStorySelected,
    required this.onOpenLibrary,
  });

  Widget _buildTodayStoryBar({
    required BuildContext context,
    required Story story,
    required bool isCompleted,
    required bool isTablet,
  }) {
    final thumbSize = isTablet ? 76.0 : 58.0;

    final rawDesc = story.subtitle.trim();
    final cleanDesc = (rawDesc.isNotEmpty &&
            rawDesc.toLowerCase() != 'string' &&
            rawDesc.toLowerCase() != 'null')
        ? rawDesc
        : '';
    final displayDesc = cleanDesc.isNotEmpty
        ? cleanDesc
        : 'Cùng khám phá câu chuyện "${story.title}" thật kỳ diệu nhé!';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onStorySelected(story),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? 18 : 12,
            vertical: isTablet ? 16 : 12,
          ),
          decoration: HomeStyles.drawGateCardDecoration.copyWith(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Ảnh bìa gọn bên trái
              Container(
                width: thumbSize,
                height: thumbSize,
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFDE68A), width: 1.8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x16F59E0B),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    story.coverUrl,
                    width: thumbSize,
                    height: thumbSize,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    loadingBuilder: appImageLoadingBuilder,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.surfaceContainer,
                      child: const Icon(
                        Icons.auto_stories_rounded,
                        size: 28,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: isTablet ? 14 : 10),

              // 2. Tên truyện + badge + mô tả ngắn gọn ở giữa
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            story.title,
                            style: AppTypography.headlineMd(
                              color: AppColors.onSurface,
                            ).copyWith(
                              fontSize: isTablet ? 19.0 : 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(
                              color: isCompleted
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFFFCD34D),
                              width: 1.1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isCompleted
                                    ? Icons.check_circle_rounded
                                    : Icons.auto_stories_rounded,
                                size: 12,
                                color: isCompleted
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF946000),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isCompleted ? 'ĐÃ ĐỌC' : 'GỢI Ý HÔM NAY',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: isCompleted
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFF946000),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      displayDesc,
                      style: AppTypography.bodySm(
                        color: AppColors.onSurfaceVariant,
                      ).copyWith(
                        fontSize: isTablet ? 14.0 : 12.5,
                        height: 1.35,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: isTablet ? 14 : 10),

              // 3. Nút Đọc Truyện Ngay gọn bên phải
              Squishy3DButton(
                onPressed: () => onStorySelected(story),
                height: isTablet ? 46 : 40,
                depth: 3.5,
                backgroundColor: AppColors.primary,
                bevelColor: AppColors.primaryBevel,
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 20 : 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.play_arrow_rounded,
                      size: 19,
                      color: AppColors.onPrimary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isTablet ? 'ĐỌC TRUYỆN NGAY' : 'ĐỌC NGAY',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: isTablet ? 13.5 : 12.0,
                        color: AppColors.onPrimary,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Gợi Ý Truyện Hôm Nay',
              style: AppTypography.headlineLg(color: AppColors.onSurface).copyWith(
                fontWeight: FontWeight.w900,
                fontSize: isTablet ? 21 : 18,
              ),
            ),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              elevation: 1,
              shadowColor: const Color(0x180284C7),
              child: InkWell(
                onTap: onOpenLibrary,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF7DD3FC),
                      width: 1.4,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Xem tất cả',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: Color(0xFF0369A1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildTodayStoryBar(
          context: context,
          story: story1,
          isCompleted: isStory1Completed || story1.isCompleted,
          isTablet: isTablet,
        ),
      ],
    );
  }
}

