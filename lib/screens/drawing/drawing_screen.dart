import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/image_picker_helper.dart';
import '../../utils/responsive.dart';
import '../../widgets/kid_friendly_alert.dart';
import 'components/drawing_canvas_area.dart';
import 'components/drawing_mode_selector.dart';
import 'components/drawing_palette_bar.dart';
import 'components/drawing_toolbar.dart';
import 'dialogs/upload_image_confirm_dialog.dart';
import 'drawing_controller.dart';

export 'drawing_controller.dart';
export 'drawing_styles.dart';
export 'drawing_types.dart';

/// Màn hình Vẽ Tranh & Tạo Nhân Vật 3D (Clean View Component)
/// Bố cục cố định 100% trong 1 khung hình (không cuộn trang) để bé vẽ mượt mọi nét dọc/ngang
/// và nhìn thấy trọn vẹn bảng vẽ, bảng màu cùng nút "Biến Hình Nhân Vật".
class DrawingScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onOpenCollection;
  final VoidCallback? onBack;

  const DrawingScreen({
    super.key,
    required this.appState,
    this.onOpenCollection,
    this.onBack,
  });

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  late final DrawingController _controller;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _controller = DrawingController();
    widget.appState.syncParentCreditsFromBackend();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    KidFriendlyAlert.showToast(context, message: message);
  }

  Future<void> _triggerImageUpload() async {
    if (_isUploadingImage) return;
    _isUploadingImage = true;
    try {
      while (mounted) {
        final picked = await pickImageFromDevice(context: context);
        if (!mounted) return;
        if (picked == null || picked.bytes.isEmpty) {
          _controller.setActiveDrawMode(0);
          return;
        }

        // Luôn hiện pop-up xác nhận kèm ảnh vừa tải lên trước khi chạy analyze
        final action = await UploadImageConfirmDialog.show(
          context,
          imageBytes: picked.bytes,
          fileName: picked.fileName,
        );
        if (!mounted) return;

        if (action == UploadImageConfirmAction.repick) {
          continue;
        }
        if (action != UploadImageConfirmAction.confirm) {
          _controller.setActiveDrawMode(0);
          return;
        }

        _controller.startTransformWorkflow(
          context: context,
          appState: widget.appState,
          onOpenCollection: widget.onOpenCollection,
          onToast: _showToast,
          overrideBytes: picked.bytes,
        );
        return;
      }
    } finally {
      _isUploadingImage = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    return ListenableBuilder(
      listenable: Listenable.merge([_controller, widget.appState]),
      builder: (context, _) {
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.horizontalPadding(context),
            vertical: 14,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Responsive.kMaxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header gọn kèm mũi tên quay về góc trái & Bộ chuyển chế độ vẽ
                  DrawingModeSelector(
                    kidName: state.kidName,
                    avatarAsset: state.childAvatarAsset,
                    activeDrawMode: _controller.activeDrawMode,
                    parentCredits: state.parentCredits,
                    remainingLimit: state.remainingCharacterLimit,
                    onModeChanged: (mode) =>
                        _controller.setActiveDrawMode(mode),
                    onCameraTap: _triggerImageUpload,
                    onBack: widget.onBack,
                  ),

                  const SizedBox(height: 10),

                  // 2. Khung vẽ chính rộng thoáng, vẫn chừa nền background xung quanh
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFD8E3FB),
                            offset: Offset(0, 4),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Toolbar: Bút vẽ, Đổ màu, Cục tẩy, Undo, Clear
                          DrawingToolbar(
                            currentTool: _controller.currentTool,
                            onSelectTool: (tool) => _controller.selectTool(
                              tool,
                              onToast: _showToast,
                            ),
                            onUndo: () =>
                                _controller.undo(state, onToast: _showToast),
                            onClear: () => _controller.clearCanvas(
                              state,
                              onToast: _showToast,
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Canvas Area cảm ứng chiếm trọn không gian ở giữa
                          Expanded(
                            child: DrawingCanvasArea(
                              canvasKey: _controller.canvasKey,
                              currentTool: _controller.currentTool,
                              strokeLines: state.strokeLines,
                              fillImage: _controller.currentFillImage,
                              onBucketTap: (pos, sz) =>
                                  _controller.handleBucketTap(pos, sz, state),
                              onPanStart: (pos, sz) =>
                                  _controller.handlePanStart(pos, sz, state),
                              onPanUpdate: (pos, sz) =>
                                  _controller.handlePanUpdate(pos, sz, state),
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Palette Bar 1 hàng ngang: vòng tròn RGB + 14 màu & kích thước nét bút/tẩy
                          DrawingPaletteBar(
                            currentTool: _controller.currentTool,
                            selectedColorIndex: _controller.selectedColorIndex,
                            activeColor: _controller.activeColor,
                            isCustomColorSelected:
                                _controller.customColor != null,
                            brushSize: _controller.brushSize,
                            eraserSize: _controller.eraserSize,
                            onSelectColor: (idx) =>
                                _controller.selectColor(idx),
                            onSelectCustomColor: (color) =>
                                _controller.selectCustomColor(color),
                            onSelectBrushSize: (sz) =>
                                _controller.setBrushSize(sz),
                            onSelectEraserSize: (sz) =>
                                _controller.setEraserSize(sz),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 3. Nút chính: Biến hình tranh vẽ thành nhân vật 3D (thu gọn cân đối ở giữa)
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Squishy3DButton.primary(
                        onPressed: () => _controller.startTransformWorkflow(
                          context: context,
                          appState: state,
                          onOpenCollection: widget.onOpenCollection,
                          onToast: _showToast,
                        ),
                        height: 46,
                        depth: 4.5,
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.auto_fix_high_rounded,
                                color: AppColors.onPrimary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Biến Hình Nhân Vật',
                                style: AppTypography.headlineSm(
                                  color: AppColors.onPrimary,
                                ).copyWith(fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
