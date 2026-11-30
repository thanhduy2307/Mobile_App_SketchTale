import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../app_loading.dart';
import '../character_cutout_image.dart';

/// 16:9 Story Stage chuan hoa 100% theo Content Manager (CM - StoryPageRenderer.jsx):
/// - Tranh minh hoa 16:9 phu kin toan bo san khau.
/// - Cac slot nhan vat duoc dat dung vi tri (posX, posY), kich thuoc (scale), goc xoay (rotation), do mo (opacity) do CM quy dinh.
/// - Dong bo hoa: Chi hien thi nhan vat va phu de khi tranh nen da load hoan tat (tranh lo lung nhan vat khi chuyen trang).
/// - Hien thi phu de va thuong hieu SKETCHTALE truc tiep tren canvas o phia duoi giong het CM web.
class StoryCanvasView extends StatefulWidget {
  final String imageUrl;
  final String chapterTitle;
  final String category;
  final String? subtitleText;
  final List<StoryStageSlotItem> stageSlots;
  final KidCharacter? heroCharacter;

  const StoryCanvasView({
    super.key,
    required this.imageUrl,
    required this.chapterTitle,
    this.category = '',
    this.subtitleText,
    this.stageSlots = const [],
    this.heroCharacter,
  });

  @override
  State<StoryCanvasView> createState() => _StoryCanvasViewState();
}

class _StoryCanvasViewState extends State<StoryCanvasView> {
  bool _isBackgroundReady = false;
  double _backgroundAspectRatio = 1.5;
  ImageStream? _bgStream;
  ImageStreamListener? _bgListener;

  @override
  void initState() {
    super.initState();
    _checkInitialAssetBackground();
    _resolveBackgroundDimensions();
  }

  @override
  void didUpdateWidget(covariant StoryCanvasView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _cleanupBgStream();
      _isBackgroundReady = false;
      _backgroundAspectRatio = 1.5;
      _checkInitialAssetBackground();
      _resolveBackgroundDimensions();
    }
  }

  @override
  void dispose() {
    _cleanupBgStream();
    super.dispose();
  }

  void _cleanupBgStream() {
    if (_bgStream != null && _bgListener != null) {
      _bgStream!.removeListener(_bgListener!);
    }
    _bgStream = null;
    _bgListener = null;
  }

  void _resolveBackgroundDimensions() {
    final cleanUrl = widget.imageUrl.trim();
    final isInvalid = cleanUrl.isEmpty ||
        cleanUrl.toLowerCase() == 'string' ||
        cleanUrl.toLowerCase().endsWith('/string') ||
        cleanUrl.toLowerCase() == 'null';

    final ImageProvider provider = isInvalid
        ? const AssetImage('assets/images/Br.png')
        : (cleanUrl.startsWith('assets/')
            ? AssetImage(cleanUrl) as ImageProvider
            : NetworkImage(cleanUrl));

    final stream = provider.resolve(ImageConfiguration.empty);
    _bgStream = stream;
    _bgListener = ImageStreamListener(
      (ImageInfo info, bool synchronousCall) {
        final w = info.image.width.toDouble();
        final h = info.image.height.toDouble();
        final aspect = (w > 0 && h > 0) ? (w / h) : 1.5;
        if (mounted) {
          if ((_backgroundAspectRatio - aspect).abs() > 0.001 ||
              !_isBackgroundReady) {
            setState(() {
              _backgroundAspectRatio = aspect;
              _isBackgroundReady = true;
            });
          }
        }
      },
      onError: (_, _) {
        if (mounted && !_isBackgroundReady) {
          setState(() {
            _isBackgroundReady = true;
          });
        }
      },
    );
    stream.addListener(_bgListener!);
  }

  void _checkInitialAssetBackground() {
    final cleanUrl = widget.imageUrl.trim();
    if (cleanUrl.isEmpty ||
        cleanUrl.toLowerCase() == 'string' ||
        cleanUrl.toLowerCase().endsWith('/string') ||
        cleanUrl.toLowerCase() == 'null' ||
        cleanUrl.startsWith('assets/')) {
      _isBackgroundReady = true;
    }
  }

  void _onBackgroundFrameLoaded() {
    if (!_isBackgroundReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isBackgroundReady) {
          setState(() {
            _isBackgroundReady = true;
          });
        }
      });
    }
  }

  Widget _buildBackgroundArt() {
    final cleanUrl = widget.imageUrl.trim();
    final isInvalid = cleanUrl.isEmpty ||
        cleanUrl.toLowerCase() == 'string' ||
        cleanUrl.toLowerCase().endsWith('/string') ||
        cleanUrl.toLowerCase() == 'null';

    if (isInvalid) {
      return Image.asset(
        'assets/images/Br.png',
        fit: BoxFit.fill,
        errorBuilder: (_, _, _) => _missingBackgroundFallback(),
      );
    }
    if (cleanUrl.startsWith('assets/')) {
      return Image.asset(
        cleanUrl,
        fit: BoxFit.fill,
        frameBuilder: (context, child, frame, wasSync) {
          if (wasSync || frame != null) {
            _onBackgroundFrameLoaded();
          }
          return child;
        },
        errorBuilder: (_, _, _) => Image.asset(
          'assets/images/Br.png',
          fit: BoxFit.fill,
          errorBuilder: (_, _, _) => _missingBackgroundFallback(),
        ),
      );
    }
    return Image.network(
      cleanUrl,
      fit: BoxFit.fill,
      loadingBuilder: appImageLoadingBuilder,
      frameBuilder: (context, child, frame, wasSync) {
        if (wasSync || frame != null) {
          _onBackgroundFrameLoaded();
        }
        return child;
      },
      errorBuilder: (_, _, _) => Image.asset(
        'assets/images/Br.png',
        fit: BoxFit.fill,
        errorBuilder: (_, _, _) => _missingBackgroundFallback(),
      ),
    );
  }

  Widget _missingBackgroundFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDCE8D8), Color(0xFFB8D4C8)],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.auto_stories_rounded,
          color: Colors.white70,
          size: 48,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedSlots = List<StoryStageSlotItem>.from(widget.stageSlots)
      ..sort((a, b) => a.slot.layer.compareTo(b.slot.layer));

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFDF8EE),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.outline.withValues(alpha: 0.8),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E001050),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stageSize = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                // 1. Tranh minh hoa cua trang truyen (sach dep, khong co phu de de len anh)
                Positioned.fill(child: _buildBackgroundArt()),

                // 2. Character Layer: Chi hien thi khi anh nen da ve xong de khong bi tro lo lung
                AnimatedOpacity(
                  opacity: _isBackgroundReady ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (sortedSlots.isNotEmpty)
                        for (final item in sortedSlots)
                          _StageSlotActorWidget(
                            key: ValueKey('cm-slot-${item.slot.id}'),
                            item: item,
                            stageSize: stageSize,
                            backgroundAspectRatio: _backgroundAspectRatio,
                          )
                      else if (widget.heroCharacter != null &&
                          widget.heroCharacter!.avatarAsset.isNotEmpty)
                        Positioned(
                          left: stageSize.width * 0.5 - 60,
                          top: stageSize.height * 0.5 - 60,
                          width: 120,
                          height: 120,
                          child: CharacterCutoutImage(
                            imageUrl: widget.heroCharacter!.avatarAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Hien thi nhan vat vao dung slot 0..100% cua Content Manager (CM):
/// - Tinh toan vi tri chinh xac theo toa do % cua CM (StoryPageRenderer.jsx)
/// - Ap dung dung scale, anchor, goc xoay va lat ngang (flip)
/// - Hoan toan la phep bien doi 2D sach se, khong lam bien dang 3D perspective
class _StageSlotActorWidget extends StatelessWidget {
  final StoryStageSlotItem item;
  final Size stageSize;
  final double backgroundAspectRatio;

  const _StageSlotActorWidget({
    super.key,
    required this.item,
    required this.stageSize,
    this.backgroundAspectRatio = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    final rect = item.renderState.computeStageRect(
      stageSize,
      anchor: item.slot.anchor,
      baseWidthPercent: 24.0,
      backgroundAspectRatio: backgroundAspectRatio,
    );

    final rotZ = item.renderState.rotation * math.pi / 180.0;

    return Positioned(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: Opacity(
        opacity: item.renderState.opacity.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..scale(item.flipHorizontal ? -1.0 : 1.0, 1.0),
          child: Transform.rotate(
            angle: rotZ,
            alignment: Alignment.center,
            child: CharacterCutoutImage(
              imageUrl: item.imageUrl,
              fallbackAssetPath: item.fallbackAssetPath,
              fit: BoxFit.contain,
              errorFallbackBuilder: () => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
