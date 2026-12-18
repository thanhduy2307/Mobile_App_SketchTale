import 'package:flutter/material.dart';
import '../../models/models.dart';
import 'story_text_card.dart';

class _SubtitleChunk {
  final List<StoryWordToken> tokens;
  final double startPct;
  final double endPct;

  const _SubtitleChunk({
    required this.tokens,
    required this.startPct,
    required this.endPct,
  });
}

/// Thanh phụ đề chạy bên dưới màn hình Fullscreen chuẩn theo phong cách Content Manager (CM)
class StoryFullscreenSubtitleBar extends StatelessWidget {
  final String textContent;
  final String? englishSubtitle;
  final bool showEnglish;
  final Duration? audioPosition;
  final Duration? audioDuration;
  final bool isPlayingAudio;
  final List<VocabularyTemplate> vocabularies;
  final Set<String> learnedVocabIds;
  final ValueChanged<VocabularyTemplate>? onVocabTap;

  const StoryFullscreenSubtitleBar({
    super.key,
    required this.textContent,
    this.englishSubtitle,
    this.showEnglish = false,
    this.audioPosition,
    this.audioDuration,
    this.isPlayingAudio = false,
    this.vocabularies = const [],
    this.learnedVocabIds = const {},
    this.onVocabTap,
  });

  String _cleanWord(String s) {
    return s
        .replaceAll(RegExp(r'[.,!?:;"“”‘’\(\)\[\]\{\}]'), '')
        .trim()
        .toLowerCase();
  }

  List<_SubtitleChunk> _buildChunks(String rawText) {
    final paragraphs = parseStoryWordTokens(rawText);
    final allTokens = <StoryWordToken>[];
    for (final p in paragraphs) {
      allTokens.addAll(p.words);
    }
    if (allTokens.isEmpty) return const [];

    final chunks = <_SubtitleChunk>[];
    var current = <StoryWordToken>[];
    for (final token in allTokens) {
      current.add(token);
      final endsSentence = token.text.endsWith('.') ||
          token.text.endsWith('!') ||
          token.text.endsWith('?');
      if (endsSentence || current.length >= 14) {
        chunks.add(
          _SubtitleChunk(
            tokens: List<StoryWordToken>.from(current),
            startPct: current.first.startPct,
            endPct: current.last.endPct,
          ),
        );
        current = [];
      }
    }
    if (current.isNotEmpty) {
      chunks.add(
        _SubtitleChunk(
          tokens: current,
          startPct: current.first.startPct,
          endPct: current.last.endPct,
        ),
      );
    }
    return chunks;
  }

  VocabularyTemplate? _matchVocabAt(
    List<StoryWordToken> tokens,
    int index,
    List<VocabularyTemplate> sortedVocabs,
  ) {
    for (final v in sortedVocabs) {
      final vWords = v.word
          .trim()
          .split(RegExp(r'\s+'))
          .map(_cleanWord)
          .where((w) => w.isNotEmpty)
          .toList();
      if (vWords.isEmpty || index + vWords.length > tokens.length) continue;

      bool match = true;
      for (int k = 0; k < vWords.length; k++) {
        if (_cleanWord(tokens[index + k].text) != vWords[k]) {
          match = false;
          break;
        }
      }
      if (match) return v;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final clean = textContent.trim();
    if (clean.isEmpty ||
        clean.toLowerCase() == 'string' ||
        clean.toLowerCase() == 'null') {
      return const SizedBox.shrink();
    }

    final chunks = _buildChunks(clean);
    if (chunks.isEmpty) return const SizedBox.shrink();

    final pos = audioPosition ?? Duration.zero;
    final dur = audioDuration ?? Duration.zero;
    final hasValidDur = dur > Duration.zero;
    final progress = hasValidDur
        ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final isReadAlongActive =
        hasValidDur && (isPlayingAudio || (pos > Duration.zero && progress < 0.99));

    int activeChunkIndex = 0;
    if (isReadAlongActive) {
      for (int i = 0; i < chunks.length; i++) {
        if (progress >= chunks[i].startPct && progress <= chunks[i].endPct) {
          activeChunkIndex = i;
          break;
        }
        if (progress > chunks[i].endPct) {
          activeChunkIndex = i;
        }
      }
    }

    final activeChunk = chunks[activeChunkIndex];
    final sortedVocabs = List<VocabularyTemplate>.from(vocabularies)
      ..sort((a, b) {
        final ac = a.word.trim().split(RegExp(r'\s+')).length;
        final bc = b.word.trim().split(RegExp(r'\s+')).length;
        return bc.compareTo(ac);
      });

    final spans = <InlineSpan>[];
    int i = 0;
    while (i < activeChunk.tokens.length) {
      final matchedVocab = _matchVocabAt(activeChunk.tokens, i, sortedVocabs);
      if (matchedVocab != null) {
        final vCount = matchedVocab.word.trim().split(RegExp(r'\s+')).length;
        final subTokens = activeChunk.tokens.sublist(i, i + vCount);
        final text = subTokens.map((t) => t.text).join(' ');
        final trailing = subTokens.last.trailingSpace;
        final isSpoken = isReadAlongActive && progress >= subTokens.first.startPct;
        final isLearned = learnedVocabIds.contains(matchedVocab.id) ||
            learnedVocabIds.contains(matchedVocab.id.toLowerCase()) ||
            learnedVocabIds.contains(matchedVocab.word.trim().toLowerCase());

        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onVocabTap == null ? null : () => onVocabTap!(matchedVocab),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isLearned
                      ? const Color(0xFF16A34A).withValues(alpha: 0.35)
                      : (isSpoken
                          ? const Color(0xFFFACC15).withValues(alpha: 0.35)
                          : const Color(0xFFEA580C).withValues(alpha: 0.42)),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: isLearned
                        ? const Color(0xFF86EFAC)
                        : (isSpoken
                            ? const Color(0xFFFDE047)
                            : const Color(0xFFFDBA74)),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    color: isLearned
                        ? const Color(0xFFDCFCE7)
                        : (isSpoken
                            ? const Color(0xFFFEF9C3)
                            : const Color(0xFFFFEDD5)),
                    fontWeight: FontWeight.w900,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
        );
        if (trailing.isNotEmpty) {
          spans.add(TextSpan(text: trailing));
        }
        i += vCount;
      } else {
        final token = activeChunk.tokens[i];
        final isSpoken = isReadAlongActive && progress >= token.startPct;
        spans.add(
          TextSpan(
            text: '${token.text}${token.trailingSpace}',
            style: TextStyle(
              color: isSpoken ? const Color(0xFFFDE047) : Colors.white,
              fontWeight: isSpoken ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        );
        i++;
      }
    }

    return Container(
      constraints: const BoxConstraints(maxWidth: 860),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Column(
          key: ValueKey('sub-chunk-$activeChunkIndex'),
          mainAxisSize: MainAxisSize.min,
          children: [
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  letterSpacing: 0.2,
                  shadows: [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                children: spans,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
