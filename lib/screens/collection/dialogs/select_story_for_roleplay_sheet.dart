import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/responsive.dart';
import '../../../widgets/app_loading.dart';

/// Modal bottom sheet cho phép bé lựa chọn câu chuyện muốn cùng nhân vật tham gia đóng vai
class SelectStoryForRoleplaySheet extends StatelessWidget {
  final KidCharacter character;
  final List<Story> stories;
  final ValueChanged<Story> onStorySelected;

  const SelectStoryForRoleplaySheet({
    super.key,
    required this.character,
    required this.stories,
    required this.onStorySelected,
  });

  static Future<void> show(
    BuildContext context, {
    required KidCharacter character,
    required List<Story> stories,
    required ValueChanged<Story> onStorySelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SelectStoryForRoleplaySheet(
        character: character,
        stories: stories,
        onStorySelected: onStorySelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 720 : Responsive.kMaxContentWidth,
          maxHeight: maxHeight,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F001050),
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              // Thanh kéo drag handle
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.outline.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Header: Avatar nhân vật & tiêu đề mời gọi
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    // Avatar nhân vật
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: (character.avatar3dUrl.isNotEmpty &&
                                character.avatar3dUrl != 'string')
                            ? Image.network(
                                character.avatar3dUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _buildFallbackAvatar(),
                              )
                            : (character.drawingUrl.isNotEmpty &&
                                    character.drawingUrl != 'string')
                                ? Image.network(
                                    character.drawingUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        _buildFallbackAvatar(),
                                  )
                                : _buildFallbackAvatar(),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Tiêu đề & phụ đề
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Cùng ${character.name} Vào Truyện',
                                  style: AppTypography.headlineSm(
                                    color: AppColors.onSurface,
                                  ).copyWith(
                                    fontSize: isTablet ? 18 : 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF86EFAC),
                                    width: 0.8,
                                  ),
                                ),
                                child: const Text(
                                  'Đã duyệt',
                                  style: TextStyle(
                                    color: Color(0xFF15803D),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Bé hãy chọn câu chuyện muốn cùng bạn nhỏ hóa thân nhé!',
                            style: AppTypography.bodySm(
                              color: AppColors.onSurfaceVariant,
                            ).copyWith(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Nút Đóng
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 24),
                      color: AppColors.onSurfaceVariant,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.outlineVariant),

              // Danh sách truyện
              Flexible(
                child: stories.isEmpty
                    ? _buildEmptyState()
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                        child: isTablet
                            ? GridView.builder(
                                shrinkWrap: true,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 2.2,
                                ),
                                itemCount: stories.length,
                                itemBuilder: (ctx, idx) => _buildStoryItem(
                                  ctx,
                                  stories[idx],
                                  isTablet: true,
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: stories.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (ctx, idx) => _buildStoryItem(
                                  ctx,
                                  stories[idx],
                                  isTablet: false,
                                ),
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      color: AppColors.primaryContainer,
      child: const Icon(
        Icons.face_retouching_natural_rounded,
        color: AppColors.primary,
        size: 26,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.menu_book_rounded,
            size: 54,
            color: AppColors.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'Chưa có câu chuyện nào sẵn sàng',
            style: AppTypography.headlineSm(color: AppColors.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            'Ba mẹ hãy bật thêm truyện trong kho hoặc kết nối mạng để đọc nhé!',
            style: AppTypography.bodySm(color: AppColors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStoryItem(BuildContext context, Story story, {required bool isTablet}) {
    final rawDesc = story.subtitle.trim();
    final cleanDesc = (rawDesc.isNotEmpty &&
            rawDesc.toLowerCase() != 'string' &&
            rawDesc.toLowerCase() != 'null')
        ? rawDesc
        : 'Cùng khám phá câu chuyện "${story.title}" thật kỳ diệu!';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Navigator.of(context).pop();
          onStorySelected(story);
        },
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08001050),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Ảnh bìa truyện vuông
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: isTablet ? 72 : 64,
                  height: isTablet ? 72 : 64,
                  color: const Color(0xFFFDF8EE),
                  child: Image.network(
                    story.coverUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: appImageLoadingBuilder,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.surfaceContainer,
                      child: const Icon(
                        Icons.auto_stories_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Thông tin truyện
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      story.title,
                      style: AppTypography.headlineSm(color: AppColors.onSurface).copyWith(
                        fontSize: isTablet ? 15 : 14,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      cleanDesc,
                      style: AppTypography.bodySm(color: AppColors.onSurfaceVariant).copyWith(
                        fontSize: 11,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${story.totalPages} trang',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Nút Chọn truyện
              Squishy3DButton.primary(
                height: 36,
                depth: 2.5,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                onPressed: () {
                  Navigator.of(context).pop();
                  onStorySelected(story);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    SizedBox(width: 2),
                    Text(
                      'Chọn',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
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
}
