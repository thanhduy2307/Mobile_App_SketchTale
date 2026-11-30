import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../drawing_styles.dart';
import 'drawing_toolbar.dart';

/// Thanh chọn màu sắc (14 viên kẹo) và kích thước cọ/tẩy gọn trên 1 hàng ngang
class DrawingPaletteBar extends StatelessWidget {
  final DrawingTool currentTool;
  final int selectedColorIndex;
  final double brushSize;
  final double eraserSize;
  final ValueChanged<int> onSelectColor;
  final ValueChanged<double> onSelectBrushSize;
  final ValueChanged<double> onSelectEraserSize;

  const DrawingPaletteBar({
    super.key,
    required this.currentTool,
    required this.selectedColorIndex,
    required this.brushSize,
    required this.eraserSize,
    required this.onSelectColor,
    required this.onSelectBrushSize,
    required this.onSelectEraserSize,
  });

  Widget _buildColorCircle(int index) {
    if (index >= DrawingStyles.paletteColors.length) {
      return const SizedBox.shrink();
    }
    final color = DrawingStyles.paletteColors[index];
    final isSelected =
        (currentTool != DrawingTool.eraser && selectedColorIndex == index);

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
            ? const Center(
                child: Icon(Icons.check_rounded, color: Colors.white, size: 17),
              )
            : null,
      ),
    );
  }

  Widget _buildBrushSizeChip(String label, double size) {
    final isSelected = (brushSize == size && currentTool != DrawingTool.eraser);
    return GestureDetector(
      onTap: () => onSelectBrushSize(size),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainer
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: isSelected ? const Color(0xFFD97706) : AppColors.outline,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildEraserSizeChip(String label, double size) {
    final isSelected = (eraserSize == size && currentTool == DrawingTool.eraser);
    return GestureDetector(
      onTap: () => onSelectEraserSize(size),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF43F5E)
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: isSelected ? const Color(0xFFBE123C) : AppColors.outline,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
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
          // 1. Danh sách 14 màu kẹo ngọt bên trái
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: DrawingStyles.paletteColors.length,
              itemBuilder: (_, idx) => _buildColorCircle(idx),
            ),
          ),

          const SizedBox(width: 10),

          // 2. Chọn độ dày nét bút hoặc kích thước cục tẩy bên phải
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                currentTool == DrawingTool.eraser ? 'Cỡ tẩy:' : 'Nét bút:',
                style: AppTypography.labelSm(
                  color: AppColors.onSurfaceVariant,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 6),
              if (currentTool == DrawingTool.eraser) ...[
                _buildEraserSizeChip('Nhỏ', 14.0),
                const SizedBox(width: 5),
                _buildEraserSizeChip('Vừa', 28.0),
                const SizedBox(width: 5),
                _buildEraserSizeChip('Lớn', 46.0),
              ] else ...[
                _buildBrushSizeChip('Mảnh', 3.5),
                const SizedBox(width: 5),
                _buildBrushSizeChip('Vừa', 6.0),
                const SizedBox(width: 5),
                _buildBrushSizeChip('Đậm', 12.0),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
