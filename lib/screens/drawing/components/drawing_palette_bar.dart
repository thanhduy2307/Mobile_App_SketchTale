import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../dialogs/rgb_color_picker_dialog.dart';
import '../drawing_styles.dart';
import 'drawing_toolbar.dart';

/// Thanh chọn màu sắc (bảng màu RGB + 14 viên kẹo) và các nút nét bút/tẩy trực quan
class DrawingPaletteBar extends StatelessWidget {
  final DrawingTool currentTool;
  final int selectedColorIndex;
  final Color activeColor;
  final bool isCustomColorSelected;
  final double brushSize;
  final double eraserSize;
  final ValueChanged<int> onSelectColor;
  final ValueChanged<Color> onSelectCustomColor;
  final ValueChanged<double> onSelectBrushSize;
  final ValueChanged<double> onSelectEraserSize;

  const DrawingPaletteBar({
    super.key,
    required this.currentTool,
    required this.selectedColorIndex,
    required this.activeColor,
    required this.isCustomColorSelected,
    required this.brushSize,
    required this.eraserSize,
    required this.onSelectColor,
    required this.onSelectCustomColor,
    required this.onSelectBrushSize,
    required this.onSelectEraserSize,
  });

  Widget _buildRgbPickerCircle(BuildContext context) {
    final isSelected =
        (currentTool != DrawingTool.eraser && isCustomColorSelected);

    return Tooltip(
      message: 'Chọn màu tự do (RGB)',
      child: GestureDetector(
        onTap: () async {
          final picked = await RgbColorPickerDialog.show(
            context,
            initialColor: activeColor,
          );
          if (picked != null) {
            onSelectCustomColor(picked);
          }
        },
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          width: 34,
          height: 34,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const SweepGradient(
              colors: [
                Color(0xFFFF0000),
                Color(0xFFFFFF00),
                Color(0xFF00FF00),
                Color(0xFF00FFFF),
                Color(0xFF0000FF),
                Color(0xFFFF00FF),
                Color(0xFFFF0000),
              ],
            ),
            border: isSelected
                ? Border.all(color: Colors.white, width: 2.2)
                : null,
            boxShadow: [
              if (isSelected)
                const BoxShadow(
                  color: Colors.black38,
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected ? activeColor : Colors.white,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                isSelected ? Icons.check_rounded : Icons.colorize_rounded,
                size: 16,
                color: isSelected
                    ? (activeColor.computeLuminance() > 0.65
                          ? Colors.black87
                          : Colors.white)
                    : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildColorCircle(int index) {
    if (index >= DrawingStyles.paletteColors.length) {
      return const SizedBox.shrink();
    }
    final color = DrawingStyles.paletteColors[index];
    final isSelected = (currentTool != DrawingTool.eraser &&
        !isCustomColorSelected &&
        selectedColorIndex == index);

    return GestureDetector(
      onTap: () => onSelectColor(index),
      child: Container(
        margin: const EdgeInsets.only(right: 7),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: Colors.white, width: 2.8)
              : Border.all(color: Colors.black12, width: 1.4),
          boxShadow: [
            if (isSelected)
              const BoxShadow(
                color: Colors.black38,
                offset: Offset(0, 2),
                blurRadius: 4,
              ),
          ],
        ),
        child: isSelected
            ? Center(
                child: Icon(
                  Icons.check_rounded,
                  color: color.computeLuminance() > 0.7
                      ? Colors.black87
                      : Colors.white,
                  size: 17,
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildBrushSizeDot({
    required String tooltip,
    required double size,
    required double dotDiameter,
  }) {
    final isSelected = (brushSize == size && currentTool != DrawingTool.eraser);
    final dotColor = isSelected ? activeColor : AppColors.onSurfaceVariant;

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: () => onSelectBrushSize(size),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withValues(alpha: 0.14)
                : AppColors.surfaceContainerLow,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? activeColor : AppColors.outline,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Center(
            child: Container(
              width: dotDiameter,
              height: dotDiameter,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                border: dotColor.computeLuminance() > 0.72
                    ? Border.all(color: Colors.black26, width: 0.8)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEraserSizeDot({
    required String tooltip,
    required double size,
    required double dotDiameter,
  }) {
    final isSelected = (eraserSize == size && currentTool == DrawingTool.eraser);
    const activePink = Color(0xFFF43F5E);

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: () => onSelectEraserSize(size),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isSelected
                ? activePink.withValues(alpha: 0.14)
                : AppColors.surfaceContainerLow,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? activePink : AppColors.outline,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Center(
            child: Container(
              width: dotDiameter,
              height: dotDiameter,
              decoration: BoxDecoration(
                color: isSelected
                    ? activePink.withValues(alpha: 0.25)
                    : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? activePink : AppColors.onSurfaceVariant,
                  width: 1.8,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: Row(
        children: [
          // 1. Nút chọn màu RGB tự do luôn hiển thị ngay đầu hàng
          _buildRgbPickerCircle(context),

          // 2. Danh sách 14 màu kẹo ngọt bên trái
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: DrawingStyles.paletteColors.length,
              itemBuilder: (_, idx) => _buildColorCircle(idx),
            ),
          ),

          const SizedBox(width: 8),

          // 3. Các nút kích thước nét bút / cục tẩy dạng nét chấm trực quan (không chữ)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (currentTool == DrawingTool.eraser) ...[
                _buildEraserSizeDot(
                  tooltip: 'Tẩy nhỏ',
                  size: 14.0,
                  dotDiameter: 8.0,
                ),
                const SizedBox(width: 6),
                _buildEraserSizeDot(
                  tooltip: 'Tẩy vừa',
                  size: 28.0,
                  dotDiameter: 14.0,
                ),
                const SizedBox(width: 6),
                _buildEraserSizeDot(
                  tooltip: 'Tẩy lớn',
                  size: 46.0,
                  dotDiameter: 20.0,
                ),
              ] else ...[
                _buildBrushSizeDot(
                  tooltip: 'Nét mảnh',
                  size: 3.5,
                  dotDiameter: 6.0,
                ),
                const SizedBox(width: 6),
                _buildBrushSizeDot(
                  tooltip: 'Nét vừa',
                  size: 6.0,
                  dotDiameter: 11.0,
                ),
                const SizedBox(width: 6),
                _buildBrushSizeDot(
                  tooltip: 'Nét đậm',
                  size: 12.0,
                  dotDiameter: 18.0,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
