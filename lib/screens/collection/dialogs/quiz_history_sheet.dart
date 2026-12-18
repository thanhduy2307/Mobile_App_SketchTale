import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../models/reading_log_quiz.dart';
import '../../../services/quiz_service.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_config.dart';
import '../../../utils/responsive.dart';
import '../../quiz_reward/quiz_reward_screen.dart';

enum _QuizHistoryFilter { all, correct, wrong }

/// Modal xem chi tiết lịch sử trả lời Câu Đố của bé trong Góc Của Bé
/// - Tổng quan số lượt, số câu đúng, % chính xác, tổng sao
/// - Lọc nhanh: Tất cả | Câu đúng | Cần xem lại (câu sai)
/// - Xem chi tiết đáp án bé chọn vs đáp án đúng + nút Làm lại Quiz theo truyện
class QuizHistorySheet extends StatefulWidget {
  final List<ReadingLogQuizSummary> quizHistory;
  final AppState appState;

  const QuizHistorySheet({
    super.key,
    required this.quizHistory,
    required this.appState,
  });

  static Future<void> show(
    BuildContext context, {
    required List<ReadingLogQuizSummary> quizHistory,
    required AppState appState,
  }) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: isTablet ? 760 : double.infinity,
      ),
      builder: (ctx) => QuizHistorySheet(
        quizHistory: quizHistory,
        appState: appState,
      ),
    );
  }

  @override
  State<QuizHistorySheet> createState() => _QuizHistorySheetState();
}

class _QuizHistorySheetState extends State<QuizHistorySheet> {
  _QuizHistoryFilter _filter = _QuizHistoryFilter.all;
  final Set<String> _expandedLogIds = {};
  late List<ReadingLogQuizSummary> _history;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _history = List<ReadingLogQuizSummary>.from(widget.quizHistory);
    // Mở sẵn lượt gần nhất cho bé dễ xem ngay
    if (_history.isNotEmpty) {
      _expandedLogIds.add(_history.first.readingLogId);
    }
    _refreshFromBackend();
  }

  Future<void> _refreshFromBackend() async {
    if (mounted) setState(() => _isRefreshing = true);
    try {
      await widget.appState.syncCompletedStoriesFromBackend();
      final merged = await widget.appState.syncQuizHistoryFromBackend();
      if (mounted) {
        setState(() {
          if (merged.isNotEmpty) {
            _history = List<ReadingLogQuizSummary>.from(merged);
            if (_expandedLogIds.isEmpty) {
              _expandedLogIds.add(_history.first.readingLogId);
            }
          }
          _isRefreshing = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  CompletedReadingLog? _findLogForSummary(ReadingLogQuizSummary summary) {
    final targetId = summary.readingLogId.toLowerCase().trim();
    if (targetId.isEmpty) return null;
    for (final log in widget.appState.completedReadingLogs) {
      if (log.id.toLowerCase().trim() == targetId) {
        return log;
      }
    }
    return null;
  }

  Story? _resolveStoryForSummary(ReadingLogQuizSummary summary) {
    final directStoryId = summary.storyId?.toLowerCase().trim() ?? '';
    if (directStoryId.isNotEmpty) {
      for (final s in widget.appState.stories) {
        if (s.id.toLowerCase().trim() == directStoryId) return s;
      }
      for (final t in widget.appState.storyTemplates) {
        if (t.id.toLowerCase().trim() == directStoryId) return t.toStory();
      }
    }

    final log = _findLogForSummary(summary);
    if (log != null) {
      final tid = log.storyTemplateId.toLowerCase().trim();
      final gid = log.generatedStoryId.toLowerCase().trim();
      for (final s in widget.appState.stories) {
        final sid = s.id.toLowerCase().trim();
        if (sid.isNotEmpty && (sid == tid || sid == gid)) {
          return s;
        }
      }
      for (final t in widget.appState.storyTemplates) {
        final sid = t.id.toLowerCase().trim();
        if (sid.isNotEmpty && (sid == tid || sid == gid)) {
          return t.toStory();
        }
      }
    }

    // Fallback: so khớp storyQuizTemplateId trong danh sách quizTemplates của các truyện
    final quizIds = summary.answers
        .map((a) => a.storyQuizTemplateId.toLowerCase().trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (quizIds.isNotEmpty) {
      for (final s in widget.appState.stories) {
        if (s.quizTemplates
            .any((q) => quizIds.contains(q.id.toLowerCase().trim()))) {
          return s;
        }
      }
    }
    return null;
  }

  String _resolveTitleForSummary(ReadingLogQuizSummary summary, int index) {
    if (summary.storyTitle != null && summary.storyTitle!.trim().isNotEmpty) {
      return summary.storyTitle!.trim();
    }
    final log = _findLogForSummary(summary);
    if (log != null && log.storyTitle.trim().isNotEmpty) {
      return log.storyTitle.trim();
    }
    final story = _resolveStoryForSummary(summary);
    if (story != null && story.title.trim().isNotEmpty) {
      return story.title.trim();
    }
    return 'Lượt đố vui #${index + 1}';
  }

  List<ChildQuizAnswerDetail> _filteredAnswers(ReadingLogQuizSummary summary) {
    switch (_filter) {
      case _QuizHistoryFilter.all:
        return summary.answers;
      case _QuizHistoryFilter.correct:
        return summary.answers.where((a) => a.isCorrect).toList();
      case _QuizHistoryFilter.wrong:
        return summary.answers.where((a) => !a.isCorrect).toList();
    }
  }

  String? _resolveValidPicUrl(String? rawUrl) {
    final raw = rawUrl?.trim() ?? '';
    if (raw.isEmpty) return null;
    final lower = raw.toLowerCase();
    if (lower == 'null' || lower == 'string' || lower.endsWith('/string')) {
      return null;
    }
    final resolved = AppConfig.resolveImageUrl(raw);
    return resolved.isNotEmpty ? resolved : null;
  }

  void _openReplayQuiz(ReadingLogQuizSummary summary, Story story) {
    Navigator.of(context).pop();
    widget.appState.setCurrentStory(story);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizRewardScreen(
          appState: widget.appState,
          story: story,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    final history = _history;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    int totalAnswers = 0;
    int totalCorrect = 0;
    int totalWrong = 0;
    int totalStars = 0;

    for (final s in history) {
      final answered = s.totalAnswered > 0 ? s.totalAnswered : s.answers.length;
      final correct = s.totalCorrectAnswers > 0
          ? s.totalCorrectAnswers
          : s.answers.where((a) => a.isCorrect).length;
      final wrong = s.answers.isNotEmpty
          ? s.answers.where((a) => !a.isCorrect).length
          : (answered - correct).clamp(0, answered);
      totalAnswers += answered;
      totalCorrect += correct;
      totalWrong += wrong;
      totalStars += s.stars;
    }

    final accuracyPercent =
        totalAnswers > 0 ? ((totalCorrect / totalAnswers) * 100).round() : 0;

    final visibleSummaries = history.where((s) {
      if (_filter == _QuizHistoryFilter.all) return true;
      return _filteredAnswers(s).isNotEmpty;
    }).toList();

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 760 : double.infinity,
          maxHeight: maxHeight,
        ),
        child: Container(
          width: isTablet ? 760 : double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(
                color: Color(0x24001050),
                blurRadius: 28,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.outline.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Header Banner Tím - Vàng nổi bật
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEDE9FE), Color(0xFFFEF3C7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border:
                      Border.all(color: const Color(0xFFDDD6FE), width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      offset: Offset(0, 3),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFFC4B5FD), width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x187C3AED),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.lightbulb_rounded,
                          color: Color(0xFF7C3AED),
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Lịch Sử Câu Đố Của Bé',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(
                                Icons.emoji_events_rounded,
                                color: Color(0xFFF59E0B),
                                size: 19,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Xem lại các câu bé đã trả lời và ôn lại những câu chưa đúng nhé',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF475569),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _buildStatPill(
                                '✅ $totalCorrect/$totalAnswers câu đúng',
                                const Color(0xFF15803D),
                                const Color(0xFFDCFCE7),
                                const Color(0xFF86EFAC),
                              ),
                              _buildStatPill(
                                '🎯 $accuracyPercent% chính xác',
                                const Color(0xFF6D28D9),
                                Colors.white,
                                const Color(0xFFC4B5FD),
                              ),
                              if (totalStars > 0)
                                _buildStatPill(
                                  '⭐ $totalStars sao',
                                  const Color(0xFFB45309),
                                  const Color(0xFFFEF3C7),
                                  const Color(0xFFFCD34D),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, size: 20),
                      ),
                      color: Colors.black,
                    ),
                  ],
                ),
              ),

              // Bộ lọc nhanh (Tất cả | Câu đúng | Cần xem lại)
              if (history.isNotEmpty) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildFilterTab(
                          label: 'Tất cả ($totalAnswers)',
                          active: _filter == _QuizHistoryFilter.all,
                          activeColor: const Color(0xFF7C3AED),
                          onTap: () => setState(
                            () => _filter = _QuizHistoryFilter.all,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildFilterTab(
                          label: 'Câu đúng ($totalCorrect)',
                          active: _filter == _QuizHistoryFilter.correct,
                          activeColor: const Color(0xFF059669),
                          onTap: () => setState(
                            () => _filter = _QuizHistoryFilter.correct,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildFilterTab(
                          label: 'Cần xem lại ($totalWrong)',
                          active: _filter == _QuizHistoryFilter.wrong,
                          activeColor: const Color(0xFFEA580C),
                          onTap: () => setState(() {
                            _filter = _QuizHistoryFilter.wrong;
                            // Mở hết các lượt có câu sai để bé xem ngay
                            for (final s in history) {
                              if (s.answers.any((a) => !a.isCorrect)) {
                                _expandedLogIds.add(s.readingLogId);
                              }
                            }
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 8),

              // Danh sách lịch sử quiz
              Flexible(
                child: _isRefreshing && history.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF7C3AED),
                          ),
                        ),
                      )
                    : history.isEmpty
                        ? _buildEmptyHistory()
                    : visibleSummaries.isEmpty
                        ? _buildEmptyFilterState()
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
                            itemCount: visibleSummaries.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (ctx, index) {
                              final summary = visibleSummaries[index];
                              final originalIndex = history.indexOf(summary);
                              return _buildSummaryCard(
                                summary,
                                originalIndex >= 0 ? originalIndex : index,
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatPill(
    String label,
    Color textColor,
    Color bgColor,
    Color borderColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildFilterTab({
    required String label,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? activeColor : const Color(0xFFE2E8F0),
            width: 1.3,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.25),
                    offset: const Offset(0, 3),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(ReadingLogQuizSummary summary, int index) {
    final title = _resolveTitleForSummary(summary, index);
    final story = _resolveStoryForSummary(summary);
    final answers = _filteredAnswers(summary);
    final isExpanded = _expandedLogIds.contains(summary.readingLogId);
    final totalQ = summary.totalQuestions > 0
        ? summary.totalQuestions
        : (summary.totalAnswered > 0
            ? summary.totalAnswered
            : summary.answers.length);
    final correctQ = summary.totalCorrectAnswers > 0
        ? summary.totalCorrectAnswers
        : summary.answers.where((a) => a.isCorrect).length;
    final acc = summary.accuracyPercentage > 0
        ? summary.accuracyPercentage.round()
        : (totalQ > 0 ? ((correctQ / totalQ) * 100).round() : 0);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isExpanded
              ? const Color(0xFFC4B5FD)
              : const Color(0xFFE2E8F0),
          width: isExpanded ? 1.6 : 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            offset: Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header của lượt quiz (bấm để mở rộng/thu gọn)
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedLogIds.remove(summary.readingLogId);
                } else {
                  _expandedLogIds.add(summary.readingLogId);
                }
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F3FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDDD6FE)),
                        ),
                        child: const Icon(
                          Icons.auto_stories_rounded,
                          color: Color(0xFF7C3AED),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Text(
                                  'Đúng $correctQ/$totalQ câu • $acc%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ...List.generate(
                                  3,
                                  (i) => Icon(
                                    Icons.star_rounded,
                                    size: 15,
                                    color: i < summary.stars
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (story != null) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _openReplayQuiz(summary, story),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF7C3AED),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.replay_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Làm lại',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 4),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: const Color(0xFF64748B),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Chi tiết các câu trả lời bên trong
          if (isExpanded) ...[
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: answers.isEmpty
                  ? const Text(
                      'Không có câu hỏi chi tiết trong lượt này.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    )
                  : Column(
                      children: [
                        for (int i = 0; i < answers.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _buildAnswerItem(answers[i], i),
                        ],
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnswerItem(ChildQuizAnswerDetail answer, int index) {
    const letters = ['A', 'B', 'C', 'D'];
    final picUrl = _resolveValidPicUrl(answer.questionPicUrl);
    final selectedLabel = (answer.selectedOptionIndex >= 0 &&
            answer.selectedOptionIndex < answer.options.length)
        ? answer.options[answer.selectedOptionIndex]
        : 'Đáp án ${letters[answer.selectedOptionIndex.clamp(0, letters.length - 1)]}';
    final correctLabel = (answer.correctOptionIndex >= 0 &&
            answer.correctOptionIndex < answer.options.length)
        ? answer.options[answer.correctOptionIndex]
        : 'Đáp án ${letters[answer.correctOptionIndex.clamp(0, letters.length - 1)]}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: answer.isCorrect
            ? const Color(0xFFF0FDF4)
            : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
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
                  answer.questionText != null &&
                          answer.questionText!.trim().isNotEmpty
                      ? 'Câu ${index + 1}: ${answer.questionText!.trim()}'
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
                  answer.isCorrect ? 'Đúng' : 'Cần ôn',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          if (picUrl != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                picUrl,
                height: 110,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],

          const SizedBox(height: 8),

          // Đáp án bé chọn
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
                  'Bé chọn: $selectedLabel',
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

          // Nếu sai, hiển thị thêm đáp án đúng màu xanh lá
          if (!answer.isCorrect) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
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

          if (answer.responseTimeSeconds > 0) ...[
            const SizedBox(height: 5),
            Text(
              '⏱ Thời gian trả lời: ${answer.responseTimeSeconds} giây',
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyHistory() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFDDD6FE), width: 2.5),
              ),
              child: const Icon(
                Icons.lightbulb_outline_rounded,
                size: 40,
                color: Color(0xFF7C3AED),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bé chưa làm câu đố nào!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sau khi đọc xong một cuốn truyện cổ tích, bé hãy thử tài trả lời câu đố để lưu lại thành tích tại đây nhé!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyFilterState() {
    final isWrongTab = _filter == _QuizHistoryFilter.wrong;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isWrongTab
                  ? Icons.verified_rounded
                  : Icons.lightbulb_outline_rounded,
              size: 48,
              color: isWrongTab
                  ? const Color(0xFF10B981)
                  : const Color(0xFF7C3AED),
            ),
            const SizedBox(height: 12),
            Text(
              isWrongTab
                  ? 'Xuất sắc! Bé không có câu sai nào cần xem lại!'
                  : 'Chưa có câu trả lời đúng nào trong mục này.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
