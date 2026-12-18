import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

/// Hộp thoại chọn màu vòng tròn RGB tối giản cho bé
class RgbColorPickerDialog extends StatefulWidget {
  final Color initialColor;

  const RgbColorPickerDialog({super.key, required this.initialColor});

  static Future<Color?> show(
    BuildContext context, {
    required Color initialColor,
  }) {
    return showDialog<Color>(
      context: context,
      barrierDismissible: true,
      builder: (_) => RgbColorPickerDialog(initialColor: initialColor),
    );
  }

  @override
  State<RgbColorPickerDialog> createState() => _RgbColorPickerDialogState();
}

class _RgbColorPickerDialogState extends State<RgbColorPickerDialog> {
  late HSVColor _hsvColor;

  @override
  void initState() {
    super.initState();
    _hsvColor = HSVColor.fromColor(widget.initialColor);
  }

  Color get _currentColor => _hsvColor.toColor();

  void _updateFromWheel(Offset localPos, double diameter) {
    final radius = diameter / 2.0;
    final dx = localPos.dx - radius;
    final dy = localPos.dy - radius;
    final dist = math.sqrt(dx * dx + dy * dy);
    final sat = (dist / radius).clamp(0.0, 1.0);
    final hue = (math.atan2(dx, -dy) * 180.0 / math.pi + 360.0) % 360.0;

    setState(() {
      _hsvColor = _hsvColor.withHue(hue).withSaturation(sat).withValue(1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentColor;
    const double wheelDiameter = 220;
    const double wheelRadius = wheelDiameter / 2.0;

    final angleRad = _hsvColor.hue * math.pi / 180.0;
    final rDist = _hsvColor.saturation * wheelRadius;
    final handleX = wheelRadius + rDist * math.sin(angleRad);
    final handleY = wheelRadius - rDist * math.cos(angleRad);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.outline, width: 1.4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x28001050),
                blurRadius: 22,
                offset: Offset(0, 10),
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
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: current,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Chọn Màu',
                      style: AppTypography.headlineSm(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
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
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Center(
                child: GestureDetector(
                  onPanDown: (d) =>
                      _updateFromWheel(d.localPosition, wheelDiameter),
                  onPanUpdate: (d) =>
                      _updateFromWheel(d.localPosition, wheelDiameter),
                  child: Container(
                    width: wheelDiameter,
                    height: wheelDiameter,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: ClipOval(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              gradient: SweepGradient(
                                transform: GradientRotation(-math.pi / 2),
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
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white,
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                                stops: const [0.0, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: (handleX - 11).clamp(0.0, wheelDiameter - 22),
                            top: (handleY - 11).clamp(0.0, wheelDiameter - 22),
                            child: IgnorePointer(
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: current,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.8,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black45,
                                      blurRadius: 5,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              FilledButton(
                onPressed: () => Navigator.of(context).pop(current),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  'Chọn Màu',
                  style: AppTypography.labelMd(color: AppColors.onPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
