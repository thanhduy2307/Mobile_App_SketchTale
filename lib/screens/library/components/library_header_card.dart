import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../library_styles.dart';

/// 📚 Header Card hiển thị tiêu đề thư viện và số lượng câu chuyện
class LibraryHeaderCard extends StatelessWidget {
  final String? avatarAsset;
  final int totalStories;
  final Future<void> Function() onRefresh;

  const LibraryHeaderCard({
    super.key,
    this.avatarAsset,
    required this.totalStories,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = avatarAsset ?? 'assets/images/child-avatars/child-01.png';

    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: LibraryStyles.headerCardDecoration,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFCD34D),
                      width: 1.8,
                    ),
                  ),
                  child: ClipOval(
                    child: avatar.startsWith('http')
                        ? Image.network(
                            avatar,
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.menu_book_rounded,
                              color: AppColors.primary,
                              size: 26,
                            ),
                          )
                        : Image.asset(
                            avatar,
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.menu_book_rounded,
                              color: AppColors.primary,
                              size: 26,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Kho Truyện Của Bé',
                    style: AppTypography.headlineSm(
                      color: AppColors.onSurface,
                    ).copyWith(fontWeight: FontWeight.w900, fontSize: 18),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRefresh,
            icon: const Icon(
              Icons.sync_rounded,
              color: AppColors.secondary,
              size: 22,
            ),
            tooltip: 'Tải lại thư viện',
          ),
        ],
      ),
    );
  }
}

