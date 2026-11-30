import 'package:flutter/material.dart';
import '../../../models/backend_enums.dart';
import '../../../models/content_report.dart';
import '../../../services/content_report_service.dart';
import '../../../theme/app_theme.dart';

/// Hộp thoại Báo Cáo Nội Dung Truyện thân thiện, an toàn cho bé và phụ huynh
class ContentReportDialog extends StatefulWidget {
  final String storyId;
  final String? token;
  final void Function(String msg) onShowToast;

  const ContentReportDialog({
    super.key,
    required this.storyId,
    required this.token,
    required this.onShowToast,
  });

  static Future<void> show(
    BuildContext context, {
    required String storyId,
    required String? token,
    required void Function(String msg) onShowToast,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => ContentReportDialog(
        storyId: storyId,
        token: token,
        onShowToast: onShowToast,
      ),
    );
  }

  @override
  State<ContentReportDialog> createState() => _ContentReportDialogState();
}

class _ContentReportDialogState extends State<ContentReportDialog> {
  static const _reasons = [
    'Hình ảnh làm bé sợ hãi',
    'Từ ngữ chưa phù hợp với lứa tuổi',
    'Nội dung hoặc âm thanh chưa chuẩn',
    'Lý do khác...',
  ];

  String _selectedReason = _reasons.first;
  bool _isSending = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF8),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFFCD34D), width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x28001050),
              offset: Offset(0, 10),
              blurRadius: 26,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFF59E0B),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    color: Color(0xFFD97706),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Khiên Bảo Vệ An Toàn',
                        style: AppTypography.headlineSm(
                          color: const Color(0xFF92400E),
                        ).copyWith(fontWeight: FontWeight.w900),
                      ),
                      Text(
                        'Giúp SketchTale luôn an toàn và thân thiện với bé',
                        style: AppTypography.bodySm(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Bé hoặc Ba Mẹ thấy điều gì chưa ổn ở cuốn truyện này?',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            for (final reason in _reasons)
              GestureDetector(
                onTap: () => setState(() => _selectedReason = reason),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedReason == reason
                        ? const Color(0xFFFFFBEB)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _selectedReason == reason
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFFE2E8F0),
                      width: _selectedReason == reason ? 2.0 : 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _selectedReason == reason
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: _selectedReason == reason
                            ? const Color(0xFFD97706)
                            : AppColors.onSurfaceVariant,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          reason,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: _selectedReason == reason
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: _selectedReason == reason
                                ? const Color(0xFF92400E)
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Color(0xFFFCD34D),
                        width: 1.8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text(
                      'Đóng Lại',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Squishy3DButton(
                    onPressed: _isSending
                        ? null
                        : () async {
                            setState(() => _isSending = true);
                            final nav = Navigator.of(context);
                            final res = await ContentReportService.reportContent(
                              targetType: ReportTargetType.story,
                              targetId: widget.storyId,
                              reason: _selectedReason,
                              token: widget.token,
                            );
                            nav.pop();
                            widget.onShowToast(res.message);
                          },
                    height: 48,
                    depth: 3.5,
                    backgroundColor: const Color(0xFFF59E0B),
                    bevelColor: const Color(0xFFD97706),
                    child: Center(
                      child: Text(
                        _isSending ? 'Đang Gửi...' : 'Gửi Báo Cáo',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
