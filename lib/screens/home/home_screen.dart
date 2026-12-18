import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import 'components/home_creation_gates.dart';
import 'components/home_greeting_card.dart';
import 'components/home_today_stories.dart';
import 'home_controller.dart';

export 'home_controller.dart';
export 'home_styles.dart';

/// Man hinh Trang Chu (HomeScreen)
/// Da tai cau truc theo mo hinh Component hoa tinh gon:
/// - Controller: [HomeController]
/// - Stylesheet: [HomeStyles]
/// - Components: [HomeGreetingCard], [HomeCreationGates], [HomeTodayStories]
class HomeScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onOpenDrawing;
  final VoidCallback onOpenLibrary;
  final VoidCallback? onOpenCollection;
  final VoidCallback? onOpenProfileMenu;

  const HomeScreen({
    super.key,
    required this.appState,
    required this.onOpenDrawing,
    required this.onOpenLibrary,
    this.onOpenCollection,
    this.onOpenProfileMenu,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.appState.syncChildProfileExtras();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final isTablet = Responsive.isTabletOrDesktop(context);
    final featured = HomeController.getFeaturedStories(state);

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          state.fetchStoryTemplates(),
          state.syncChildProfileExtras(),
        ]);
      },
      color: AppColors.primaryContainer,
      backgroundColor: AppColors.surfaceContainerLowest,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          Responsive.horizontalPadding(context),
          isTablet ? 16 : 12,
          Responsive.horizontalPadding(context),
          isTablet ? 16 : 12,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Responsive.kMaxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Loi chao cua be
                HomeGreetingCard(
                  state: state,
                  onAvatarTap: widget.onOpenProfileMenu,
                  onTimeBadgeTap: widget.onOpenCollection,
                ),

                SizedBox(height: isTablet ? 18 : 14),

                // 2. Goi Y Truyen Hom Nay (Lay tu API /api/child-profiles/{id}/story-recommends)
                HomeTodayStories(
                  story1: featured.story1,
                  story2: featured.story2,
                  isStory1Completed: state.isStoryCompleted(featured.story1.id),
                  isStory2Completed: state.isStoryCompleted(featured.story2.id),
                  onStorySelected: (story) => HomeController.openStory(context, state, story),
                  onOpenLibrary: widget.onOpenLibrary,
                ),

                SizedBox(height: isTablet ? 22 : 16),

                // 3. Khong Gian Sang Tao
                HomeCreationGates(
                  isTablet: isTablet,
                  onOpenDrawing: widget.onOpenDrawing,
                  onOpenLibrary: widget.onOpenLibrary,
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
