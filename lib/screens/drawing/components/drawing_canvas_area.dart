import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../utils/sketch_dragon_painter.dart';
import 'drawing_toolbar.dart';

/// Khu vực khung vẽ cảm ứng (Canvas Area) với RepaintBoundary & CustomPaint.
/// Sử dụng Listener bắt trực tiếp sự kiện con trỏ (onPointerDown / onPointerMove)
/// để vẽ mượt mà mọi nét dọc, nét ngang, nét chéo mà không bị xung đột cuộn màn hình.
class DrawingCanvasArea extends StatelessWidget {
  final GlobalKey canvasKey;
  final double? canvasHeight;
  final DrawingTool currentTool;
  final List<List<DrawingPoint>> strokeLines;
  final ui.Image? fillImage;
  final void Function(Offset localPos, Size size) onBucketTap;
  final void Function(Offset localPos, Size size) onPanStart;
  final void Function(Offset localPos, Size size) onPanUpdate;

  const DrawingCanvasArea({
    super.key,
    required this.canvasKey,
    this.canvasHeight,
    required this.currentTool,
    required this.strokeLines,
    required this.fillImage,
    required this.onBucketTap,
    required this.onPanStart,
    required this.onPanUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.outlineVariant.withValues(alpha: 0.55);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: canvasHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: 1.6,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0C000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final canvasSize = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );

            return ClipRect(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (currentTool == DrawingTool.bucket) {
                    onBucketTap(event.localPosition, canvasSize);
                  } else {
                    onPanStart(event.localPosition, canvasSize);
                  }
                },
                onPointerMove: (event) {
                  if (currentTool != DrawingTool.bucket) {
                    onPanUpdate(event.localPosition, canvasSize);
                  }
                },
                child: RepaintBoundary(
                  key: canvasKey,
                  child: CustomPaint(
                    painter: SketchDragonPainter(
                      strokeLines,
                      fillImage: fillImage,
                    ),
                    size: canvasSize,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
