import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/reading_log_quiz.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/responsive.dart';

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

  void _showLearnedVocabulariesSheet(
    BuildContext context,
    List<VocabularyTemplate> vocabularies,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _LearnedVocabulariesSheet(vocabularies: vocabularies),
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

    final totalCorrectAnswers = correctAnswersCount ??
        quizHistory.fold<int>(
          0,
          (sum, q) {
            final count = q.totalCorrectAnswers > 0
                ? q.totalCorrectAnswers
                : q.answers.where((a) => a.isCorrect).length;
            return sum + count;
          },
        );

    // Danh sach tu vung da hoc tong hop tu controller va state
    final allVocabsMap = <String, VocabularyTemplate>{};
    for (final v in learnedVocabularies) {
      final key = v.id.isNotEmpty ? v.id : v.word.toLowerCase();
      allVocabsMap[key] = v;
    }
    for (final v in state.learnedVocabularies.values) {
      final key = v.id.isNotEmpty ? v.id : v.word.toLowerCase();
      allVocabsMap[key] = v;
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
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Thành Tích Học Tập & Khám Phá',
            style: AppTypography.headlineSm(color: AppColors.onSurface),
          ),
        ),

        // Grid 3 chi so thong ke tu API that (Truyen Da Doc | Cau Do Tra Loi Dung | Von Tu Vung)
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: isTablet ? 3 : 1,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: isTablet ? 1.65 : 2.2,
          children: [
            // O 1: Truyen da doc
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
            // O 2: Cau do tra loi dung (Du lieu that tu API /api/child-quiz-answers)
            _buildStatCard(
              context: context,
              icon: Icons.lightbulb_rounded,
              value: '$totalCorrectAnswers',
              label: 'Câu Đố Trả Lời Đúng',
              subtitle: 'Câu hỏi thông thái',
              iconColor: const Color(0xFF7C3AED),
              backgroundColor: const Color(0xFFF5F3FF),
              borderColor: const Color(0xFFDDD6FE),
            ),
            // O 3: Tu vung tich luy (Du lieu that tu API va tu be da danh dau khi doc)
            _buildStatCard(
              context: context,
              icon: Icons.spellcheck_rounded,
              value: '$totalVocabulary',
              label: 'Vốn Từ Vựng',
              subtitle: 'Từ ngữ mới học',
              iconColor: const Color(0xFF0284C7),
              backgroundColor: const Color(0xFFF0F9FF),
              borderColor: const Color(0xFFBAE6FD),
              badgeText: 'Xem sổ tay',
              onTap: () => _showLearnedVocabulariesSheet(context, effectiveVocabList),
            ),
          ],
        ),
        const SizedBox(height: 18),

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
                        state.characters.isNotEmpty,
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
                    isUnlocked: state.characters.isNotEmpty,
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

  const _LearnedVocabulariesSheet({
    required this.vocabularies,
  });

  @override
  State<_LearnedVocabulariesSheet> createState() =>
      _LearnedVocabulariesSheetState();
}

class _LearnedVocabulariesSheetState extends State<_LearnedVocabulariesSheet> {
  AudioPlayer? _audioPlayer;
  String? _currentlyPlayingId;

  @override
  void initState() {
    super.initState();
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

  Future<void> _playVocabAudio(VocabularyTemplate vocab) async {
    final audio = vocab.audioUrl;
    if (audio == null || audio.isEmpty) return;
    try {
      if (_currentlyPlayingId == vocab.id) {
        await _audioPlayer?.stop();
        if (mounted) setState(() => _currentlyPlayingId = null);
        return;
      }
      setState(() => _currentlyPlayingId = vocab.id);
      await _audioPlayer?.stop();
      await _audioPlayer?.play(UrlSource(vocab.fullAudioUrl));
    } catch (_) {
      if (mounted) setState(() => _currentlyPlayingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    final vocabs = widget.vocabularies;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
        maxWidth: 760,
      ),
      margin: EdgeInsets.symmetric(
        horizontal: isTablet ? (MediaQuery.of(context).size.width - 760) / 2 : 0,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppColors.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F9FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFBAE6FD)),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: Color(0xFF0284C7),
                      size: 24,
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
                          const Text(
                            'Sổ Tay Từ Vựng Của Bé',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${vocabs.length} từ',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Các từ ngữ kỳ diệu bé đã hiểu và ghi nhớ khi đọc truyện',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.onSurfaceVariant,
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: vocabs.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF0F9FF),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.auto_stories_outlined,
                                size: 36,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Sổ tay từ vựng đang chờ bé!',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Khi đọc truyện, bé hãy bấm vào các từ vựng được làm nổi bật màu vàng và chọn "Đánh dấu đã hiểu" để ghi nhớ vào đây nhé!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: vocabs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (ctx, index) {
                      final v = vocabs[index];
                      final isPlaying = _currentlyPlayingId == v.id;
                      final hasAudio = v.audioUrl != null && v.audioUrl!.isNotEmpty;

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Text(
                                        v.word,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      if (hasAudio) ...[
                                        const SizedBox(width: 8),
                                        InkWell(
                                          onTap: () => _playVocabAudio(v),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: isPlaying
                                                  ? const Color(0xFF0284C7)
                                                  : const Color(0xFFE0F2FE),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              isPlaying
                                                  ? Icons.stop_rounded
                                                  : Icons.volume_up_rounded,
                                              size: 16,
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: const Color(0xFF86EFAC),
                                    ),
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
                                        'Đã hiểu',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF15803D),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              v.meaning,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF334155),
                                height: 1.45,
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
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Truyện: ${v.storyTitle}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFB45309),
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
    );
  }
}
