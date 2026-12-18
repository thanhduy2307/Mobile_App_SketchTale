import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/reading_log_quiz.dart';
import '../../../services/vocabulary_service.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_config.dart';
import '../../../utils/responsive.dart';
import '../dialogs/daily_usage_history_sheet.dart';
import '../dialogs/quiz_history_sheet.dart';
import '../dialogs/vocab_mini_quiz_dialog.dart';

/// Tab Thanh Tich & Hanh Trinh Hoc Tap Cua Be
class CollectionAchievementsView extends StatelessWidget {
  final ChildProfile profile;
  final AppState state;
  final List<ReadingLogQuizSummary> quizHistory;
  final int? correctAnswersCount;
  final int? vocabularyCount;
  final List<VocabularyTemplate> learnedVocabularies;

  const CollectionAchievementsView({
    super.key,
    required this.profile,
    required this.state,
    this.quizHistory = const [],
    this.correctAnswersCount,
    this.vocabularyCount,
    this.learnedVocabularies = const [],
    List<CreditTransactionLog>? creditLogs,
    bool? isLoadingCreditLogs,
  });

  Widget _buildStatCard({
    required BuildContext context,
    required IconData icon,
    required String value,
    required String label,
    required String subtitle,
    required Color iconColor,
    required Color backgroundColor,
    required Color borderColor,
    VoidCallback? onTap,
    String? badgeText,
  }) {
    final cardContent = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1.2),
                ),
                child: Center(
                  child: Icon(icon, size: 22, color: iconColor),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (badgeText != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.touch_app_rounded, size: 12, color: iconColor),
                          const SizedBox(width: 3),
                          Text(
                            badgeText,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: iconColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: iconColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: iconColor,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTypography.bodySm(color: AppColors.onSurfaceVariant),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: cardContent,
        ),
      );
    }
    return cardContent;
  }

  Widget _buildBadgeCard({
    required IconData icon,
    required String title,
    required String desc,
    required bool isUnlocked,
    required Color activeColor,
    required Color activeBg,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isUnlocked ? activeBg : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isUnlocked
              ? activeColor.withValues(alpha: 0.4)
              : AppColors.outlineVariant.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isUnlocked ? Colors.white : AppColors.surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(
                color: isUnlocked
                    ? activeColor.withValues(alpha: 0.6)
                    : AppColors.outlineVariant,
                width: 1.2,
              ),
            ),
            child: Center(
              child: Icon(
                icon,
                size: 22,
                color: isUnlocked ? activeColor : AppColors.outline,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isUnlocked
                              ? AppColors.onSurface
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isUnlocked
                            ? activeColor.withValues(alpha: 0.15)
                            : AppColors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isUnlocked ? 'Đã đạt' : 'Đang làm',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isUnlocked ? activeColor : AppColors.outline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: AppTypography.labelSm(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _usagePill(
    IconData icon,
    String text,
    Color textColor,
    Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  void _showLearnedVocabulariesSheet(
    BuildContext context,
    List<VocabularyTemplate> vocabularies,
  ) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: isTablet ? 740 : double.infinity,
      ),
      builder: (ctx) => _LearnedVocabulariesSheet(
        vocabularies: vocabularies,
        appState: state,
        childProfileId: state.effectiveChildProfileId,
        authToken: state.authToken,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tinh toan cac chi so hoc tap tu du lieu API that
    final completedFromLogs = state.completedReadingLogs
        .where((r) => r.isCompleted && r.storyTemplateId.isNotEmpty)
        .map((r) => r.storyTemplateId.toLowerCase())
        .toSet()
        .length;
    final completedStoriesCount = completedFromLogs > 0
        ? completedFromLogs
        : state.completedStories.length;

    // Gộp lịch sử Quiz từ Controller và AppState (luôn cập nhật ngay kể cả khi dùng IndexedStack)
    final mergedQuizMap = <String, ReadingLogQuizSummary>{};
    for (final q in state.quizHistory) {
      final k = q.readingLogId.toLowerCase().trim();
      if (k.isNotEmpty) mergedQuizMap[k] = q;
    }
    for (final q in quizHistory) {
      final k = q.readingLogId.toLowerCase().trim();
      if (k.isEmpty) continue;
      final existing = mergedQuizMap[k];
      if (existing == null || q.answers.length >= existing.answers.length) {
        mergedQuizMap[k] = q.copyWith(
          storyId: q.storyId ?? existing?.storyId,
          storyTitle: q.storyTitle ?? existing?.storyTitle,
        );
      }
    }
    final effectiveQuizHistory = mergedQuizMap.values.toList();

    final computedCorrectAnswers = effectiveQuizHistory.fold<int>(
      0,
      (sum, q) {
        final count = q.totalCorrectAnswers > 0
            ? q.totalCorrectAnswers
            : q.answers.where((a) => a.isCorrect).length;
        return sum + count;
      },
    );
    final totalCorrectAnswers = computedCorrectAnswers > 0
        ? computedCorrectAnswers
        : (correctAnswersCount ?? 0);

    // Danh sach tu vung da hoc tong hop tu controller va state (phân biệt rõ theo UUID từng truyện)
    final allVocabsMap = <String, VocabularyTemplate>{};
    void putVocab(VocabularyTemplate v, {bool preferNew = true}) {
      final String key;
      if (AppConfig.isValidUuid(v.id)) {
        key = v.id.trim().toLowerCase();
      } else {
        final storyPart = (v.storyId ?? v.storyTitle ?? '').trim().toLowerCase();
        final wordPart = v.word.trim().toLowerCase();
        key = wordPart.isNotEmpty
            ? (storyPart.isNotEmpty ? '$storyPart::$wordPart' : wordPart)
            : v.id.trim().toLowerCase();
      }
      if (key.isEmpty) return;
      final existing = allVocabsMap[key];
      if (existing == null) {
        allVocabsMap[key] = v;
      } else {
        allVocabsMap[key] =
            preferNew ? v.mergeWith(existing) : existing.mergeWith(v);
      }
    }

    for (final v in learnedVocabularies) {
      putVocab(v);
    }
    for (final v in state.learnedVocabularies.values) {
      putVocab(v, preferNew: false);
    }
    final effectiveVocabList = allVocabsMap.values.toList();
    final totalVocabulary = effectiveVocabList.isNotEmpty
        ? effectiveVocabList.length
        : (vocabularyCount ?? 0);

    final isTablet = Responsive.isTabletOrDesktop(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. The Bang Thong Ke Hoc Tap & Kham Pha Cua Be
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Thành Tích Học Tập & Khám Phá',
            style: AppTypography.headlineSm(color: AppColors.onSurface),
          ),
        ),

        // 2 chi so thong ke tu API that (Truyen Da Doc | Von Tu Vung)
        if (isTablet)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildStatCard(
                    context: context,
                    icon: Icons.auto_stories_rounded,
                    value: '$completedStoriesCount',
                    label: 'Truyện Đã Đọc',
                    subtitle: 'Câu chuyện bổ ích',
                    iconColor: const Color(0xFFD97706),
                    backgroundColor: const Color(0xFFFFFBEB),
                    borderColor: const Color(0xFFFCD34D),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    context: context,
                    icon: Icons.spellcheck_rounded,
                    value: '$totalVocabulary',
                    label: 'Vốn Từ Vựng',
                    subtitle: 'Từ ngữ mới học',
                    iconColor: const Color(0xFF0284C7),
                    backgroundColor: const Color(0xFFF0F9FF),
                    borderColor: const Color(0xFFBAE6FD),
                    badgeText: 'Sổ tay',
                    onTap: () =>
                        _showLearnedVocabulariesSheet(context, effectiveVocabList),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStatCard(
                context: context,
                icon: Icons.auto_stories_rounded,
                value: '$completedStoriesCount',
                label: 'Truyện Đã Đọc',
                subtitle: 'Câu chuyện bổ ích',
                iconColor: const Color(0xFFD97706),
                backgroundColor: const Color(0xFFFFFBEB),
                borderColor: const Color(0xFFFCD34D),
              ),
              const SizedBox(height: 12),
              _buildStatCard(
                context: context,
                icon: Icons.spellcheck_rounded,
                value: '$totalVocabulary',
                label: 'Vốn Từ Vựng',
                subtitle: 'Từ ngữ mới học',
                iconColor: const Color(0xFF0284C7),
                backgroundColor: const Color(0xFFF0F9FF),
                borderColor: const Color(0xFFBAE6FD),
                badgeText: 'Sổ tay',
                onTap: () =>
                    _showLearnedVocabulariesSheet(context, effectiveVocabList),
              ),
            ],
          ),
        const SizedBox(height: 12),

        // 1b. Thời Gian Hoạt Động & Giới Hạn Hôm Nay (API /api/child-daily-usage-logs)
        Builder(
          builder: (context) {
            final todayLog = state.todayUsageLog;
            final summary = state.dailyUsageSummary;
            final dailyLimit =
                todayLog?.dailyTimeLimitMinutes ?? state.screenTimeMinutesAllowed;
            final remainingMin =
                todayLog?.remainingTimeLimitMinutes ??
                state.remainingTimeMinutesAllowed;
            final usedMin =
                todayLog?.usedMinutes ??
                (dailyLimit - remainingMin).clamp(0, dailyLimit);
            final double progressRatio = dailyLimit > 0
                ? (usedMin / dailyLimit).clamp(0.0, 1.0)
                : 0.0;
            final charLimit =
                todayLog?.dailyCharacterLimit ?? state.dailyCharacterLimit;
            final charRemaining =
                todayLog?.remainingCharacterLimit ??
                state.remainingCharacterLimit;

            return Container(
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0xFFFDE68A),
                  width: 1.4,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C000000),
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFFBEB),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.timer_rounded,
                                color: Color(0xFFD97706),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Thời Gian Hoạt Động Hôm Nay',
                                    style: AppTypography.headlineSm(
                                      color: AppColors.onSurface,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    todayLog != null
                                        ? 'Đã dùng ${todayLog.formattedDuration} • Còn lại $remainingMin/$dailyLimit phút'
                                        : 'Còn lại $remainingMin/$dailyLimit phút hôm nay',
                                    style: AppTypography.bodySm(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            DailyUsageHistorySheet.show(context, state),
                        icon: const Icon(Icons.history_rounded, size: 17),
                        label: const Text('Nhật ký'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progressRatio,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFFEF3C7),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        remainingMin <= 5
                            ? const Color(0xFFEF4444)
                            : const Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _usagePill(
                        Icons.palette_outlined,
                        'Tạo nhân vật hôm nay: còn $charRemaining/$charLimit lượt',
                        const Color(0xFF7C3AED),
                        const Color(0xFFF5F3FF),
                      ),
                      _usagePill(
                        Icons.auto_stories_outlined,
                        'Truyện đọc hôm nay: ${todayLog?.storyReadCount ?? 0}',
                        const Color(0xFF0284C7),
                        const Color(0xFFF0F9FF),
                      ),
                      if (summary != null)
                        _usagePill(
                          Icons.calendar_month_outlined,
                          '${summary.totalActiveDays} ngày • TB ${summary.averageDailyDurationMinutes.toStringAsFixed(1)}p/ngày',
                          const Color(0xFF047857),
                          const Color(0xFFECFDF5),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),

        // 2. The Bo Suu Tap Huy Hieu Kham Pha Cua Be
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.3),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C000000),
                offset: Offset(0, 3),
                blurRadius: 6,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Huy Hiệu Khám Phá Của Bé',
                    style: AppTypography.headlineSm(
                      color: AppColors.onSurface,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${[
                        completedStoriesCount >= 1,
                        state.visibleCharacters.isNotEmpty,
                        totalCorrectAnswers >= 1,
                        totalVocabulary >= 6,
                      ].where((b) => b).length}/4 Huy hiệu',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Column(
                children: [
                  _buildBadgeCard(
                    icon: Icons.explore_rounded,
                    title: 'Nhà Thám Hiểm Nhí',
                    desc: 'Đọc và hoàn thành câu chuyện đầu tiên',
                    isUnlocked: completedStoriesCount >= 1,
                    activeColor: const Color(0xFF0284C7),
                    activeBg: const Color(0xFFF0F9FF),
                  ),
                  const SizedBox(height: 10),
                  _buildBadgeCard(
                    icon: Icons.palette_rounded,
                    title: 'Hiệp Sĩ Sáng Tạo',
                    desc: 'Vẽ tranh và tạo hình bạn 3D đầu tiên',
                    isUnlocked: state.visibleCharacters.isNotEmpty,
                    activeColor: const Color(0xFFD97706),
                    activeBg: const Color(0xFFFFFBEB),
                  ),
                  const SizedBox(height: 10),
                  _buildBadgeCard(
                    icon: Icons.psychology_rounded,
                    title: 'Thần Đồng Câu Đố',
                    desc: 'Vượt qua các câu hỏi đố vui sau câu chuyện',
                    isUnlocked: totalCorrectAnswers >= 1,
                    activeColor: const Color(0xFF7C3AED),
                    activeBg: const Color(0xFFF5F3FF),
                  ),
                  const SizedBox(height: 10),
                  _buildBadgeCard(
                    icon: Icons.auto_stories_rounded,
                    title: 'Kho Từ Vựng Nhí',
                    desc: 'Tích lũy từ 6 từ vựng mới qua các bài học',
                    isUnlocked: totalVocabulary >= 6,
                    activeColor: const Color(0xFF16A34A),
                    activeBg: const Color(0xFFF0FDF4),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sheet xem danh sach tat ca cac tu vung be da hoc kem phat am va giai nghia
class _LearnedVocabulariesSheet extends StatefulWidget {
  final List<VocabularyTemplate> vocabularies;
  final AppState appState;
  final String? childProfileId;
  final String? authToken;

  const _LearnedVocabulariesSheet({
    required this.vocabularies,
    required this.appState,
    this.childProfileId,
    this.authToken,
  });

  @override
  State<_LearnedVocabulariesSheet> createState() =>
      _LearnedVocabulariesSheetState();
}

class _LearnedVocabulariesSheetState extends State<_LearnedVocabulariesSheet> {
  AudioPlayer? _audioPlayer;
  String? _currentlyPlayingId;
  late List<VocabularyTemplate> _vocabs;

  @override
  void initState() {
    super.initState();
    _vocabs = List<VocabularyTemplate>.from(widget.vocabularies);
    _audioPlayer = AudioPlayer();
    _audioPlayer?.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() => _currentlyPlayingId = null);
      }
    });
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }

  Future<void> _playVocabAudio(int index, VocabularyTemplate vocab) async {
    if (!vocab.hasValidAudio) return;
    try {
      if (_currentlyPlayingId == vocab.id) {
        await _audioPlayer?.stop();
        if (mounted) setState(() => _currentlyPlayingId = null);
        return;
      }
      setState(() => _currentlyPlayingId = vocab.id);
      await _audioPlayer?.stop();
      await _audioPlayer?.play(UrlSource(vocab.fullAudioUrl));

      if (AppConfig.isValidUuid(vocab.id)) {
        final updated = await VocabularyService.recordVocabularyListen(
          vocabularyTemplateId: vocab.id,
          childProfileId: widget.childProfileId,
          token: widget.authToken,
        );
        if (mounted && updated != null && index >= 0 && index < _vocabs.length) {
          setState(() {
            _vocabs[index] = updated.mergeWith(_vocabs[index]);
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _currentlyPlayingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    final vocabs = _vocabs;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final masteredCount = vocabs.where((v) => v.isMastered).length;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 740 : double.infinity,
          maxHeight: maxHeight,
        ),
        child: Container(
          width: isTablet ? 740 : double.infinity,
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
              // Thanh kéo drag handle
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

              // Header Banner với màu sắc tươi sáng & huy hiệu
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE0F2FE), Color(0xFFFEF3C7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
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
                        border: Border.all(color: const Color(0xFFFCD34D), width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x15F59E0B),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.auto_stories_rounded,
                          color: Color(0xFFD97706),
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'Sổ Tay Từ Vựng',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.stars_rounded,
                                color: Color(0xFFF59E0B),
                                size: 18,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Các từ bé đã học khi đọc truyện',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF475569),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          // Chips thống kê nhanh + Nút Ôn tập nhanh
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: const Color(0xFF7DD3FC)),
                                ),
                                child: Text(
                                  '${vocabs.length} từ',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                              if (vocabs.isNotEmpty)
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      _audioPlayer?.stop();
                                      if (mounted) {
                                        setState(() => _currentlyPlayingId = null);
                                      }
                                      VocabMiniQuizDialog.show(
                                        context,
                                        vocabularies: _vocabs,
                                        appState: widget.appState,
                                        onVocabUpdated: (updated) {
                                          if (!mounted) return;
                                          final idx = _vocabs.indexWhere(
                                            (v) =>
                                                (v.id.isNotEmpty &&
                                                    v.id == updated.id) ||
                                                v.word.trim().toLowerCase() ==
                                                    updated.word
                                                        .trim()
                                                        .toLowerCase(),
                                          );
                                          if (idx != -1) {
                                            setState(() {
                                              _vocabs[idx] =
                                                  updated.mergeWith(_vocabs[idx]);
                                            });
                                          }
                                        },
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF0284C7),
                                            Color(0xFF0EA5E9),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(999),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x330284C7),
                                            offset: Offset(0, 2),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.bolt_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Ôn tập nhanh',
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
                          color: Colors.white.withValues(alpha: 0.8),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, size: 20),
                      ),
                      color: Colors.black,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Content List
              Flexible(
                child: vocabs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFFDE68A), width: 3),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Image.asset(
                                  'assets/images/SketchTale_Mascot_Loading.webp',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.auto_stories_outlined,
                                    size: 40,
                                    color: Color(0xFFF59E0B),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Sổ tay phép thuật đang chờ bé!',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Khi đọc truyện, bé hãy bấm vào các từ vựng nổi bật màu vàng để lắng nghe phát âm và ghi nhớ vào cuốn sổ tay này nhé!',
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
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: vocabs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, index) {
                          final v = vocabs[index];
                          final isPlaying = _currentlyPlayingId == v.id;
                          final hasAudio = v.hasValidAudio;

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: v.isMastered
                                    ? const Color(0xFFFCD34D)
                                    : const Color(0xFFE2E8F0),
                                width: v.isMastered ? 1.8 : 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x08000000),
                                  offset: Offset(0, 4),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Hàng 1: Từ vựng + Nút phát âm + Trạng thái
                                Row(
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              v.word,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFF0F172A),
                                                letterSpacing: 0.2,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (v.wordEn != null && v.wordEn!.isNotEmpty) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEFF6FF),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                v.wordEn!,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF2563EB),
                                                ),
                                              ),
                                            ),
                                          ],
                                          if (v.ipa != null && v.ipa!.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              '/${v.ipa}/',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontStyle: FontStyle.italic,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                          if (hasAudio) ...[
                                            const SizedBox(width: 10),
                                            InkWell(
                                              onTap: () => _playVocabAudio(index, v),
                                              borderRadius: BorderRadius.circular(999),
                                              child: AnimatedContainer(
                                                duration: const Duration(milliseconds: 200),
                                                padding: const EdgeInsets.all(7),
                                                decoration: BoxDecoration(
                                                  color: isPlaying
                                                      ? const Color(0xFF0284C7)
                                                      : const Color(0xFFE0F2FE),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: isPlaying
                                                        ? const Color(0xFF0369A1)
                                                        : const Color(0xFFBAE6FD),
                                                    width: 1.2,
                                                  ),
                                                  boxShadow: isPlaying
                                                      ? [
                                                          const BoxShadow(
                                                            color: Color(0x330284C7),
                                                            blurRadius: 8,
                                                            offset: Offset(0, 2),
                                                          ),
                                                        ]
                                                      : null,
                                                ),
                                                child: Icon(
                                                  isPlaying
                                                      ? Icons.stop_rounded
                                                      : Icons.volume_up_rounded,
                                                  size: 17,
                                                  color: isPlaying
                                                      ? Colors.white
                                                      : const Color(0xFF0284C7),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),

                                    // Badge trạng thái
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: v.isMastered
                                            ? const Color(0xFFFEF3C7)
                                            : const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: v.isMastered
                                              ? const Color(0xFFFCD34D)
                                              : const Color(0xFF86EFAC),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            v.isMastered
                                                ? Icons.star_rounded
                                                : Icons.check_circle_rounded,
                                            size: 14,
                                            color: v.isMastered
                                                ? const Color(0xFFD97706)
                                                : const Color(0xFF16A34A),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            v.isMastered ? 'Thành thạo' : 'Đã hiểu',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: v.isMastered
                                                  ? const Color(0xFFB45309)
                                                  : const Color(0xFF15803D),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                  // Nghĩa từ vựng gọn gàng, dễ đọc cho bé
                                  const SizedBox(height: 8),
                                  Text(
                                    v.meaning,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF334155),
                                      height: 1.45,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (v.storyTitle != null &&
                                      v.storyTitle!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        v.storyTitle!,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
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
}
