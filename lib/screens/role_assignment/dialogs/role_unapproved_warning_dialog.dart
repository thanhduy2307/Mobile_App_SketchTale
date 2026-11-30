import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

/// Hộp thoại thân thiện nhắc bé khi nhân vật đang chờ Ba Mẹ phê duyệt
class RoleUnapprovedWarningDialog extends StatefulWidget {
  final String charName;

  const RoleUnapprovedWarningDialog({super.key, required this.charName});

  static Future<void> show(BuildContext context, String charName) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => RoleUnapprovedWarningDialog(charName: charName),
    );
  }

  @override
  State<RoleUnapprovedWarningDialog> createState() =>
      _RoleUnapprovedWarningDialogState();
}

class _RoleUnapprovedWarningDialogState
    extends State<RoleUnapprovedWarningDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _bounceAnimation = Tween<double>(begin: 0.0, end: -8.0).animate(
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
        constraints: const BoxConstraints(maxWidth: 410),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF8),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFFCD34D), width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2EF59E0B),
              offset: Offset(0, 10),
              blurRadius: 28,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _bounceAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _bounceAnimation.value),
                  child: child,
                );
              },
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                          offset: const Offset(0, 6),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Image.asset(
                      'assets/images/SketchTale_Mascot_Loading.webp',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Image.asset(
                        'assets/images/bobby-chinh-dien.webp',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                      child: const Icon(
                        Icons.hourglass_top_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Chờ Ba Mẹ Duyệt Nhé!',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: Color(0xFF92400E),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(
                    color: Color(0xFF4B5563),
                    fontSize: 13.5,
                    height: 1.55,
                  ),
                  children: [
                    const TextSpan(text: 'Bạn nhỏ '),
                    TextSpan(
                      text: '"${widget.charName}"',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    const TextSpan(
                      text:
                          ' đang chờ Ba Mẹ duyệt.\n\nBé hãy nhờ Ba Mẹ duyệt bạn nhỏ trước khi mang bạn vào đóng vai trong truyện nhé!',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Squishy3DButton(
              onPressed: () => Navigator.of(context).pop(),
              height: 50,
              depth: 4,
              backgroundColor: const Color(0xFFF59E0B),
              bevelColor: const Color(0xFFD97706),
              child: const Center(
                child: Text(
                  'Dạ Vâng, Bé Đã Hiểu!',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
