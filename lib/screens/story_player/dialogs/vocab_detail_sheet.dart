import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../story_player_styles.dart';

/// BottomSheet: Xem chi tiet nghia tu vung, phat am that & danh dau da hieu
/// Tu dong goi API GET /api/story-vocabulary/{id} de dong bo chi tiet tu vung khi mo.
class VocabDetailSheet extends StatefulWidget {
  final VocabularyTemplate vocab;
  final bool isLearned;
  final VoidCallback? onMarkLearned;
  final void Function(String msg) onShowToast;
  final Future<VocabularyTemplate> Function(VocabularyTemplate vocab)? onInspectVocab;
  final ValueChanged<VocabularyTemplate>? onListenAudio;

  const VocabDetailSheet({
    super.key,
    required this.vocab,
    required this.isLearned,
    this.onMarkLearned,
    required this.onShowToast,
    this.onInspectVocab,
    this.onListenAudio,
  });

  static Future<void> show(
    BuildContext context, {
    required VocabularyTemplate vocab,
    required bool isLearned,
    VoidCallback? onMarkLearned,
    required void Function(String msg) onShowToast,
    Future<VocabularyTemplate> Function(VocabularyTemplate vocab)? onInspectVocab,
    ValueChanged<VocabularyTemplate>? onListenAudio,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      builder: (_) => VocabDetailSheet(
        vocab: vocab,
        isLearned: isLearned,
        onMarkLearned: onMarkLearned,
        onShowToast: onShowToast,
        onInspectVocab: onInspectVocab,
        onListenAudio: onListenAudio,
      ),
    );
  }

  @override
  State<VocabDetailSheet> createState() => _VocabDetailSheetState();
}

class _VocabDetailSheetState extends State<VocabDetailSheet> {
  late VocabularyTemplate _vocab;
  AudioPlayer? _audioPlayer;
  bool _isPlayingAudio = false;

  @override
  void initState() {
    super.initState();
    _vocab = widget.vocab;
    _audioPlayer = AudioPlayer();
    _audioPlayer?.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() => _isPlayingAudio = false);
      }
    });
    _loadLatestDetail();
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }

  Future<void> _loadLatestDetail() async {
    if (widget.onInspectVocab == null) return;
    final updated = await widget.onInspectVocab!(widget.vocab);
    if (mounted) {
      setState(() => _vocab = updated.mergeWith(_vocab));
    }
  }

  Future<void> _handlePlayAudio() async {
    final vocab = _vocab;
    if (_isPlayingAudio) {
      await _audioPlayer?.stop();
      if (mounted) setState(() => _isPlayingAudio = false);
      return;
    }

    // Ghi nhận lượt nghe lên Backend (POST /api/child-vocabulary-progresses/listen)
    widget.onListenAudio?.call(vocab);

    if (vocab.hasValidAudio) {
      try {
        if (mounted) setState(() => _isPlayingAudio = true);
        await _audioPlayer?.stop();
        await _audioPlayer?.play(UrlSource(vocab.fullAudioUrl));
      } catch (_) {
        if (mounted) setState(() => _isPlayingAudio = false);
        widget.onShowToast('Chú Gấu Pô phát âm: "${vocab.word}"');
      }
    } else {
      widget.onShowToast('Chú Gấu Pô phát âm: "${vocab.word}"');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vocab = _vocab;
    final isLearned = widget.isLearned;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: StoryPlayerStyles.bottomSheetDecoration,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: StoryPlayerStyles.sheetDragHandle),
          const SizedBox(height: 12),

          // Header: Badge Từ vựng & Nút đóng
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_stories_rounded,
                          size: 15,
                          color: Color(0xFFD97706),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Từ Vựng Kỳ Diệu Của Bé',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isLearned) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: Color(0xFF15803D),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Đã học',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Tên từ vựng & Nút phát âm
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vocab.word,
                      style: AppTypography.headlineLg(color: AppColors.onSurface),
                    ),
                    if ((vocab.wordEn != null && vocab.wordEn!.isNotEmpty) ||
                        (vocab.ipa != null && vocab.ipa!.isNotEmpty))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 8,
                          children: [
                            if (vocab.wordEn != null && vocab.wordEn!.isNotEmpty)
                              Text(
                                vocab.wordEn!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            if (vocab.ipa != null && vocab.ipa!.isNotEmpty)
                              Text(
                                '/${vocab.ipa}/',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _handlePlayAudio,
                tooltip: _isPlayingAudio ? 'Dừng phát âm' : 'Nghe phát âm',
                icon: Icon(
                  _isPlayingAudio
                      ? Icons.stop_circle_rounded
                      : Icons.volume_up_rounded,
                  color: _isPlayingAudio
                      ? const Color(0xFF0284C7)
                      : AppColors.primary,
                  size: 30,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Giải thích nghĩa
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.outline.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Giải thích nghĩa:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  vocab.meaning,
                  style: AppTypography.bodyMd(color: AppColors.onSurface),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
