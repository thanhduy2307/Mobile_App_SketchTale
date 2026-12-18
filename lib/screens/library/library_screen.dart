import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_loading.dart';
import '../collection/dialogs/completed_story_quiz_preview_sheet.dart';
import 'components/library_header_card.dart';
import 'components/library_theme_filter.dart';
import 'components/story_card.dart';
import 'dialogs/story_options_sheet.dart';
import 'library_controller.dart';
import 'library_styles.dart';

export 'library_controller.dart';
export 'library_styles.dart';

/// 📚 Màn hình Thư Viện Câu Chuyện (Clean View Component)
/// Cấu trúc theo mô hình React JSX + CSS:
/// - Controller [LibraryController] quản lý State & Điều hướng
/// - Stylesheet [LibraryStyles] quản lý định dạng Box/Text
/// - Giao diện tinh giản, hiển thị Banner, Bộ lọc chủ đề và Lưới StoryCard
class LibraryScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onOpenDrawing;

  const LibraryScreen({
    super.key,
    required this.appState,
    required this.onOpenDrawing,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late final LibraryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = LibraryController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final isTablet = Responsive.isTabletOrDesktop(context);
    final themeCategories = _controller.getThemeCategories(state);
    final templates = _controller.getFilteredTemplates(state);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: () => state.fetchStoryTemplates(),
          color: AppColors.primaryContainer,
          backgroundColor: AppColors.surfaceContainerLowest,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.horizontalPadding(context),
              vertical: 14,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: Responsive.kMaxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Header Card (Title, Count & Refresh)
                    LibraryHeaderCard(
                      avatarAsset: state.childAvatarAsset,
                      totalStories: _controller.getTotalStories(state),
                      onRefresh: () => state.fetchStoryTemplates(),
                    ),

                    const SizedBox(height: 16),

                    // 2. Theme Category Filters
                    LibraryThemeFilter(
                      categories: themeCategories,
                      selectedCategory: state.selectedCategory,
                      onSelectCategory: (cat) => state.setSelectedCategory(cat),
                    ),

                    const SizedBox(height: 16),

                    // 4. Grid of Story Templates
                    if (state.isLoadingStories && templates.isEmpty)
                      Container(
                        height: 220,
                        alignment: Alignment.center,
                        child: const AppLoadingLogo(
                          size: 72,
                          label: 'Đang mở cánh cửa kho truyện kỳ diệu...',
                        ),
                      )
                    else if (templates.isEmpty)
                      AppEmptyState(
                        icon: Icons.auto_stories_rounded,
                        title: 'Không có truyện nào phù hợp với bộ lọc',
                        message: 'Bé thử chọn chủ đề khác nhé!',
                        actionLabel: 'Xem tất cả truyện',
                        onAction: () => state.setSelectedCategory('Tất Cả'),
                      )
                    else
                      GridView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isTablet ? 3 : 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: isTablet ? 0.90 : 0.78,
                        ),
                        itemCount: templates.length,
                        itemBuilder: (context, index) {
                          final template = templates[index];
                          final completed = state.isStoryCompleted(template.id);
                          return StoryCard(
                            template: template,
                            targetAgeGroup: state.currentChildAgeGroup,
                            isCompleted: completed,
                            onTap: () {
                              void openOptions() {
                                StoryOptionsSheet.show(
                                  context,
                                  template: template,
                                  hasCharacters: state.characters.isNotEmpty,
                                  onReadStory: () =>
                                      _controller.openStoryFromTemplate(
                                        context,
                                        state,
                                        template,
                                        isOriginalTemplate: true,
                                      ),
                                  onAssignRoles: () =>
                                      _controller.openRoleAssignmentForTemplate(
                                        context,
                                        state,
                                        template,
                                      ),
                                );
                              }

                              if (completed) {
                                CompletedStoryQuizPreviewSheet.show(
                                  context,
                                  story: template.toStory(),
                                  appState: state,
                                  onEnterStory: () =>
                                      _controller.openStoryFromTemplate(
                                        context,
                                        state,
                                        template,
                                        isOriginalTemplate: true,
                                      ),
                                  onAssignRoles: state.characters.isNotEmpty
                                      ? () => _controller
                                          .openRoleAssignmentForTemplate(
                                            context,
                                            state,
                                            template,
                                          )
                                      : null,
                                );
                              } else {
                                openOptions();
                              }
                            },
                          );
                        },
                      ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
