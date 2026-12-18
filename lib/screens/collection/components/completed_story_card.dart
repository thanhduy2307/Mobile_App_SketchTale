import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_loading.dart';

/// 📖 Thẻ truyện bé đã hoàn thành
class CompletedStoryCard extends StatelessWidget {
  final String title;
  final String artist;
  final String imageUrl;
  final VoidCallback onReplay;

  const CompletedStoryCard({
    super.key,
    required this.title,
    required this.artist,
    required this.imageUrl,
    required this.onReplay,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onReplay,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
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
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    imageUrl,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    loadingBuilder: appImageLoadingBuilder,
                    errorBuilder: (_, _, _) => Container(
                      width: 72,
                      height: 72,
                      color: AppColors.primaryContainer,
                    ),
                  ),
                ),
                Positioned(
                  right: -5,
                  top: -5,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF16A34A),
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: Color(0xFF16A34A),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Hoàn thành 100%',
                        style: AppTypography.labelSm(
                          color: const Color(0xFF15803D),
                        ).copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: AppTypography.headlineSm(color: AppColors.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Tranh vẽ bởi: $artist',
                    style: AppTypography.bodySm(color: AppColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            ChunkyIconButton(
              size: 38,
              borderDepth: 2,
              backgroundColor: AppColors.surfaceContainerHigh,
              borderColor: AppColors.outlineVariant,
              icon: const Icon(
                Icons.quiz_outlined,
                size: 19,
                color: AppColors.onSurface,
              ),
              onPressed: onReplay,
            ),
          ],
        ),
      ),
    );
  }
}

