import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Thanh điều khiển Audio thu gọn (1 hàng ngang) nằm ở cột phải màn hình Đọc Truyện.
/// Gồm: Nút chính "Nghe Kể" (Play/Pause), nút lùi "5s", thời gian hiện tại (00:00),
/// thanh kéo tiến độ (Slider) và tổng thời gian (00:57).
class StoryAudioPlayerCard extends StatefulWidget {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final VoidCallback onTogglePlay;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onRewind5s;
  final String narratorName;
  final String? audioUrl;

  const StoryAudioPlayerCard({
    super.key,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onRewind5s,
    this.narratorName = 'Chú Gấu Pô',
    this.audioUrl,
  });

  @override
  State<StoryAudioPlayerCard> createState() => _StoryAudioPlayerCardState();
}

class _StoryAudioPlayerCardState extends State<StoryAudioPlayerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posMs = widget.position.inMilliseconds.toDouble();
    final durMs = widget.duration.inMilliseconds > 0
        ? widget.duration.inMilliseconds.toDouble()
        : 57000.0;
    final clampedPos = posMs.clamp(0.0, durMs);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.isPlaying
              ? const [Color(0xFFE0F2FE), Color(0xFFBAE6FD)]
              : const [Color(0xFFFFFDF8), Color(0xFFF1F5F9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: widget.isPlaying
              ? const Color(0xFF0284C7)
              : const Color(0xFFE2E8F0),
          width: widget.isPlaying ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.isPlaying
                ? const Color(0x240284C7)
                : const Color(0x0F001050),
            offset: const Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Nút chính "Nghe Kể" / "Tạm Dừng" (Play/Pause)
          Squishy3DButton(
            onPressed: widget.onTogglePlay,
            height: 44,
            depth: 3.5,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            backgroundColor: widget.isPlaying
                ? AppColors.tertiary
                : const Color(0xFF0284C7),
            bevelColor: widget.isPlaying
                ? const Color(0xFF841630)
                : const Color(0xFF0369A1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.isPlaying ? 'Tạm Dừng' : 'Nghe Kể',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // 2. Nút lùi "5s"
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: widget.onRewind5s,
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFBAE6FD),
                    width: 1.4,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.replay_5_rounded,
                      size: 19,
                      color: Color(0xFF0284C7),
                    ),
                    SizedBox(width: 3),
                    Text(
                      '5s',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // 3. Thời gian hiện tại (00:00)
          Text(
            _formatDuration(widget.position),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),

          // 4. Thanh kéo tiến độ (Slider)
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFF0284C7),
                inactiveTrackColor: const Color(0xFFCBD5E1),
                thumbColor: const Color(0xFF0284C7),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                trackHeight: 5,
              ),
              child: Slider(
                value: clampedPos,
                min: 0.0,
                max: durMs,
                onChanged: (val) {
                  widget.onSeek(Duration(milliseconds: val.round()));
                },
              ),
            ),
          ),

          // 5. Tổng thời gian (00:57)
          Text(
            _formatDuration(Duration(milliseconds: durMs.round())),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
