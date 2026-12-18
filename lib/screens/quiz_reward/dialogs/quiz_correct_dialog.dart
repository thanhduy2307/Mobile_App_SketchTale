import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';

/// 🎉 Pop-up chúc mừng khi bé hoàn thành câu đố & về đích
/// Hiển thị linh vật vui nhộn và nút bấm chuyển thẳng về Thư Viện để đọc truyện khác
class QuizCorrectDialog extends StatefulWidget {
  final QuizQuestion quiz;
  final String celebrationMessage;
  final String? starsText;
  final int totalQuestions;
  final int correctCount;
  final int starsCount;
  final bool isLastQuestion;
  final VoidCallback onNext;
  final VoidCallback? onReplayStory;
  final VoidCallback? onReplayQuiz;

  const QuizCorrectDialog({
    super.key,
    required this.quiz,
    required this.celebrationMessage,
    this.starsText,
    this.totalQuestions = 1,
    this.correctCount = 1,
    this.starsCount = 3,
    required this.isLastQuestion,
    required this.onNext,
    this.onReplayStory,
    this.onReplayQuiz,
  });

  static Future<void> show(
    BuildContext context, {
    required QuizQuestion quiz,
    required String celebrationMessage,
    String? starsText,
    int totalQuestions = 1,
    int correctCount = 1,
    int starsCount = 3,
    required bool isLastQuestion,
    required VoidCallback onNext,
    VoidCallback? onReplayStory,
    VoidCallback? onReplayQuiz,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => QuizCorrectDialog(
        quiz: quiz,
        celebrationMessage: celebrationMessage,
        starsText: starsText,
        totalQuestions: totalQuestions,
        correctCount: correctCount,
        starsCount: starsCount,
        isLastQuestion: isLastQuestion,
        onNext: () {
          Navigator.of(ctx).pop();
          onNext();
        },
        onReplayStory: onReplayStory != null
            ? () {
                Navigator.of(ctx).pop();
                onReplayStory();
              }
            : null,
        onReplayQuiz: onReplayQuiz != null
            ? () {
                Navigator.of(ctx).pop();
                onReplayQuiz();
              }
            : null,
      ),
    );
  }

  @override
  State<QuizCorrectDialog> createState() => _QuizCorrectDialogState();
}

class _QuizCorrectDialogState extends State<QuizCorrectDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _bounceAnimation = Tween<double>(begin: 0.0, end: -10.0).animate(
      CurvedAnimation(
        parent: _bounceController,
        curve: Curves.easeInOutSine,
      ),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFFDE68A), width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x30000000),
              offset: Offset(0, 10),
              blurRadius: 26,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Linh vật nhảy múa ăn mừng
            AnimatedBuilder(
              animation: _bounceAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _bounceAnimation.value),
                  child: child,
                );
              },
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                      offset: const Offset(0, 6),
                      blurRadius: 16,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(8),
                child: Image.asset(
                  'assets/images/SketchTale_Mascot_Loading.webp',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/bobby-nhay.webp',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Hàng sao vinh danh
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final filled = i < widget.starsCount;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    Icons.star_rounded,
                    size: 38,
                    color: filled ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
                  ),
                );
              }),
            ),

            const SizedBox(height: 10),

            // Tiêu đề
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.celebration_rounded, color: Color(0xFFD97706), size: 24),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Bé Đã Hoàn Thành Bài Quiz!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF92400E),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Huy hiệu số câu đúng
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Text(
                'Bé trả lời đúng: ${widget.correctCount} / ${widget.totalQuestions} câu',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF15803D),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Lời chúc mừng
            Text(
              widget.celebrationMessage.isNotEmpty
                  ? widget.celebrationMessage
                  : 'Bé thật thông minh và chăm chỉ!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.45,
                color: AppColors.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 20),

            // Nút 1: LÀM LẠI BÀI QUIZ (nếu có callback onReplayQuiz)
            if (widget.onReplayQuiz != null) ...[
              Squishy3DButton(
                onPressed: widget.onReplayQuiz!,
                height: 50,
                depth: 4.0,
                backgroundColor: const Color(0xFF0284C7),
                bevelColor: const Color(0xFF0369A1),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.replay_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'LÀM LẠI BÀI QUIZ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Nút 2: "ĐỌC TRUYỆN KHÁC" (khi là câu cuối) hoặc "CÂU TIẾP THEO"
            Squishy3DButton(
              onPressed: widget.onNext,
              height: 50,
              depth: 4.0,
              backgroundColor: const Color(0xFFF59E0B),
              bevelColor: const Color(0xFFD97706),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.isLastQuestion
                        ? Icons.auto_stories_rounded
                        : Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.isLastQuestion ? 'ĐỌC TRUYỆN KHÁC' : 'CÂU TIẾP THEO',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),

            if (widget.isLastQuestion) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  if (widget.onReplayStory != null) {
                    widget.onReplayStory!();
                  } else {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(true);
                  }
                },
                child: const Text(
                  'Xem lại truyện vừa đọc',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
