import 'dart:math';

import 'package:flutter/material.dart';

import '../../../models/drawing_ai_models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_loading.dart';
import '../drawing_styles.dart';

/// Pop-up xem truoc ban 3D, doi ten va bam xac nhan gui cho Ba Me phe duyet
class CharacterPreviewDialog extends StatefulWidget {
  final GenerateCharacterResponse genResponse;
  final String originalDrawingUrl;
  final String selectedTypeName;
  final int parentCredits;
  final String? initialName;
  final bool canRegenerate;
  final Future<void> Function() onRetry;
  final VoidCallback onRegenerate;
  final Future<void> Function(String finalName) onConfirmAndSubmit;
  final VoidCallback onPlayVoice;

  const CharacterPreviewDialog({
    super.key,
    required this.genResponse,
    required this.originalDrawingUrl,
    required this.selectedTypeName,
    required this.parentCredits,
    this.initialName,
    this.canRegenerate = true,
    required this.onRetry,
    required this.onRegenerate,
    required this.onConfirmAndSubmit,
    required this.onPlayVoice,
  });

  static Future<void> show(
    BuildContext context, {
    required GenerateCharacterResponse genResponse,
    required String originalDrawingUrl,
    required String selectedTypeName,
    required int parentCredits,
    String? initialName,
    bool canRegenerate = true,
    required Future<void> Function() onRetry,
    required VoidCallback onRegenerate,
    required Future<void> Function(String finalName) onConfirmAndSubmit,
    required VoidCallback onPlayVoice,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: CharacterPreviewDialog(
          genResponse: genResponse,
          originalDrawingUrl: originalDrawingUrl,
          selectedTypeName: selectedTypeName,
          parentCredits: parentCredits,
          initialName: initialName,
          canRegenerate: canRegenerate,
          onRetry: onRetry,
          onRegenerate: onRegenerate,
          onConfirmAndSubmit: onConfirmAndSubmit,
          onPlayVoice: onPlayVoice,
        ),
      ),
    );
  }

  @override
  State<CharacterPreviewDialog> createState() => _CharacterPreviewDialogState();
}

class _CharacterPreviewDialogState extends State<CharacterPreviewDialog> {
  late final TextEditingController _nameController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final trimmedInitial = widget.initialName?.trim() ?? '';
    final defaultDisplayName = trimmedInitial.isNotEmpty
        ? trimmedInitial
        : DrawingStyles
            .suggestedNames[Random().nextInt(DrawingStyles.suggestedNames.length)];
    _nameController = TextEditingController(text: defaultDisplayName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showZoomedImage(BuildContext context, String imageUrl) {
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
              width: screenSize.width * 0.9,
              height: screenSize.height * 0.88,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.5,
                  child: SizedBox.expand(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: appImageLoadingBuilder,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.broken_image_rounded,
                          size: 70,
                          color: AppColors.primaryContainer,
                        ),
                      ),
                    ),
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

  void _pickRandomSuggestedName() {
    final current = _nameController.text.trim();
    final candidates = DrawingStyles.suggestedNames
        .where((name) => name != current)
        .toList();
    final pool = candidates.isNotEmpty
        ? candidates
        : DrawingStyles.suggestedNames;
    setState(() {
      _nameController.text = pool[Random().nextInt(pool.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          width: 520,
          padding: DrawingStyles.dialogPadding,
          decoration: DrawingStyles.dialogCardDecoration,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Mascot Preview Image (bấm vào để phóng to; không cho tắt popup ngang)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.genResponse.generateImageUrl.isNotEmpty
                    ? () => _showZoomedImage(
                        context,
                        widget.genResponse.generateImageUrl,
                      )
                    : null,
                child: MouseRegion(
                  cursor: widget.genResponse.generateImageUrl.isNotEmpty
                      ? SystemMouseCursors.click
                      : SystemMouseCursors.basic,
                  child: Container(
                    width: double.infinity,
                    height: 270,
                    decoration: DrawingStyles.mascotPreviewBoxDecoration,
                    child: Stack(
                      children: [
                        Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: widget.genResponse.generateImageUrl.isNotEmpty
                                ? Image.network(
                                    widget.genResponse.generateImageUrl,
                                    fit: BoxFit.contain,
                                    loadingBuilder: appImageLoadingBuilder,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.broken_image_rounded,
                                      size: 70,
                                      color: AppColors.primaryContainer,
                                    ),
                                  )
                                : const Icon(
                                    Icons.image_not_supported_rounded,
                                    size: 70,
                                    color: AppColors.primaryContainer,
                                  ),
                          ),
                        ),
                          if (widget.genResponse.generateImageUrl.isNotEmpty)
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.zoom_in_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Phóng to',
                                      style: TextStyle(
                                        fontSize: 11,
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
                const SizedBox(height: 12),

                // 4. Name Input with Dice Button
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        style: AppTypography.headlineSm(
                          color: AppColors.onSurface,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Tên nhân vật của bé',
                          labelStyle: AppTypography.labelSm(
                            color: AppColors.primary,
                          ),
                          prefixIcon: const Icon(
                            Icons.badge_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceContainerLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _pickRandomSuggestedName,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.casino_rounded,
                            size: 20,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

              // 5. Actions: Vẽ lại | Tạo lại | Gửi Ba Mẹ Duyệt
              Row(
                children: [
                  // Retry (Hủy preview & hoàn lại lượt tạo theo đúng BE)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              setState(() => _isSubmitting = true);
                              try {
                                await widget.onRetry();
                              } finally {
                                if (mounted) {
                                  setState(() => _isSubmitting = false);
                                  Navigator.of(context).pop();
                                }
                              }
                            },
                      style: DrawingStyles.outlineRoundedBtn,
                      child: const Text(
                        'Vẽ Lại',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Regenerate (chỉ trừ 50 credits theo đúng BE, không trừ thêm lượt tạo)
                  if (widget.canRegenerate) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                Navigator.of(context).pop();
                                widget.onRegenerate();
                              },
                        style: DrawingStyles.regenerateBtn,
                        child: const Text(
                          'Tạo Lại',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB45309),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],

                  // Submit to Parent (Bé xác nhận)
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              setState(() => _isSubmitting = true);
                              final defaultName =
                                  (widget.selectedTypeName.isNotEmpty &&
                                      widget.selectedTypeName != 'Khác')
                                  ? widget.selectedTypeName
                                  : 'Bạn Nhỏ Diệu Kỳ';
                              final finalName =
                                  _nameController.text.trim().isEmpty
                                  ? defaultName
                                  : _nameController.text.trim();

                              try {
                                await widget.onConfirmAndSubmit(finalName);
                              } finally {
                                if (mounted) {
                                  setState(() => _isSubmitting = false);
                                }
                              }
                            },
                      style: DrawingStyles.primaryRoundedBtn,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Gửi Ba Mẹ Duyệt',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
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
