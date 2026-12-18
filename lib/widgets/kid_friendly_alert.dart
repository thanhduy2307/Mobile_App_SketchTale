import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum KidAlertType {
  info,
  success,
  warning,
  error,
}

/// Hệ thống thông báo (Toast & Alert Dialog) thân thiện, ấm áp dành riêng cho trẻ em.
/// Thay thế hoàn toàn các AlertDialog và SnackBar mặc định khô cứng của Material.
class KidFriendlyAlert {
  KidFriendlyAlert._();

  /// Chuyển đổi mọi thông báo lỗi kỹ thuật (timeout, exception, mã lỗi HTTP, lỗi AI/BE thô)
  /// thành lời nhắn nhẹ nhàng, gần gũi và dễ hiểu cho trẻ em.
  static String sanitizeMessage(String rawMessage) {
    final trimmed = rawMessage.trim();
    if (trimmed.isEmpty) {
      return 'Ối, có chút trục trặc nhỏ rồi! Bé chờ một xíu rồi thử lại nhé!';
    }
    final lower = trimmed.toLowerCase();

    // 1. Giữ nguyên / tinh chỉnh các thông báo nghiệp vụ có ý nghĩa cho bé
    if (lower.contains('từ ngữ chưa phù hợp') ||
        lower.contains('không phù hợp') ||
        lower.contains('restricted')) {
      return 'Ý tưởng của bé có từ chưa phù hợp, bé hãy viết lại thật đáng yêu nhé!';
    }
    if (lower.contains('hết lượt tạo') ||
        lower.contains('daily character limit') ||
        lower.contains('remainingcharacterlimit')) {
      return 'Hôm nay bé đã dùng hết lượt tạo nhân vật rồi, ngày mai mình vẽ tiếp nhé!';
    }
    if (lower.contains('không đủ credit') ||
        lower.contains('số dư credit') ||
        lower.contains('insufficient credit')) {
      return 'Bút phép thuật hôm nay đang tạm nghỉ rồi, bé cùng đọc truyện tiếp nhé!';
    }
    if (lower.contains('invalid username') ||
        lower.contains('invalid password') ||
        lower.contains('invalid credentials') ||
        lower.contains('incorrect password') ||
        lower.contains('user not found') ||
        lower.contains('sai mật khẩu') ||
        lower.contains('không chính xác')) {
      return 'Tên đăng nhập hoặc mật khẩu chưa đúng rồi, bé kiểm tra lại cùng Ba Mẹ nhé!';
    }

    // 2. Lỗi Timeout / chờ quá lâu
    if (lower.contains('timeout') ||
        lower.contains('timed out') ||
        lower.contains('future not completed') ||
        lower.contains('quá thời gian')) {
      return 'Mèo Miu đang chờ hơi lâu một chút, bé bấm thử lại nhé!';
    }

    // 3. Lỗi kết nối mạng / Socket / ClientException
    if (lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('connection closed') ||
        lower.contains('handshakeexception') ||
        lower.contains('network is unreachable') ||
        lower.contains('xmlhttprequest') ||
        lower.contains('lỗi kết nối') ||
        lower.contains('không thể kết nối')) {
      return 'Mạng đang hơi chập chờn rồi, bé nhờ Ba Mẹ kiểm tra Wi-Fi rồi thử lại nhé!';
    }

    // 4. Lỗi dịch vụ AI (Gemini / Flux / ClearBackdrop / 429 / 503)
    if (lower.contains('gemini') ||
        lower.contains('flux') ||
        lower.contains('clearbackdrop') ||
        lower.contains('openai') ||
        lower.contains('resource_exhausted') ||
        lower.contains('rate limit') ||
        lower.contains('quota') ||
        lower.contains('ai không trả về') ||
        lower.contains('api key') ||
        lower.contains('image generation') ||
        lower.contains('429') ||
        lower.contains('503') ||
        lower.contains('service unavailable')) {
      return 'Phép thuật biến hình đang nghỉ một xíu, bé chờ vài giây rồi thử lại nhé!';
    }

    // 5. Các thông báo kỹ thuật / exception / mã lỗi server khác từ BE hoặc Dart
    final hasTechnicalPattern = RegExp(
      r'(exception|stacktrace|errno|status\s*code|mã lỗi|lỗi máy chủ|\b(400|401|403|404|500|502|504)\b|null check|formatexception|typeerror|nosuchmethod|system\.|childprofileid|parentprofile|drawingid|chartype|unauthorized|forbidden|bad request|internal server error|one or more validation errors)',
      caseSensitive: false,
    ).hasMatch(trimmed);
    if (hasTechnicalPattern) {
      return 'Ối, có chút trục trặc nhỏ rồi! Bé chờ một xíu rồi thử lại nhé!';
    }

    return trimmed;
  }

  /// Tự động nhận diện loại thông báo dựa trên nội dung văn bản
  static KidAlertType inferType(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('lỗi') ||
        lower.contains('thất bại') ||
        lower.contains('không thể') ||
        lower.contains('trục trặc') ||
        lower.contains('chập chờn')) {
      return KidAlertType.error;
    }
    if (lower.contains('chờ') ||
        lower.contains('hãy') ||
        lower.contains('đừng quên') ||
        lower.contains('chưa') ||
        lower.contains('cần') ||
        lower.contains('nghỉ một xíu') ||
        lower.contains('hơi lâu')) {
      return KidAlertType.warning;
    }
    if (lower.contains('thành công') ||
        lower.contains('đã chọn') ||
        lower.contains('đã gán') ||
        lower.contains('đã đổi') ||
        lower.contains('đã cập nhật') ||
        lower.contains('đã khôi phục') ||
        lower.contains('hoan hô')) {
      return KidAlertType.success;
    }
    return KidAlertType.info;
  }

  /// Hiển thị thông báo nổi (Floating Pastel Pill Toast) đẹp mắt, bo tròn mềm mại cho bé
  static void showToast(
    BuildContext context, {
    required String message,
    KidAlertType? type,
    Duration duration = const Duration(milliseconds: 2400),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final displayMessage = sanitizeMessage(message);
    final effectiveType = type ?? inferType(displayMessage);

    Color bgStart;
    Color bgEnd;
    Color borderColor;
    Color iconBgColor;
    Color iconColor;
    Color textColor;
    IconData iconData;

    switch (effectiveType) {
      case KidAlertType.success:
        bgStart = const Color(0xFFECFDF5);
        bgEnd = const Color(0xFFD1FAE5);
        borderColor = const Color(0xFF34D399);
        iconBgColor = const Color(0xFF10B981);
        iconColor = Colors.white;
        textColor = const Color(0xFF065F46);
        iconData = Icons.check_circle_rounded;
        break;
      case KidAlertType.warning:
        bgStart = const Color(0xFFFFFBEB);
        bgEnd = const Color(0xFFFEF3C7);
        borderColor = const Color(0xFFFBBF24);
        iconBgColor = const Color(0xFFF59E0B);
        iconColor = Colors.white;
        textColor = const Color(0xFF92400E);
        iconData = Icons.auto_awesome_rounded;
        break;
      case KidAlertType.error:
        bgStart = const Color(0xFFFFF1F2);
        bgEnd = const Color(0xFFFFE4E6);
        borderColor = const Color(0xFFFB7185);
        iconBgColor = const Color(0xFFF43F5E);
        iconColor = Colors.white;
        textColor = const Color(0xFF9F1239);
        iconData = Icons.favorite_rounded;
        break;
      case KidAlertType.info:
        bgStart = const Color(0xFFF0F9FF);
        bgEnd = const Color(0xFFE0F2FE);
        borderColor = const Color(0xFF38BDF8);
        iconBgColor = const Color(0xFF0284C7);
        iconColor = Colors.white;
        textColor = const Color(0xFF075985);
        iconData = Icons.stars_rounded;
        break;
    }

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 16, left: 24, right: 24),
        padding: EdgeInsets.zero,
        duration: duration,
        content: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [bgStart, bgEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderColor, width: 2.0),
                boxShadow: [
                  BoxShadow(
                    color: borderColor.withValues(alpha: 0.28),
                    offset: const Offset(0, 6),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: iconBgColor.withValues(alpha: 0.3),
                          offset: const Offset(0, 2),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Icon(iconData, color: iconColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      displayMessage,
                      style: AppTypography.labelMd(color: textColor).copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

