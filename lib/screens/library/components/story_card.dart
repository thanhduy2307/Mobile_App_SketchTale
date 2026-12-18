import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_loading.dart';
import '../library_styles.dart';

/// 📚 Thẻ hiển thị một câu chuyện trong Thư Viện
class StoryCard extends StatelessWidget {
  final StoryTemplate template;
  final int targetAgeGroup;
  final bool isCompleted;
  final VoidCallback onTap;

  const StoryCard({
    super.key,
    required this.template,
    required this.targetAgeGroup,
    this.isCompleted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: LibraryStyles.storyCardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Ảnh bìa truyện bo góc mềm kèm số trang & trạng thái đã đọc
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: AspectRatio(
                    aspectRatio: 1.25,
                    child: Image.network(
                      template.fullCoverUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: appImageLoadingBuilder,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.surfaceContainer,
                        child: const Icon(
                          Icons.auto_stories_rounded,
                          color: AppColors.primary,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ),

                // Góc trên phải: Dấu tích xanh Đã đọc khi bé hoàn thành truyện
                if (isCompleted)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Đã đọc',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Góc dưới phải: Số trang
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.outline, width: 0.8),
                    ),
                    child: Text(
                      '${template.totalPageNumbers} trang',
                      style: AppTypography.labelSm(color: AppColors.onSurface),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // 2. Tên Truyện (Title) — gọn gàng, không hiện chủ đề & mô tả ngoài thẻ
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  template.title,
                  style: AppTypography.headlineSm(color: AppColors.onSurface)
                      .copyWith(fontWeight: FontWeight.w800, height: 1.25),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // 3. Nút Đọc Ngay Nổi Bật Dành Cho Bé
            Squishy3DButton.primary(
              height: 38,
              depth: 2.5,
              onPressed: onTap,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_stories_rounded,
                    size: 16,
                    color: AppColors.onPrimary,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Đọc Truyện',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onPrimary,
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
