import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Cụm nút chuyển trang ghim ở đáy cột phải (chiếm ~16% chiều cao cột phải).
/// Đặt 2 nút bấm lớn ngang hàng nhau: nút "← Trước" (bên trái)
/// và nút nổi bật màu cam vàng "Trang Tiếp →" (bên phải).
class StoryPlayerBottomBar extends StatelessWidget {
  final int currentPageIndex;
  final int totalPages;
  final bool isPlayingAudio;
  final VoidCallback? onToggleAudio;
  final VoidCallback onPrevPage;
  final VoidCallback onNextPage;
  final VoidCallback? onFinishStory;
  final ValueChanged<int>? onPageSelect;

  const StoryPlayerBottomBar({
    super.key,
    required this.currentPageIndex,
    required this.totalPages,
    this.isPlayingAudio = false,
    this.onToggleAudio,
    required this.onPrevPage,
    required this.onNextPage,
    this.onFinishStory,
    this.onPageSelect,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasPrev = currentPageIndex > 0;
    final bool hasNext = currentPageIndex < totalPages - 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double btnHeight = constraints.maxHeight.isFinite
            ? (constraints.maxHeight - 8).clamp(48.0, 68.0)
            : 58.0;

        return Center(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Nút "← Trước" (bên trái)
              Expanded(
                child: Squishy3DButton(
                  onPressed: hasPrev ? onPrevPage : null,
                  height: btnHeight,
                  depth: hasPrev ? 4.0 : 1.0,
                  backgroundColor: hasPrev
                      ? const Color(0xFFE0F2FE)
                      : Colors.white.withValues(alpha: 0.75),
                  bevelColor: hasPrev
                      ? const Color(0xFFBAE6FD)
                      : const Color(0xFFE2E8F0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.arrow_back_rounded,
                        color: hasPrev
                            ? const Color(0xFF0284C7)
                            : AppColors.onSurfaceVariant.withValues(alpha: 0.4),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Trước',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: hasPrev
                                ? const Color(0xFF0284C7)
                                : AppColors.onSurfaceVariant.withValues(alpha: 0.4),
                            letterSpacing: 0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // 2. Nút nổi bật màu cam vàng "Trang Tiếp →" (bên phải)
              Expanded(
                child: Squishy3DButton(
                  onPressed: hasNext ? onNextPage : onFinishStory,
                  height: btnHeight,
                  depth: 4.5,
                  backgroundColor: hasNext
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF10B981),
                  bevelColor: hasNext
                      ? const Color(0xFFD97706)
                      : const Color(0xFF059669),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          hasNext ? 'Trang Tiếp' : 'Đọc Xong',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        hasNext
                            ? Icons.arrow_forward_rounded
                            : Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
