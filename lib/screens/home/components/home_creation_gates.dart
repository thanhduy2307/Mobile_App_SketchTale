import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../home_styles.dart';

/// Cong vao Khong Gian Sang Tao va Thu Vien Truyen
class HomeCreationGates extends StatelessWidget {
  final bool isTablet;
  final VoidCallback onOpenDrawing;
  final VoidCallback onOpenLibrary;

  const HomeCreationGates({
    super.key,
    required this.isTablet,
    required this.onOpenDrawing,
    required this.onOpenLibrary,
  });

  Widget _buildDrawGateCard() {
    final imageSize = isTablet ? 124.0 : 100.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onOpenDrawing,
        child: Container(
          constraints: BoxConstraints(
            minHeight: isTablet ? 220 : 180,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? 16 : 14,
            vertical: isTablet ? 18 : 16,
          ),
          decoration: HomeStyles.drawGateCardDecoration,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: imageSize,
                height: imageSize,
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFFDE68A), width: 2.0),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18F59E0B),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/rabbit.webp',
                    width: imageSize,
                    height: imageSize,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.palette_rounded,
                      color: AppColors.primary,
                      size: 50,
                    ),
                  ),
                ),
              ),
              SizedBox(width: isTablet ? 16 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(
                          color: const Color(0xFFFCD34D),
                          width: 1.2,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.brush_rounded,
                              size: 13,
                              color: Color(0xFF946000),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'HOẠT ĐỘNG CHÍNH',
                              style: AppTypography.labelSm(
                                color: const Color(0xFF946000),
                              ).copyWith(
                                fontSize: isTablet ? 11.5 : 11.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: isTablet ? 8 : 6),
                    Text(
                      'Bé Vẽ Tranh & Hóa Thân',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headlineMd(
                        color: AppColors.onSurface,
                      ).copyWith(
                        fontWeight: FontWeight.w900,
                        fontSize: isTablet ? 20 : 18,
                      ),
                    ),
                    SizedBox(height: isTablet ? 6 : 4),
                    Text(
                      'Biến nét vẽ thành nhân vật và bước vào thế giới truyện tranh kỳ diệu',
                      style: AppTypography.bodySm(
                        color: AppColors.onSurfaceVariant,
                      ).copyWith(
                        fontSize: isTablet ? 13.5 : 12.0,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isTablet ? 14 : 10),
                    SizedBox(
                      width: double.infinity,
                      child: Squishy3DButton.primary(
                        onPressed: onOpenDrawing,
                        height: isTablet ? 48 : 44,
                        depth: 4.0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.palette_rounded,
                                size: 18,
                                color: AppColors.onPrimary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'VẼ TRANH NGAY',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: isTablet ? 14.5 : 13.5,
                                  color: AppColors.onPrimary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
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
      ),
    );
  }

  Widget _buildStoryGateCard() {
    final imageSize = isTablet ? 124.0 : 100.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onOpenLibrary,
        child: Container(
          constraints: BoxConstraints(
            minHeight: isTablet ? 220 : 180,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? 16 : 14,
            vertical: isTablet ? 18 : 16,
          ),
          decoration: HomeStyles.storyGateCardDecoration,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: imageSize,
                height: imageSize,
                decoration: BoxDecoration(
                  color: AppColors.secondaryFixed,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFBAE6FD), width: 2.0),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x180288D1),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/bobby-chinh-dien.webp',
                    width: imageSize,
                    height: imageSize,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.secondary,
                      size: 50,
                    ),
                  ),
                ),
              ),
              SizedBox(width: isTablet ? 16 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(
                          color: const Color(0xFF7DD3FC),
                          width: 1.2,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_stories_rounded,
                              size: 13,
                              color: Color(0xFF0288D1),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'KHO TRUYỆN CỔ TÍCH',
                              style: AppTypography.labelSm(
                                color: const Color(0xFF0288D1),
                              ).copyWith(
                                fontSize: isTablet ? 11.5 : 11.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: isTablet ? 8 : 6),
                    Text(
                      'Mở Một Câu Chuyện',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headlineMd(
                        color: AppColors.onSurface,
                      ).copyWith(
                        fontWeight: FontWeight.w900,
                        fontSize: isTablet ? 20 : 18,
                      ),
                    ),
                    SizedBox(height: isTablet ? 6 : 4),
                    Text(
                      'Khám phá thế giới cổ tích kỳ diệu cùng giọng đọc ấm áp và truyền cảm',
                      style: AppTypography.bodySm(
                        color: AppColors.onSurfaceVariant,
                      ).copyWith(
                        fontSize: isTablet ? 13.5 : 12.0,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isTablet ? 14 : 10),
                    SizedBox(
                      width: double.infinity,
                      child: Squishy3DButton.cyan(
                        onPressed: onOpenLibrary,
                        height: isTablet ? 48 : 44,
                        depth: 4.0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.menu_book_rounded,
                                size: 18,
                                color: AppColors.onSurface,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'MỞ THƯ VIỆN',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: isTablet ? 14.5 : 13.5,
                                  color: AppColors.onSurface,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Không Gian Sáng Tạo',
          style: AppTypography.headlineLg(color: AppColors.onSurface).copyWith(
            fontWeight: FontWeight.w900,
            fontSize: isTablet ? 23 : 20,
          ),
        ),
        SizedBox(height: isTablet ? 10 : 8),
        if (isTablet)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildDrawGateCard()),
                const SizedBox(width: 18),
                Expanded(child: _buildStoryGateCard()),
              ],
            ),
          )
        else
          Column(
            children: [
              _buildDrawGateCard(),
              const SizedBox(height: 14),
              _buildStoryGateCard(),
            ],
          ),
      ],
    );
  }
}

