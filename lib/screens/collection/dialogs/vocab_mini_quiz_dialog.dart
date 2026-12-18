import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/responsive.dart';

/// Mini-Quiz "Ôn tập nhanh" từ vựng trong Sổ Tay Từ Vựng
/// Kết nối trực tiếp POST /api/child-vocabulary-progresses/quiz-attempt
class VocabMiniQuizDialog extends StatefulWidget {
  final List<VocabularyTemplate> vocabularies;
  final AppState appState;
  final ValueChanged<VocabularyTemplate>? onVocabUpdated;

  const VocabMiniQuizDialog({
    super.key,
    required this.vocabularies,
    required this.appState,
    this.onVocabUpdated,
  });

  static Future<void> show(
    BuildContext context, {
    required List<VocabularyTemplate> vocabularies,
    required AppState appState,
    ValueChanged<VocabularyTemplate>? onVocabUpdated,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => VocabMiniQuizDialog(
        vocabularies: vocabularies,
        appState: appState,
        onVocabUpdated: onVocabUpdated,
      ),
    );
  }

  @override
  State<VocabMiniQuizDialog> createState() => _VocabMiniQuizDialogState();
}

class _VocabQuizItem {
  final VocabularyTemplate vocab;
  final List<String> options;
  final int correctIndex;

  const _VocabQuizItem({
    required this.vocab,
    required this.options,
    required this.correctIndex,
  });
}

class _VocabMiniQuizDialogState extends State<VocabMiniQuizDialog> {
  static const List<String> _fallbackDistractors = [
    'chạy nhảy thật nhanh và vui vẻ',
    'ngủ say giấc dưới bầu trời đầy sao',
    'chia sẻ đồ chơi và giúp đỡ bạn bè',
    'khám phá khu rừng cổ tích kỳ diệu',
    'hát vang bài ca dưới ánh nắng mai',
    'vẽ nên những bức tranh rực rỡ sắc màu',
  ];

  final Random _random = Random();
  late List<_VocabQuizItem> _items;
  int _currentIndex = 0;
  int? _selectedOptionIndex;
  int _correctCount = 0;
  int _newlyMasteredCount = 0;
  bool _justMasteredCurrent = false;
  bool _isCompleted = false;

  AudioPlayer? _audioPlayer;
  bool _isPlayingAudio = false;
  Timer? _autoNextTimer;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _audioPlayer?.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlayingAudio = false);
    });
    _buildQuizSession();
  }

  @override
  void dispose() {
    _autoNextTimer?.cancel();
    _audioPlayer?.dispose();
    super.dispose();
  }

  void _buildQuizSession() {
    _autoNextTimer?.cancel();
    final valid = widget.vocabularies
        .where((v) => v.word.trim().isNotEmpty && v.meaning.trim().isNotEmpty)
        .toList();

    // Ưu tiên từ chưa thành thạo lên trước, trộn ngẫu nhiên trong từng nhóm
    final unmastered = valid.where((v) => !v.isMastered).toList()..shuffle(_random);
    final mastered = valid.where((v) => v.isMastered).toList()..shuffle(_random);
    final ordered = [...unmastered, ...mastered].take(8).toList();

    final allMeanings = valid
        .map((v) => v.meaning.trim())
        .where((m) => m.isNotEmpty)
        .toSet()
        .toList();

    _items = ordered.map((target) {
      final correctMeaning = target.meaning.trim();
      final distractors = allMeanings
          .where((m) => m.toLowerCase() != correctMeaning.toLowerCase())
          .toList()
        ..shuffle(_random);

      final pickedDistractors = <String>[];
      for (final d in distractors) {
        if (pickedDistractors.length >= 2) break;
        pickedDistractors.add(d);
      }

      if (pickedDistractors.length < 2) {
        final fallbacks = List<String>.from(_fallbackDistractors)..shuffle(_random);
        for (final fb in fallbacks) {
          if (pickedDistractors.length >= 2) break;
          if (fb.toLowerCase() != correctMeaning.toLowerCase() &&
              !pickedDistractors.any((p) => p.toLowerCase() == fb.toLowerCase())) {
            pickedDistractors.add(fb);
          }
        }
      }

      final options = <String>[correctMeaning, ...pickedDistractors]
        ..shuffle(_random);
      final correctIndex = options.indexOf(correctMeaning);

      return _VocabQuizItem(
        vocab: target,
        options: options,
        correctIndex: correctIndex,
      );
    }).toList();

    _currentIndex = 0;
    _selectedOptionIndex = null;
    _correctCount = 0;
    _newlyMasteredCount = 0;
    _justMasteredCurrent = false;
    _isCompleted = false;
  }

  Future<void> _playCurrentAudio() async {
    if (_items.isEmpty || _currentIndex >= _items.length) return;
    final vocab = _items[_currentIndex].vocab;
    if (!vocab.hasValidAudio) return;
    try {
      if (_isPlayingAudio) {
        await _audioPlayer?.stop();
        if (mounted) setState(() => _isPlayingAudio = false);
        return;
      }
      setState(() => _isPlayingAudio = true);
      await _audioPlayer?.stop();
      await _audioPlayer?.play(UrlSource(vocab.fullAudioUrl));
      widget.appState.recordVocabularyListen(vocab);
    } catch (_) {
      if (mounted) setState(() => _isPlayingAudio = false);
    }
  }

  Future<void> _handleSelectOption(int index) async {
    if (_selectedOptionIndex != null || _isCompleted) return;
    final item = _items[_currentIndex];
    final isCorrect = (index == item.correctIndex);

    setState(() {
      _selectedOptionIndex = index;
      _justMasteredCurrent = false;
      if (isCorrect) {
        _correctCount++;
      }
    });

    // Gọi POST /api/child-vocabulary-progresses/mark-learned lên BE khi bé trả lời đúng
    final wasLearnedBefore = item.vocab.isLearned;
    if (isCorrect) {
      widget.appState
          .markVocabularyLearnedRemote(item.vocab, isLearned: true)
          .then((updated) {
        if (updated != null) {
          widget.onVocabUpdated?.call(updated);
          if (!wasLearnedBefore && updated.isLearned && mounted) {
            setState(() {
              _newlyMasteredCount++;
              _justMasteredCurrent = true;
            });
          }
        }
      });
    }

    // Tự động chuyển sang câu kế hoặc màn tổng kết sau 1.8 giây
    _autoNextTimer?.cancel();
    _autoNextTimer = Timer(const Duration(milliseconds: 1800), _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    _autoNextTimer?.cancel();
    _audioPlayer?.stop();
    setState(() {
      _isPlayingAudio = false;
      if (_currentIndex < _items.length - 1) {
        _currentIndex++;
        _selectedOptionIndex = null;
        _justMasteredCurrent = false;
      } else {
        _isCompleted = true;
      }
    });
  }

  int get _starsCount {
    if (_items.isEmpty) return 3;
    final ratio = _correctCount / _items.length;
    if (ratio >= 0.99) return 3;
    if (ratio >= 0.5) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 580 : 440,
        ),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0xFFBAE6FD), width: 2.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x28001050),
                offset: Offset(0, 12),
                blurRadius: 30,
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: _items.isEmpty
                ? _buildEmptyState()
                : (_isCompleted ? _buildSummaryView() : _buildQuestionView()),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.auto_stories_rounded, size: 48, color: Color(0xFF0284C7)),
        const SizedBox(height: 12),
        const Text(
          'Bé chưa có từ vựng nào để ôn tập!',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Squishy3DButton(
          onPressed: () => Navigator.of(context).pop(),
          height: 46,
          backgroundColor: const Color(0xFF0284C7),
          bevelColor: const Color(0xFF0369A1),
          child: const Center(
            child: Text(
              'ĐÓNG',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionView() {
    final item = _items[_currentIndex];
    final total = _items.length;
    final hasAnswered = _selectedOptionIndex != null;
    final completedSteps = _currentIndex + (hasAnswered ? 1 : 0);
    final progress = (completedSteps / total).clamp(0.0, 1.0);
    final isUserCorrect =
        hasAnswered && _selectedOptionIndex == item.correctIndex;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top bar: Tiêu đề + Số câu + Nút đóng
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF7DD3FC)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bolt_rounded, size: 16, color: Color(0xFF0284C7)),
                  SizedBox(width: 4),
                  Text(
                    'Ôn Tập Từ Vựng',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0369A1),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              'Câu ${_currentIndex + 1} / $total',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0284C7),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, size: 22),
              color: Colors.black,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Thanh tiến độ chạy mượt 100% khi trả lời câu cuối
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 10,
            color: const Color(0xFFE2E8F0),
            child: LayoutBuilder(
              builder: (ctx, c) => Align(
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  width: c.maxWidth * progress,
                  height: 10,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF38BDF8), Color(0xFF10B981)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),

        // Thẻ từ vựng câu hỏi
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFBEB), Color(0xFFF0F9FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
          ),
          child: Column(
            children: [
              const Text(
                'Từ này có nghĩa là gì nhỉ?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      item.vocab.word,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  if (item.vocab.hasValidAudio) ...[
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: _playCurrentAudio,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _isPlayingAudio
                              ? const Color(0xFF0284C7)
                              : const Color(0xFFE0F2FE),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF7DD3FC)),
                        ),
                        child: Icon(
                          _isPlayingAudio
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                          size: 20,
                          color: _isPlayingAudio
                              ? Colors.white
                              : const Color(0xFF0284C7),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (item.vocab.wordEn != null && item.vocab.wordEn!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.vocab.wordEn!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Danh sách 3 đáp án
        for (int i = 0; i < item.options.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildOptionTile(item, i),
        ],

        // Thông báo phản hồi & lên sao Thành thạo
        if (hasAnswered) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isUserCorrect
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isUserCorrect
                    ? const Color(0xFFA7F3D0)
                    : const Color(0xFFFDE68A),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isUserCorrect
                      ? Icons.emoji_emotions_rounded
                      : Icons.lightbulb_rounded,
                  color: isUserCorrect
                      ? const Color(0xFF059669)
                      : const Color(0xFFD97706),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _justMasteredCurrent
                        ? '⭐ Tuyệt vời! Bé vừa đạt Thành thạo từ "${item.vocab.word}"!'
                        : (isUserCorrect
                            ? 'Giỏi lắm! Bé nhớ nghĩa từ này rất chính xác!'
                            : 'Ô màu xanh mới là nghĩa đúng nè bé ơi, nhớ nhé!'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isUserCorrect
                          ? const Color(0xFF065F46)
                          : const Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOptionTile(_VocabQuizItem item, int index) {
    final hasAnswered = _selectedOptionIndex != null;
    final isSelected = _selectedOptionIndex == index;
    final isCorrect = index == item.correctIndex;
    const letters = ['A', 'B', 'C', 'D'];

    Color bgColor = const Color(0xFFF8FAFC);
    Color borderColor = const Color(0xFFE2E8F0);
    Color textColor = const Color(0xFF1E293B);
    Color badgeBg = const Color(0xFFFEF3C7);
    Color badgeText = const Color(0xFF92400E);

    if (hasAnswered) {
      if (isCorrect) {
        bgColor = const Color(0xFFD1FAE5);
        borderColor = const Color(0xFF10B981);
        textColor = const Color(0xFF065F46);
        badgeBg = const Color(0xFF10B981);
        badgeText = Colors.white;
      } else if (isSelected) {
        bgColor = const Color(0xFFFEE2E2);
        borderColor = const Color(0xFFEF4444);
        textColor = const Color(0xFF991B1B);
        badgeBg = const Color(0xFFEF4444);
        badgeText = Colors.white;
      } else {
        textColor = const Color(0xFF94A3B8);
        badgeBg = const Color(0xFFE2E8F0);
        badgeText = const Color(0xFF94A3B8);
      }
    }

    return InkWell(
      onTap: hasAnswered ? null : () => _handleSelectOption(index),
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1.8),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: hasAnswered && isCorrect
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                    : (hasAnswered && isSelected
                        ? const Icon(Icons.close_rounded, color: Colors.white, size: 18)
                        : Text(
                            letters[index % letters.length],
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: badgeText,
                            ),
                          )),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.options[index],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryView() {
    final total = _items.length;
    final stars = _starsCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
            ),
          ),
          padding: const EdgeInsets.all(10),
          child: Image.asset(
            'assets/images/SketchTale_Mascot_Loading.webp',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.emoji_events_rounded,
              size: 42,
              color: Color(0xFFD97706),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                Icons.star_rounded,
                size: 38,
                color: i < stars
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFE2E8F0),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        const Text(
          'Hoàn Thành Ôn Tập Từ Vựng!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFF86EFAC)),
          ),
          child: Text(
            'Bé nhớ đúng: $_correctCount / $total từ',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF15803D),
            ),
          ),
        ),
        if (_newlyMasteredCount > 0) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Text(
              '⭐ Bé vừa thành thạo thêm $_newlyMasteredCount từ mới!',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFFB45309),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Squishy3DButton(
          onPressed: () {
            setState(() {
              _buildQuizSession();
            });
          },
          height: 48,
          depth: 4,
          backgroundColor: const Color(0xFF0284C7),
          bevelColor: const Color(0xFF0369A1),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.replay_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                'ÔN TẬP LẠI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Squishy3DButton(
          onPressed: () => Navigator.of(context).pop(),
          height: 48,
          depth: 4,
          backgroundColor: const Color(0xFFF59E0B),
          bevelColor: const Color(0xFFD97706),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.menu_book_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                'VỀ SỔ TAY TỪ VỰNG',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
