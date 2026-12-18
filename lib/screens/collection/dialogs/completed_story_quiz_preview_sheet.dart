import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../models/reading_log_quiz.dart';
import '../../../services/quiz_service.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_config.dart';
import '../../../utils/responsive.dart';
import '../../../widgets/app_loading.dart';
import '../../quiz_reward/quiz_reward_screen.dart';

/// Modal hiển thị kết quả & các câu trả lời Quiz của truyện đã hoàn thành
/// trước khi bé bấm vào đọc lại truyện.
class CompletedStoryQuizPreviewSheet extends StatefulWidget {
  final Story story;
  final AppState appState;
  final VoidCallback onEnterStory;
  final VoidCallback? onAssignRoles;

  const CompletedStoryQuizPreviewSheet({
    super.key,
    required this.story,
    required this.appState,
    required this.onEnterStory,
    this.onAssignRoles,
  });

  static Future<void> show(
    BuildContext context, {
    required Story story,
    required AppState appState,
    required VoidCallback onEnterStory,
    VoidCallback? onAssignRoles,
  }) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: isTablet ? 740 : double.infinity,
      ),
      builder: (_) => CompletedStoryQuizPreviewSheet(
        story: story,
        appState: appState,
        onEnterStory: onEnterStory,
        onAssignRoles: onAssignRoles,
      ),
    );
  }

  @override
  State<CompletedStoryQuizPreviewSheet> createState() =>
      _CompletedStoryQuizPreviewSheetState();
}

class _CompletedStoryQuizPreviewSheetState
    extends State<CompletedStoryQuizPreviewSheet> {
  List<ReadingLogQuizSummary> _storyQuizzes = [];
  List<StoryQuizTemplate> _templates = [];
  int _selectedAttemptIndex = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _templates = List<StoryQuizTemplate>.from(widget.story.quizTemplates);
    _storyQuizzes = widget.appState.getQuizHistoryForStory(widget.story.id);
    _syncLatestData();
  }

  Future<void> _syncLatestData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      await widget.appState.syncCompletedStoriesFromBackend();
      await widget.appState.syncQuizHistoryFromBackend();
      if (_templates.isEmpty && AppConfig.isValidUuid(widget.story.id)) {
        final fetched = await QuizService.fetchStoryQuizzes(
          widget.story.id,
          token: widget.appState.authToken,
        );
        if (fetched.isNotEmpty) {
          _templates = fetched;
        }
      }
      if (mounted) {
        setState(() {
          _storyQuizzes =
              widget.appState.getQuizHistoryForStory(widget.story.id);
          if (_selectedAttemptIndex >= _storyQuizzes.length) {
            _selectedAttemptIndex = 0;
          }
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  StoryQuizTemplate? _findTemplateForAnswer(
    ChildQuizAnswerDetail answer,
    int fallbackIdx,
  ) {
    final qId = answer.storyQuizTemplateId.trim().toLowerCase();
    if (qId.isNotEmpty) {
      for (final t in _templates) {
        if (t.id.trim().toLowerCase() == qId) return t;
      }
    }
    if (fallbackIdx >= 0 && fallbackIdx < _templates.length) {
      return _templates[fallbackIdx];
    }
    return null;
  }

  Widget _buildAnswerItem(ChildQuizAnswerDetail answer, int index) {
    const letters = ['A', 'B', 'C', 'D'];
    final template = _findTemplateForAnswer(answer, index);

    final rawQText = (answer.questionText ?? '').trim();
    final qText = rawQText.isNotEmpty
        ? rawQText
        : (template?.questionText.trim() ?? '');

    final opts = answer.options.isNotEmpty
        ? answer.options
        : (template?.options ?? const <String>[]);

    final selectedLabel = (answer.selectedOptionIndex >= 0 &&
            answer.selectedOptionIndex < opts.length)
        ? opts[answer.selectedOptionIndex]
        : 'Đáp án ${letters[answer.selectedOptionIndex.clamp(0, letters.length - 1)]}';
    final correctLabel = (answer.correctOptionIndex >= 0 &&
            answer.correctOptionIndex < opts.length)
        ? opts[answer.correctOptionIndex]
        : 'Đáp án ${letters[answer.correctOptionIndex.clamp(0, letters.length - 1)]}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: answer.isCorrect
            ? const Color(0xFFF0FDF4)
            : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: answer.isCorrect
              ? const Color(0xFFBBF7D0)
              : const Color(0xFFFED7AA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  qText.isNotEmpty
                      ? 'Câu ${index + 1}: $qText'
                      : 'Câu hỏi #${index + 1}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: answer.isCorrect
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFEA580C),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  answer.isCorrect ? 'Đúng' : 'Chưa đúng',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                answer.isCorrect
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,
                size: 16,
                color: answer.isCorrect
                    ? const Color(0xFF16A34A)
                    : const Color(0xFFDC2626),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Bé đã chọn: $selectedLabel',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: answer.isCorrect
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB91C1C),
                  ),
                ),
              ),
            ],
          ),
          if (!answer.isCorrect) ...[
            const SizedBox(height: 5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_rounded,
                  size: 16,
                  color: Color(0xFF16A34A),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Đáp án đúng: $correctLabel',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _openReplayQuiz(ReadingLogQuizSummary? summary) {
    final storyWithQuizzes = _templates.isNotEmpty
        ? widget.story.copyWith(quizTemplates: _templates, isCompleted: true)
        : widget.story.copyWith(isCompleted: true);
    final readingLogId = (summary != null &&
            AppConfig.isValidUuid(summary.readingLogId))
        ? summary.readingLogId
        : null;

    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizRewardScreen(
          appState: widget.appState,
          story: storyWithQuizzes,
          readingLogId: readingLogId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final activeSummary = _storyQuizzes.isNotEmpty
        ? _storyQuizzes[_selectedAttemptIndex.clamp(0, _storyQuizzes.length - 1)]
        : null;

    final int correctCount = activeSummary == null
        ? 0
        : (activeSummary.totalCorrectAnswers > 0
              ? activeSummary.totalCorrectAnswers
              : activeSummary.answers.where((a) => a.isCorrect).length);
    final int totalQuestions = activeSummary == null
        ? 0
        : (activeSummary.totalQuestions > 0
              ? activeSummary.totalQuestions
              : activeSummary.answers.length);
    final int accuracy = totalQuestions > 0
        ? ((correctCount / totalQuestions) * 100).round().clamp(0, 100)
        : 0;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 740 : double.infinity,
          maxHeight: maxHeight,
        ),
        child: Container(
          width: isTablet ? 740 : double.infinity,
          margin: EdgeInsets.only(top: MediaQuery.sizeOf(context).height * 0.08),
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),

                // Header truyện đã hoàn thành
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 58,
                          height: 58,
                          color: const Color(0xFFFDF8EE),
                          child: Image.network(
                            widget.story.coverUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.auto_stories_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: Color(0xFF16A34A),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Đã hoàn thành truyện',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.story.title,
                              style: AppTypography.headlineSm(
                                color: AppColors.onSurface,
                              ).copyWith(fontWeight: FontWeight.w900),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Nội dung Quiz đã làm của truyện này
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.quiz_rounded,
                                  size: 18,
                                  color: Color(0xFF7C3AED),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Phần Quiz Bé Đã Làm',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ],
                            ),
                            if (activeSummary != null)
                              TextButton.icon(
                                onPressed: () => _openReplayQuiz(activeSummary),
                                icon: const Icon(Icons.replay_rounded, size: 15),
                                label: const Text('Làm lại Quiz'),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF7C3AED),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        if (_storyQuizzes.length > 1) ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(_storyQuizzes.length, (i) {
                                final isSelected = i == _selectedAttemptIndex;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(
                                      i == 0
                                          ? 'Lần mới nhất'
                                          : 'Lần ${_storyQuizzes.length - i}',
                                    ),
                                    selected: isSelected,
                                    onSelected: (_) => setState(
                                      () => _selectedAttemptIndex = i,
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        if (_isLoading && activeSummary == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: AppLoadingLogo(
                                size: 48,
                                label: 'Đang tải kết quả quiz của bé...',
                              ),
                            ),
                          )
                        else if (activeSummary == null)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 32,
                                  color: Color(0xFF7C3AED),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Bé chưa trả lời câu đố nào cho truyện này.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF475569),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                if (_templates.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    onPressed: () => _openReplayQuiz(null),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: const Text('Thử làm Quiz ngay'),
                                  ),
                                ],
                              ],
                            ),
                          )
                        else ...[
                          // Thẻ tóm tắt kết quả
                          Container(
                            padding: const EdgeInsets.all(14),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F3FF),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFDDD6FE),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Đúng $correctCount/$totalQuestions câu',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF5B21B6),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Tỉ lệ chính xác: $accuracy%',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF6D28D9),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: List.generate(
                                    3,
                                    (i) => Icon(
                                      Icons.star_rounded,
                                      size: 24,
                                      color: i < activeSummary.stars
                                          ? const Color(0xFFF59E0B)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (activeSummary.answers.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Đã hoàn thành $correctCount/$totalQuestions câu đúng.',
                                style: AppTypography.bodySm(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            )
                          else
                            ...List.generate(
                              activeSummary.answers.length,
                              (i) => _buildAnswerItem(
                                activeSummary.answers[i],
                                i,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Thanh nút hành động trước khi vào đọc truyện
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color(0xFFF1F5F9)),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (widget.onAssignRoles != null) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              widget.onAssignRoles!();
                            },
                            icon: const Icon(
                              Icons.theater_comedy_rounded,
                              size: 18,
                            ),
                            label: const Text('Đóng Vai'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.secondary,
                              side: const BorderSide(
                                color: AppColors.secondary,
                                width: 1.4,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: Squishy3DButton.primary(
                          onPressed: () {
                            Navigator.of(context).pop();
                            widget.onEnterStory();
                          },
                          height: 46,
                          depth: 3.5,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.menu_book_rounded,
                                size: 18,
                                color: AppColors.onPrimary,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Vào Đọc Lại Truyện',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ],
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
      ),
    );
  }
}
