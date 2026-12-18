import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_loading.dart';
import '../library_styles.dart';

/// 📖 BottomSheet Thần Tiên: Cho bé chọn cách đọc truyện (Phương án 2)
/// Thay thế hoàn toàn thuật ngữ kỹ thuật "Mẫu Tác Giả CM" và "Gán nhân vật"
/// bằng 2 Thẻ Phiêu Lưu trực quan, sinh động dành riêng cho trẻ em.
class StoryOptionsSheet extends StatelessWidget {
  final StoryTemplate template;
  final VoidCallback onReadStory;
  final VoidCallback onAssignRoles;
  final KidCharacter? heroCharacter;
  final bool hasCharacters;

  const StoryOptionsSheet({
    super.key,
    required this.template,
    required this.onReadStory,
    required this.onAssignRoles,
    this.heroCharacter,
    this.hasCharacters = false,
  });

  static Future<void> show(
    BuildContext context, {
    required StoryTemplate template,
    required VoidCallback onReadStory,
    required VoidCallback onAssignRoles,
    KidCharacter? heroCharacter,
    bool hasCharacters = false,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StoryOptionsSheet(
        template: template,
        onReadStory: onReadStory,
        onAssignRoles: onAssignRoles,
        heroCharacter: heroCharacter,
        hasCharacters: hasCharacters,
      ),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required VoidCallback onTap,
    required Color backgroundColor,
    required Color borderColor,
    required Widget leadingIcon,
    required String title,
    required Color titleColor,
    required String subtitle,
    required Color subtitleColor,
    required Color arrowColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pop();
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1.8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C000000),
                offset: Offset(0, 3),
                blurRadius: 8,
              ),
            ],
          ),
          child: Row(
            children: [
              leadingIcon,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: subtitleColor,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Center(
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: arrowColor,
                  ),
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
    final theme = template.educationTheme;
    final rawTheme = theme?.name?.trim() ?? '';
    final themeName = rawTheme.isNotEmpty ? rawTheme : 'Khám Phá';
    final themeColor = LibraryStyles.getThemeColor(themeName);

    final rawDesc = template.description.trim();
    final displayDesc = rawDesc.isNotEmpty
        ? rawDesc
        : 'Cùng mở câu chuyện kỳ diệu và bước vào hành trình phiêu lưu thật bổ ích nhé!';

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFFCD34D), width: 1.8),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  offset: Offset(0, 10),
                  blurRadius: 28,
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                // 1. Thanh gạt & Nút Đóng
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 36),
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: Colors.black,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Đóng',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // 2. Thông tin Câu Chuyện (Bìa + Tên + Badge)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 84,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          border: Border.all(
                            color: const Color(0xFFFCD34D).withValues(alpha: 0.5),
                            width: 1.2,
                          ),
                        ),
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
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            template.title,
                            style: AppTypography.headlineSm(
                              color: AppColors.onSurface,
                            ).copyWith(
                              fontWeight: FontWeight.w900,
                              fontSize: 19,
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: themeColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: themeColor.withValues(alpha: 0.35),
                                    width: 1.0,
                                  ),
                                ),
                                child: Text(
                                  themeName,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: themeColor,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${template.totalPageNumbers} trang',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Khung mô tả câu chuyện rộng, chữ to rõ dễ đọc
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFDE68A),
                      width: 1.2,
                    ),
                  ),
                  child: Text(
                    displayDesc,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Tiêu đề chọn chế độ
                Row(
                  children: [
                    const Icon(
                      Icons.auto_stories_rounded,
                      size: 18,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Bé hãy chọn cách đọc truyện nhé:',
                      style: AppTypography.labelMd(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 4. Thẻ 1: Đọc Truyện Cổ Tích (Bản Gốc Tác Giả)
                _buildModeCard(
                  context: context,
                  onTap: onReadStory,
                  backgroundColor: const Color(0xFFFFFBEB),
                  borderColor: const Color(0xFFFCD34D),
                  title: 'Đọc Truyện Cổ Tích',
                  titleColor: const Color(0xFF92400E),
                  subtitle: 'Lắng nghe câu chuyện nguyên bản cùng giọng đọc ấm áp',
                  subtitleColor: const Color(0xFFB45309),
                  arrowColor: const Color(0xFFD97706),
                  leadingIcon: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFCD34D),
                        width: 1.5,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.menu_book_rounded,
                        size: 26,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // 5. Thẻ 2: Hóa Thân Vào Truyện (Đưa bạn 3D vào)
                _buildModeCard(
                  context: context,
                  onTap: onAssignRoles,
                  backgroundColor: const Color(0xFFF0F9FF),
                  borderColor: const Color(0xFFBAE6FD),
                  title: 'Hóa Thân Vào Truyện',
                  titleColor: const Color(0xFF0369A1),
                  subtitle: 'Đưa bạn nhỏ của bé trở thành nhân vật chính phiêu lưu',
                  subtitleColor: const Color(0xFF0284C7),
                  arrowColor: const Color(0xFF0284C7),
                  leadingIcon: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFBAE6FD),
                        width: 1.5,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 26,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
