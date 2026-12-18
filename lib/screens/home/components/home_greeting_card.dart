import 'package:flutter/material.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../home_styles.dart';

/// Loi chao cua be tren Trang Chu
class HomeGreetingCard extends StatelessWidget {
  final AppState state;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onTimeBadgeTap;

  const HomeGreetingCard({
    super.key,
    required this.state,
    this.onAvatarTap,
    this.onTimeBadgeTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: HomeStyles.greetingCardDecoration,
      child: Row(
        children: [
          GestureDetector(
            onTap: onAvatarTap,
            child: Container(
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
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.child_care_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      )
                    : Image.asset(
                        state.childAvatarAsset,
                        width: 48,
                        height: 48,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.child_care_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Chào ${state.kidName}!',
                  style: AppTypography.headlineSm(color: AppColors.onSurface).copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Cùng bạn nhỏ đọc truyện và vẽ tranh nào!',
                  style: AppTypography.bodySm(color: AppColors.onSurfaceVariant).copyWith(
                    fontSize: 12.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTimeBadgeTap,
            child: Tooltip(
              message: 'Thời gian sử dụng còn lại hôm nay',
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: state.remainingTimeMinutesAllowed <= 5
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(
                    color: state.remainingTimeMinutesAllowed <= 5
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFFFCD34D),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 15,
                      color: state.remainingTimeMinutesAllowed <= 5
                          ? const Color(0xFFDC2626)
                          : const Color(0xFFD97706),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      state.remainingTimeMinutesAllowed > 0
                          ? '${state.remainingTimeMinutesAllowed}p'
                          : 'Hết giờ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: state.remainingTimeMinutesAllowed <= 5
                            ? const Color(0xFFB91C1C)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onAvatarTap != null) ...[
            const SizedBox(width: 8),
            Tooltip(
              message: 'Hồ sơ của bé',
              child: Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                elevation: 2,
                shadowColor: const Color(0x40D97706),
                child: InkWell(
                  onTap: onAvatarTap,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryBevel,
                        width: 1.5,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.person_rounded,
                        size: 21,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

