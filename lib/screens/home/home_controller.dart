import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../collection/dialogs/completed_story_quiz_preview_sheet.dart';
import '../story_player/story_player_screen.dart';

/// Logic & Controller cho HomeScreen
/// Đảm nhiệm mở truyện (instant load + background fetch) và tính toán truyện đề xuất
class HomeController {
  static bool _isOpeningStory = false;

  static void openStory(BuildContext context, AppState appState, Story story) {
    if (_isOpeningStory) return;
    _isOpeningStory = true;

    final template = appState.storyTemplates.firstWhere(
      (t) => t.id == story.id,
      orElse: () => appState.parentRecommendedStoryTemplates.firstWhere(
        (t) => t.id == story.id,
        orElse: () => const StoryTemplate(
          id: '',
          educationThemeId: '',
          title: '',
          description: '',
          ageGroup: 1,
          coverImageUrl: '',
          totalPageNumbers: 0,
          status: 0,
        ),
      ),
    );

    // Resolve active story immediately with fallback pages for instant rendering
    final Story activeStory;
    if (template.pages.isNotEmpty) {
      activeStory = template.toStory();
    } else if (story.pages.isNotEmpty) {
      activeStory = story;
    } else if (template.id.isNotEmpty) {
      activeStory = template.toStory();
    } else {
      activeStory = appState.stories.firstWhere(
        (s) => s.id == story.id,
        orElse: () => story,
      );
    }

    appState.setCurrentStory(activeStory);

    void launchPlayer() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => StoryPlayerScreen(
            appState: appState,
            story: activeStory,
          ),
        ),
      ).then((_) {
        _isOpeningStory = false;
      });
    }

    // Asynchronously fetch latest remote template pages in background if needed
    if (template.id.isNotEmpty &&
        (template.pages.isEmpty ||
            template.pages.length < template.totalPageNumbers)) {
      appState.loadStoryTemplatePages(template);
    }

    if (appState.isStoryCompleted(activeStory.id)) {
      _isOpeningStory = false;
      CompletedStoryQuizPreviewSheet.show(
        context,
        story: activeStory,
        appState: appState,
        onEnterStory: launchPlayer,
      );
    } else {
      launchPlayer();
    }
  }

  /// Lấy danh sách truyện gợi ý hôm nay ưu tiên trực tiếp từ API:
  /// GET /api/child-profiles/{id}/story-recommends
  static List<Story> getTodayRecommendedStories(AppState state) {
    if (state.parentRecommendedStoryTemplates.isNotEmpty) {
      return state.parentRecommendedStoryTemplates
          .map((t) => t.toStory())
          .toList();
    }
    return state.recommendedStories;
  }

  static ({Story story1, Story story2}) getFeaturedStories(AppState state) {
    final list = getTodayRecommendedStories(state);
    final s1 = list.isNotEmpty ? list.first : state.currentStory;
    final s2 = list.length > 1
        ? list[1]
        : (list.isNotEmpty
            ? list.first
            : (state.stories.length > 1 ? state.stories[1] : state.currentStory));
    return (story1: s1, story2: s2);
  }
}

