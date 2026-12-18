import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';

/// Danh Sach Dap An Do Vui Linh Hoat & Safe-to-Fail UX (Khong Phat Khi Sai)
/// - Tu dong co gian chieu cao theo do dai dap an (1 tu den ca cau dai)
/// - Can giua, chu to ro, khoang cach 14-16px chong bam nham
/// - Chon sai: Rung lac ngang (shake), hien bieu tuong sai ben trai (khong hien ben phai),
///   khong khoa o dap an va tiep tuc nhac be neu be bam lai o do
/// - Chon dung: Nay len (bounce), doi sang mau xanh la tuoi, tu dong chuyen cau sau 1.5s
class QuizOptionsList extends StatefulWidget {
  final List<QuizOptionDetail> optionDetails;
  final int correctIndex;
  final Set<int> disabledIndices;
  final int? correctSelectedIndex;
  final ValueChanged<int> onSelectOption;
  final VoidCallback onAutoNext;
  final int? selectedIndex;
  final ValueChanged<String>? onPlayOptionSound;

  const QuizOptionsList({
    super.key,
    required this.optionDetails,
    required this.correctIndex,
    required this.disabledIndices,
    this.correctSelectedIndex,
    required this.onSelectOption,
    required this.onAutoNext,
    this.selectedIndex,
    this.onPlayOptionSound,
  });

  @override
  State<QuizOptionsList> createState() => _QuizOptionsListState();
}

class _QuizOptionsListState extends State<QuizOptionsList>
    with TickerProviderStateMixin {
  int? _answeredIndex;
  int? _shakingIndex;
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  int? _bouncingIndex;
  late final AnimationController _bounceController;
  late final Animation<double> _bounceAnimation;

  String? _mascotFeedbackMessage;
  Timer? _autoNextTimer;

  @override
  void initState() {
    super.initState();

    // Controller hiệu ứng rung lắc ngang (Shake Animation)
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 0.0, end: -10.0), weight: 1),
          TweenSequenceItem(tween: Tween(begin: -10.0, end: 10.0), weight: 2),
          TweenSequenceItem(tween: Tween(begin: 10.0, end: -7.0), weight: 2),
          TweenSequenceItem(tween: Tween(begin: -7.0, end: 7.0), weight: 2),
          TweenSequenceItem(tween: Tween(begin: 7.0, end: 0.0), weight: 1),
        ]).animate(
          CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut),
        );

    // Controller hiệu ứng nảy lên (Bounce Animation)
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _bounceAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 1),
          TweenSequenceItem(tween: Tween(begin: 1.08, end: 0.96), weight: 1),
          TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.0), weight: 1),
        ]).animate(
          CurvedAnimation(parent: _bounceController, curve: Curves.easeOut),
        );
  }

  @override
  void didUpdateWidget(covariant QuizOptionsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.correctIndex != widget.correctIndex ||
        oldWidget.optionDetails != widget.optionDetails) {
      _autoNextTimer?.cancel();
      _answeredIndex = null;
      _bouncingIndex = null;
      _shakingIndex = null;
      _mascotFeedbackMessage = null;
    }
  }

  @override
  void dispose() {
    _autoNextTimer?.cancel();
    _shakeController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _handleOptionTap(int index) {
    if (_answeredIndex != null) return; // Mỗi câu chỉ được trả lời 1 lần duy nhất!

    final isCorrect = (index == widget.correctIndex);

    setState(() {
      _answeredIndex = index;
      if (isCorrect) {
        _bouncingIndex = index;
        _shakingIndex = null;
        _mascotFeedbackMessage = 'Tuyệt vời! Bé chọn đúng rồi! 🎉';
      } else {
        _shakingIndex = index;
        _bouncingIndex = null;
        _mascotFeedbackMessage = 'Tiếc quá! Đáp án màu xanh mới chính xác nè bé ơi! Cùng cố gắng nhé!';
      }
    });

    if (isCorrect) {
      _bounceController.forward(from: 0.0);
    } else {
      _shakeController.forward(from: 0.0);
    }

    widget.onSelectOption(index);

    // Tự động chuyển sang câu tiếp theo sau 2.0s để bé nhìn thấy đáp án đúng
    _autoNextTimer?.cancel();
    _autoNextTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() {
          _bouncingIndex = null;
          _shakingIndex = null;
          _mascotFeedbackMessage = null;
          _answeredIndex = null;
        });
        widget.onAutoNext();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Danh sách các thẻ đáp án (tối thiểu 14px-16px giữa các thẻ)
        for (int i = 0; i < widget.optionDetails.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _buildOptionCard(i),
        ],

        // Khung thông điệp động viên từ Linh Vật khi bé chọn
        if (_mascotFeedbackMessage != null) ...[
          const SizedBox(height: 16),
          _buildMascotEncouragementBanner(),
        ],
      ],
    );
  }

  Widget _buildOptionCard(int index) {
    final opt = widget.optionDetails[index];
    final hasAnswered = (_answeredIndex != null);
    final isUserSelected = (_answeredIndex == index);
    final isCorrectOption = (index == widget.correctIndex);
    final isShaking = (_shakingIndex == index);
    final isBouncing = (_bouncingIndex == index);

    Color backgroundColor;
    Color borderColor;
    Color textColor;

    if (hasAnswered) {
      if (isCorrectOption) {
        // Đáp án đúng luôn hiện màu xanh lá rực rỡ để bé nhận biết
        backgroundColor = const Color(0xFFD1FAE5);
        borderColor = const Color(0xFF10B981);
        textColor = const Color(0xFF065F46);
      } else if (isUserSelected) {
        // Ô bé chọn sai: Hiện màu đỏ cảnh báo nhẹ
        backgroundColor = const Color(0xFFFEE2E2);
        borderColor = const Color(0xFFEF4444);
        textColor = const Color(0xFF991B1B);
      } else {
        // Các ô còn lại làm mờ nhẹ
        backgroundColor = const Color(0xFFF8FAFC);
        borderColor = const Color(0xFFE2E8F0);
        textColor = const Color(0xFF94A3B8);
      }
    } else {
      // Bình thường: Trắng kem với viền nổi
      backgroundColor = AppColors.surfaceContainerLowest;
      borderColor = const Color(0xFFE2E8F0);
      textColor = AppColors.onSurface;
    }

    Widget cardContent = Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: (hasAnswered && isCorrectOption)
                ? const Color(0x3510B981)
                : const Color(0x10001050),
            offset: const Offset(0, 4),
            blurRadius: (hasAnswered && isCorrectOption) ? 10 : 0,
          ),
        ],
      ),
      child: Row(
        children: [
          // Huy hiệu bên trái: Biểu tượng đúng/sai hoặc ký tự A, B, C, D
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: hasAnswered
                  ? (isCorrectOption
                      ? const Color(0xFF10B981)
                      : (isUserSelected
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFE2E8F0)))
                  : const Color(0xFFFEF3C7),
              border: Border.all(
                color: hasAnswered
                    ? (isCorrectOption
                        ? const Color(0xFF059669)
                        : (isUserSelected
                            ? const Color(0xFFDC2626)
                            : const Color(0xFFCBD5E1)))
                    : const Color(0xFFF59E0B),
                width: 1.5,
              ),
            ),
            child: Center(
              child: hasAnswered
                  ? (isCorrectOption
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 20,
                        )
                      : (isUserSelected
                          ? const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 20,
                            )
                          : Text(
                              opt.letter,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF94A3B8),
                              ),
                            )))
                  : Text(
                      opt.letter,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF92400E),
                      ),
                    ),
            ),
          ),

          const SizedBox(width: 14),

          // Nội dung chữ của đáp án (Căn giữa, tự co giãn theo chiều dài)
          Expanded(
            child: Text(
              opt.title.replaceAll(RegExp(r'^[A-D]\.\s*'), ''),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: textColor,
                height: 1.35,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          // Nhãn chỉ dẫn bên phải khi đã trả lời
          if (hasAnswered) ...[
            const SizedBox(width: 10),
            if (isCorrectOption)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isUserSelected ? const Color(0xFF10B981) : const Color(0xFF059669),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isUserSelected ? 'Chính xác! ⭐' : 'Đáp án đúng nè',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else if (isUserSelected)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Bé đã chọn',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              const SizedBox(width: 30),
          ] else
            const SizedBox(width: 50),
        ],
      ),
    );

    // Boc hieu ung Rung Lac Ngang (Shake) neu chon sai
    if (isShaking) {
      cardContent = AnimatedBuilder(
        animation: _shakeAnimation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_shakeAnimation.value, 0),
            child: child,
          );
        },
        child: cardContent,
      );
    }

    // Boc hieu ung Nay Len (Bounce) neu chon dung
    if (isBouncing) {
      cardContent = AnimatedBuilder(
        animation: _bounceAnimation,
        builder: (context, child) {
          return Transform.scale(scale: _bounceAnimation.value, child: child);
        },
        child: cardContent,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleOptionTap(index),
      child: cardContent,
    );
  }

  /// Banner linh vật hiện lên động viên bé khi chọn sai hoặc chúc mừng khi chọn đúng
  Widget _buildMascotEncouragementBanner() {
    final bool isCorrect = (widget.correctSelectedIndex != null);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isCorrect ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCorrect ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            offset: Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(shape: BoxShape.circle),
            child: Image.asset(
              'assets/images/SketchTale_Mascot_Loading.webp',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Image.asset(
                'assets/images/bobby-chinh-dien.webp',
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _mascotFeedbackMessage ?? '',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isCorrect
                    ? const Color(0xFF065F46)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
          if (isCorrect)
            const Text(
              '1.5s',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF059669),
              ),
            ),
        ],
      ),
    );
  }
}
