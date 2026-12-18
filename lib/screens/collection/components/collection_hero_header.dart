import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_loading.dart';
import '../collection_styles.dart';

/// 🌟 Header thông tin hồ sơ của bé (Avatar, Sao, Streak, Credits, Lượt tạo)
class CollectionHeroHeader extends StatelessWidget {
  final ChildProfile profile;
  final AppState state;
  final bool isRefreshing;
  final Future<void> Function() onRefresh;

  const CollectionHeroHeader({
    super.key,
    required this.profile,
    required this.state,
    required this.isRefreshing,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: CollectionStyles.heroHeaderDecoration,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryFixed,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFCD34D), width: 1.8),
            ),
            child: ClipOval(
              child: state.childAvatarAsset.startsWith('http')
                  ? Image.network(
                      state.childAvatarAsset,
                      width: 48,
                      height: 48,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.account_circle_rounded,
                          size: 28,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    )
                  : Image.asset(
                      state.childAvatarAsset,
                      width: 48,
                      height: 48,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.account_circle_rounded,
                          size: 28,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),

          // Name, Level & Stats
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        profile.nickName,
                        style: AppTypography.headlineSm(color: AppColors.onSurface)
                            .copyWith(fontWeight: FontWeight.w900, fontSize: 17),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Không gian sáng tạo và khám phá truyện kỳ diệu',
                        style: AppTypography.bodySm(
                          color: AppColors.onSurfaceVariant,
                        ).copyWith(fontSize: 12.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: isRefreshing ? null : onRefresh,
                  icon: isRefreshing
                      ? const AppLoadingLogo(size: 22)
                      : const Icon(
                          Icons.sync_rounded,
                          color: AppColors.secondary,
                          size: 22,
                        ),
                  tooltip: 'Đồng bộ từ Ba Mẹ',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

