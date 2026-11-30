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

  const DrawingScreen({
    super.key,
    required this.appState,
    this.onOpenCollection,
  });

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  late final DrawingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DrawingController();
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
    final picked = await pickImageFromDevice(context: context);
    if (picked == null || picked.bytes.isEmpty) {
      if (mounted) {
        _controller.setActiveDrawMode(0);
      }
      return;
    }

    if (mounted) {
      _showToast('Đã tải tranh lên thành công! Mèo Miu đang biến hình...');
      _controller.startTransformWorkflow(
        context: context,
        appState: widget.appState,
        onOpenCollection: widget.onOpenCollection,
        onToast: _showToast,
        overrideBytes: picked.bytes,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.horizontalPadding(context),
            vertical: 8,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Responsive.kMaxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header gọn 1 hàng & Bộ chuyển chế độ vẽ (Vẽ tay vs Tải ảnh lên)
                  DrawingModeSelector(
                    activeDrawMode: _controller.activeDrawMode,
                    parentCredits: state.parentCredits,
                    remainingLimit: state.remainingCharacterLimit,
                    onModeChanged: (mode) =>
                        _controller.setActiveDrawMode(mode),
                    onCameraTap: _triggerImageUpload,
                  ),

                  const SizedBox(height: 8),

                  // 2. Khung vẽ chính co giãn tự động (Expanded) vừa khít màn hình
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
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

                          // Canvas Area cảm ứng chiếm trọn phần không gian ở giữa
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

                          // Palette Bar 1 hàng ngang: 14 màu kẹo ngọt & độ dày nét bút/tẩy
                          DrawingPaletteBar(
                            currentTool: _controller.currentTool,
                            selectedColorIndex: _controller.selectedColorIndex,
                            brushSize: _controller.brushSize,
                            eraserSize: _controller.eraserSize,
                            onSelectColor: (idx) =>
                                _controller.selectColor(idx),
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

                  // 3. Nút chính: Biến hình tranh vẽ thành nhân vật 3D (luôn nằm gọn trong khung hình)
                  Squishy3DButton.primary(
                    onPressed: () => _controller.startTransformWorkflow(
                      context: context,
                      appState: state,
                      onOpenCollection: widget.onOpenCollection,
                      onToast: _showToast,
                    ),
                    height: 48,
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
