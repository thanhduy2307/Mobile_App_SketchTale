import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../drawing_styles.dart';

enum UploadImageConfirmAction { confirm, repick, cancel }

/// Pop-up xác nhận hình ảnh bé vừa tải từ máy lên trước khi chạy phân tích AI.
/// Chỉ khi bé bấm "Xác Nhận" mới gọi analyze; bấm X hoặc Hủy sẽ đóng gọn gàng.
class UploadImageConfirmDialog extends StatelessWidget {
  final Uint8List imageBytes;
  final String fileName;

  const UploadImageConfirmDialog({
    super.key,
    required this.imageBytes,
    required this.fileName,
  });

  static Future<UploadImageConfirmAction> show(
    BuildContext context, {
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    final result = await showDialog<UploadImageConfirmAction>(
      context: context,
      barrierDismissible: true,
      builder: (_) => UploadImageConfirmDialog(
        imageBytes: imageBytes,
        fileName: fileName,
      ),
    );
    return result ?? UploadImageConfirmAction.cancel;
  }

  void _showZoomedPreview(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: screenSize.width * 0.88,
              height: screenSize.height * 0.84,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Image.memory(
                    imageBytes,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 4,
                child: IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.black,
                    size: 24,
                  ),
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFFCD34D), width: 2.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26001050),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header + nút X màu đen
                Row(
                  children: [
                    const Icon(
                      Icons.image_rounded,
                      size: 22,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Xác Nhận Tranh Vẽ Của Bé',
                        style: AppTypography.headlineSm(
                          color: AppColors.onSurface,
                        ).copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context)
                          .pop(UploadImageConfirmAction.cancel),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: Colors.black,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'Đóng',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Bé kiểm tra lại bức tranh vừa tải lên nhé! Bấm vào ảnh để phóng to hơn.',
                  style: AppTypography.bodySm(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),

                // Khung xem trước ảnh đã tải (bấm vào để phóng to)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showZoomedPreview(context),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Container(
                      width: double.infinity,
                      height: 270,
                      decoration: DrawingStyles.mascotPreviewBoxDecoration,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Image.memory(
                                  imageBytes,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_in_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Xem to',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Nút hành động: Chọn Ảnh Khác | Xác Nhận & Biến Hình
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context)
                              .pop(UploadImageConfirmAction.repick),
                          style: DrawingStyles.outlineRoundedBtn,
                          child: const Text(
                            'Chọn Ảnh Khác',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(context)
                              .pop(UploadImageConfirmAction.confirm),
                          icon: const Icon(
                            Icons.auto_fix_high_rounded,
                            size: 19,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'Xác Nhận & Biến Hình',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.black,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.black,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9999),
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
        ),
      ),
    );
  }
}
