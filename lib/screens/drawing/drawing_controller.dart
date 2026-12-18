import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../models/drawing_ai_models.dart';
import '../../models/models.dart';
import '../../services/character_service.dart';
import '../../services/drawing_ai_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_config.dart';
import '../../widgets/app_loading.dart';
import 'dialogs/ai_fallback_dialog.dart';
import 'dialogs/ai_recognition_dialog.dart';
import 'dialogs/approval_sent_dialog.dart';
import 'dialogs/character_preview_dialog.dart';
import 'dialogs/creation_limit_dialog.dart';
import 'dialogs/insufficient_credits_dialog.dart';
import 'drawing_styles.dart';
import 'drawing_types.dart';
import 'utils/flood_fill_helper.dart';

/// DrawingController (Tuong duong React Custom Hook `useDrawingScreen`)
/// Quan ly toan bo State, tuong tac Bang ve (Canvas), Lich su (Undo/Clear),
/// va Luong goi AI 2 giai doan (Phan tich net ve -> Sinh anh 3D -> Gui Ba Me duyet).
class DrawingController extends ChangeNotifier {
  final GlobalKey canvasKey = GlobalKey();

  int activeDrawMode = 0; // 0: Vẽ tay, 1: Chụp ngoài giấy
  int selectedColorIndex = 1; // Default: Cam cà rốt
  Color? customColor;
  double brushSize = 6.0;
  double eraserSize = 28.0;
  DrawingTool currentTool = DrawingTool.pen;
  String selectedPersonality = 'Dũng Sĩ';
  String? lastChildProfileId;

  Color get activeColor =>
      customColor ?? DrawingStyles.paletteColors[selectedColorIndex];

  // Flood fill state
  ui.Image? currentFillImage;
  final List<ui.Image> fillHistory = [];
  final List<DrawActionType> actionHistory = [];
  bool isFilling = false;
  bool _isWorkflowBusy = false;

  void setActiveDrawMode(int mode) {
    if (activeDrawMode == mode) return;
    activeDrawMode = mode;
    notifyListeners();
  }

  void selectTool(DrawingTool tool, {void Function(String msg)? onToast}) {
    currentTool = tool;
    notifyListeners();
  }

  void selectColor(int index) {
    selectedColorIndex = index;
    customColor = null;
    if (currentTool == DrawingTool.eraser) {
      currentTool = DrawingTool.pen;
    }
    notifyListeners();
  }

  void selectCustomColor(Color color) {
    customColor = color;
    if (currentTool == DrawingTool.eraser) {
      currentTool = DrawingTool.pen;
    }
    notifyListeners();
  }

  void setBrushSize(double size) {
    brushSize = size;
    if (currentTool == DrawingTool.eraser) {
      currentTool = DrawingTool.pen;
    }
    notifyListeners();
  }

  void setEraserSize(double size) {
    eraserSize = size;
    currentTool = DrawingTool.eraser;
    notifyListeners();
  }

  /// Undo the last action (either a stroke or a flood fill)
  void undo(AppState appState, {void Function(String msg)? onToast}) {
    if (actionHistory.isNotEmpty) {
      final lastAction = actionHistory.removeLast();
      if (lastAction == DrawActionType.fill) {
        if (fillHistory.isNotEmpty) {
          fillHistory.removeLast();
        }
        currentFillImage = fillHistory.isNotEmpty ? fillHistory.last : null;
        notifyListeners();
        onToast?.call('Đã hoàn tác lần đổ màu');
        return;
      }
    }
    if (appState.strokeLines.isNotEmpty) {
      appState.undoLastStroke();
      notifyListeners();
      onToast?.call('Đã hoàn tác nét vẽ');
    }
  }

  /// Clears both stroke lines and fill layers
  void clearCanvas(AppState appState, {void Function(String msg)? onToast}) {
    appState.clearCanvas();
    fillHistory.clear();
    currentFillImage = null;
    actionHistory.clear();
    notifyListeners();
    onToast?.call('Đã làm sạch bảng vẽ để bé vẽ lại từ đầu.');
  }

  /// Xử lý chạm đổ màu (BFS Flood Fill)
  Future<void> handleBucketTap(
    Offset localPos,
    Size size,
    AppState appState,
  ) async {
    if (isFilling) return;
    isFilling = true;

    final newImage = await FloodFillHelper.performFloodFill(
      tapPos: localPos,
      size: size,
      fillColor: activeColor,
      strokeLines: appState.strokeLines,
      currentFillImage: currentFillImage,
    );

    if (newImage != null) {
      fillHistory.add(newImage);
      currentFillImage = newImage;
      actionHistory.add(DrawActionType.fill);
      notifyListeners();
    }

    isFilling = false;
  }

  /// Bắt đầu nét vẽ hoặc tẩy
  void handlePanStart(Offset localPos, Size size, AppState appState) {
    final clampedX = localPos.dx.clamp(0.0, size.width);
    final clampedY = localPos.dy.clamp(0.0, size.height);
    final isEraser = (currentTool == DrawingTool.eraser);

    final paint = Paint()
      ..color = isEraser ? Colors.white : activeColor
      ..strokeCap = StrokeCap.round
      ..strokeWidth = isEraser ? eraserSize : brushSize;

    actionHistory.add(DrawActionType.stroke);
    appState.addStrokeLine([
      DrawingPoint(offset: Offset(clampedX, clampedY), paint: paint),
    ]);
    notifyListeners();
  }

  /// Nối dài nét vẽ hoặc tẩy
  void handlePanUpdate(Offset localPos, Size size, AppState appState) {
    final clampedX = localPos.dx.clamp(0.0, size.width);
    final clampedY = localPos.dy.clamp(0.0, size.height);
    final isEraser = (currentTool == DrawingTool.eraser);

    final paint = Paint()
      ..color = isEraser ? Colors.white : activeColor
      ..strokeCap = StrokeCap.round
      ..strokeWidth = isEraser ? eraserSize : brushSize;

    appState.appendPointToLastStroke(
      DrawingPoint(offset: Offset(clampedX, clampedY), paint: paint),
    );
    notifyListeners();
  }

  /// Chụp ảnh canvas WYSIWYG trả về PNG bytes
  Future<Uint8List?> captureCanvasBytes(AppState appState) async {
    // 1. Thử chụp từ RepaintBoundary
    try {
      final boundary =
          canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary != null) {
        final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
        final ByteData? byteData = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (byteData != null) {
          final pngBytes = byteData.buffer.asUint8List();
          debugPrint(
            '[DrawingController] Captured canvas via RepaintBoundary: ${pngBytes.length} bytes',
          );
          return pngBytes;
        }
      }
    } catch (e) {
      debugPrint('[DrawingController] RepaintBoundary capture warning: $e');
    }

    // 2. Dự phòng chụp bằng PictureRecorder
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 600, 600));
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 600, 600),
        Paint()..color = Colors.white,
      );
      if (currentFillImage != null) {
        canvas.drawImage(currentFillImage!, Offset.zero, Paint());
      }
      for (final line in appState.strokeLines) {
        if (line.isEmpty) continue;
        if (line.length == 1) {
          canvas.drawCircle(
            line[0].offset,
            line[0].paint.strokeWidth / 2,
            Paint()
              ..color = line[0].paint.color
              ..style = PaintingStyle.fill,
          );
        } else {
          for (int i = 0; i < line.length - 1; i++) {
            canvas.drawLine(line[i].offset, line[i + 1].offset, line[i].paint);
          }
        }
      }
      final picture = recorder.endRecording();
      final img = await picture.toImage(600, 600);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();
      debugPrint(
        '[DrawingController] Captured canvas via PictureRecorder: ${pngBytes?.length} bytes',
      );
      return pngBytes;
    } catch (e) {
      debugPrint('[DrawingController] Capture canvas error: $e');
      return null;
    }
  }

  /// Khởi chạy quy trình AI Transform (2 Giai đoạn)
  Future<void> startTransformWorkflow({
    required BuildContext context,
    required AppState appState,
    VoidCallback? onOpenCollection,
    required void Function(String msg) onToast,
    Uint8List? overrideBytes,
  }) async {
    if (_isWorkflowBusy) return;
    _isWorkflowBusy = true;
    try {
      // Đồng bộ nhanh số dư Credit & lượt tạo song song (giới hạn 5s để không làm treo bước gọi API)
      try {
        await Future.wait([
          appState.syncParentCreditsFromBackend(),
          appState.syncTodayDailyUsageFromBackend(),
        ]).timeout(const Duration(seconds: 5));
      } catch (_) {}
      if (!context.mounted) return;

      // 1. Kiểm tra giới hạn tạo nhân vật trong ngày
      if (!appState.canCreateCharacter) {
        _showCreationLimitDialog(context, onOpenLibrary: onOpenCollection);
        return;
      }

      // 2. Kiểm tra số dư Credits (cần tối thiểu 180 = 30 phân tích + 150 sinh 3D)
      if (appState.parentCredits < 180) {
        InsufficientCreditsDialog.show(
          context,
          requiredCredits: 180,
          currentCredits: appState.parentCredits,
        );
        return;
      }

      final Uint8List? canvasBytes;
      if (overrideBytes != null && overrideBytes.isNotEmpty) {
        canvasBytes = overrideBytes;
      } else {
        // 3. Kiểm tra nét vẽ trên canvas
        if (appState.strokeLines.isEmpty && currentFillImage == null) {
          onToast('Bé ơi, hãy vẽ bức tranh trước khi biến hình nhé.');
          return;
        }

        // Chụp ảnh canvas
        canvasBytes = await captureCanvasBytes(appState);
      }

      if (canvasBytes == null || canvasBytes.isEmpty) {
        onToast('Không thể xử lý bức tranh của bé, vui lòng thử lại.');
        return;
      }

      if (!context.mounted) return;

      // Hiển thị loading Giai đoạn 1
      _showStage1Loading(context);

      // Xác định childProfileId hợp lệ
      String? effectiveChildProfileId;
      if (appState.activeChildProfile != null &&
          AppConfig.isValidUuid(appState.activeChildProfile!.id)) {
        effectiveChildProfileId = appState.activeChildProfile!.id;
      } else if (appState.childProfiles.isNotEmpty) {
        final valid = appState.childProfiles.firstWhere(
          (p) =>
              AppConfig.isValidUuid(p.id) &&
              p.id != '00000000-0000-0000-0000-000000000000',
          orElse: () => appState.childProfiles.first,
        );
        if (AppConfig.isValidUuid(valid.id) &&
            valid.id != '00000000-0000-0000-0000-000000000000') {
          effectiveChildProfileId = valid.id;
        }
      }

      if (effectiveChildProfileId == null &&
          appState.userRole.toLowerCase() == 'child') {
        effectiveChildProfileId = AppConfig.extractUserIdFromJwt(
          appState.authToken,
        );
      }

      lastChildProfileId = effectiveChildProfileId;

      // Gọi API Giai đoạn 1: Phân tích nét vẽ
      final analyzeRes = await DrawingAiService.analyzeDrawing(
        bytes: canvasBytes,
        drawingType: activeDrawMode,
        childProfileId: effectiveChildProfileId,
        token: appState.authToken,
      );

      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // Đóng loading

      if (!analyzeRes.isSuccess || analyzeRes.data == null) {
        onToast(
          analyzeRes.errorMessage ??
              'Không thể phân tích hình vẽ. Vui lòng thử lại!',
        );
        return;
      }

      final analyzeData = analyzeRes.data!;

      // Đồng bộ số dư Credit & giới hạn còn lại từ BE
      appState.updateCreditsAndLimits(
        remainingCredits: analyzeData.remainingParentCredits,
        remainingLimit: analyzeData.remainingDailyCharacterLimit,
      );

      // Rẽ nhánh: Nếu AI chưa nhận diện rõ HOẶC không trả về gợi ý loại nhân vật nào -> Fallback dialog gọn gàng
      if (!analyzeData.isRecognized || analyzeData.suggestedCharTypes.isEmpty) {
        _showFallbackDialog(
          context: context,
          appState: appState,
          analyzeData: analyzeData,
          onOpenCollection: onOpenCollection,
          onToast: onToast,
        );
      } else {
        _showRecognizedDialog(
          context: context,
          appState: appState,
          analyzeData: analyzeData,
          onOpenCollection: onOpenCollection,
          onToast: onToast,
        );
      }
    } finally {
      _isWorkflowBusy = false;
    }
  }

  /// Giai đoạn 2: Gọi POST /api/drawings/generate-character để sinh ảnh nhân vật
  Future<void> executeStage2Generate({
    required BuildContext context,
    required AppState appState,
    required String drawingId,
    required String originalImageUrl,
    required String charTypeId,
    required String charTypeName,
    required String? standardizedPrompt,
    required String? childAdditionalIdea,
    required List<String>? detectedTags,
    required bool isRegenerate,
    String? previousPreviewCharacterId,
    VoidCallback? onOpenCollection,
    required void Function(String msg) onToast,
  }) async {
    await runStage2Generate(
      context: context,
      appState: appState,
      drawingId: drawingId,
      originalImageUrl: originalImageUrl,
      charTypeId: charTypeId,
      charTypeName: charTypeName,
      standardizedPrompt: standardizedPrompt,
      childAdditionalIdea: childAdditionalIdea,
      detectedTags: detectedTags,
      isRegenerate: isRegenerate,
      previousPreviewCharacterId: previousPreviewCharacterId,
      childProfileIdOverride: lastChildProfileId,
      onSubmittedClearCanvas: () => clearCanvas(appState),
      onOpenCollection: onOpenCollection,
      onToast: onToast,
      fromCollection: false,
    );
  }

  /// Mở lại pop-up xem trước cho nhân vật trạng thái Preview từ màn hình Góc Của Bé
  static Future<void> resumePreviewFromCollection({
    required BuildContext context,
    required AppState appState,
    required KidCharacter character,
    required VoidCallback onOpenDrawing,
    required void Function(String msg) onToast,
  }) async {
    final meta = appState.getPreviewMetadata(character.id);
    final effectiveTypeName =
        (meta != null && meta.charTypeName.isNotEmpty)
            ? meta.charTypeName
            : (character.personality.isNotEmpty
                  ? character.personality
                  : character.name);
    final effectiveOriginalUrl =
        (meta != null && meta.originalImageUrl.isNotEmpty)
            ? meta.originalImageUrl
            : character.drawingUrl;

    final genData = GenerateCharacterResponse(
      aiCharacterGenerateId: '',
      characterId: character.id,
      drawingId: meta?.drawingId ?? '',
      charTypeId: meta?.charTypeId ?? '',
      generateImageUrl: character.avatar3dUrl.isNotEmpty
          ? character.avatar3dUrl
          : character.drawingUrl,
      aiPromptUsed: character.description,
      aiGenStatus: 'Success',
      characterStatus: 'Preview',
    );

    await _showPreviewCharacterDialog(
      context: context,
      appState: appState,
      genData: genData,
      drawingId: meta?.drawingId ?? '',
      originalImageUrl: effectiveOriginalUrl,
      charTypeId: meta?.charTypeId ?? '',
      charTypeName: effectiveTypeName,
      standardizedPrompt: meta?.standardizedPrompt,
      childAdditionalIdea: meta?.childAdditionalIdea,
      detectedTags: meta?.detectedTags,
      initialName: character.name,
      canRegenerate: meta?.canRegenerate ?? false,
      onOpenDrawing: onOpenDrawing,
      onToast: onToast,
      fromCollection: true,
    );
  }

  /// Luồng dùng chung Giai đoạn 2 (tạo mới hoặc Tạo Lại từ Bé Vẽ / Góc Của Bé)
  static Future<void> runStage2Generate({
    required BuildContext context,
    required AppState appState,
    required String drawingId,
    required String originalImageUrl,
    required String charTypeId,
    required String charTypeName,
    required String? standardizedPrompt,
    required String? childAdditionalIdea,
    required List<String>? detectedTags,
    required bool isRegenerate,
    String? previousPreviewCharacterId,
    String? childProfileIdOverride,
    VoidCallback? onSubmittedClearCanvas,
    VoidCallback? onOpenCollection,
    VoidCallback? onOpenDrawing,
    required void Function(String msg) onToast,
    bool fromCollection = false,
  }) async {
    // Đồng bộ nhanh số dư Credit & lượt tạo song song (có giới hạn timeout ngắn để không chặn bước gọi generate-character)
    try {
      await Future.wait([
        appState.syncParentCreditsFromBackend(),
        appState.syncTodayDailyUsageFromBackend(),
      ]).timeout(const Duration(seconds: 5));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[DrawingController] Pre-generate sync skipped/timeout: $e');
      }
    }
    if (!context.mounted) {
      if (kDebugMode) {
        debugPrint('[DrawingController] Stage2 aborted: context unmounted before generate');
      }
      return;
    }

    // Chỉ kiểm tra lượt tạo trong ngày ở lần tạo đầu tiên;
    // Tạo Lại (isRegenerate: true) chỉ trừ Credit theo đúng BE, không trừ thêm lượt tạo
    if (!isRegenerate && !appState.canCreateCharacter) {
      if (kDebugMode) {
        debugPrint(
          '[DrawingController] Stage2 blocked: remainingCharacterLimit=${appState.remainingCharacterLimit} (isRegenerate=$isRegenerate)',
        );
      }
      _showCreationLimitDialog(context, onOpenLibrary: onOpenCollection);
      return;
    }

    final cost = isRegenerate ? 50 : 150;
    if (appState.parentCredits < cost) {
      if (kDebugMode) {
        debugPrint(
          '[DrawingController] Stage2 blocked: parentCredits=${appState.parentCredits} < cost=$cost',
        );
      }
      InsufficientCreditsDialog.show(
        context,
        requiredCredits: cost,
        currentCredits: appState.parentCredits,
      );
      return;
    }

    // Chỉ trừ tạm 1 lượt cục bộ khi tạo lần đầu (BE giữ tạm 1 lượt và hoàn lại nếu bé bấm Vẽ Lại);
    // Tạo Lại chỉ trừ Credit theo đúng BE
    if (!isRegenerate) {
      appState.useCharacterCreationAttempt();
    }

    // Hiển thị loading Giai đoạn 2
    _showStage2Loading(context, isRegenerate: isRegenerate);

    DrawingAiResult<GenerateCharacterResponse> genRes;
    try {
      genRes = await DrawingAiService.generateCharacter(
        request: GenerateCharacterRequest(
          drawingId: drawingId,
          charTypeId: charTypeId,
          standardizedPrompt: standardizedPrompt,
          childAdditionalIdea: childAdditionalIdea,
          detectedTags: detectedTags,
          isRegenerate: isRegenerate,
        ),
        token: appState.authToken,
      );
    } catch (e) {
      genRes = DrawingAiResult.failure(
        'Mèo Miu chưa kết nối được với máy chủ. Đã hoàn lại lượt tạo cho bé rồi nhé!',
      );
    }

    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // Đóng loading

    if (!genRes.isSuccess || genRes.data == null) {
      // Lỗi bên mobile / API: hoàn lại 1 lượt tạm (nếu là lần tạo đầu) & đồng bộ lại BE
      if (!isRegenerate) {
        appState.restoreCharacterCreationAttempt();
      }
      appState.syncTodayDailyUsageFromBackend();
      onToast(
        genRes.errorMessage ??
            'Mèo Miu chưa tạo được bạn nhỏ lúc này. Đã hoàn lại lượt tạo cho bé nhé!',
      );
      return;
    }

    final genData = genRes.data!;

    // Không thêm bản Preview vào danh sách nhân vật Góc Của Bé
    // (nhân vật chỉ được thêm vào Góc Của Bé khi bé bấm "Gửi Ba Mẹ Duyệt")
    if (previousPreviewCharacterId != null &&
        previousPreviewCharacterId.isNotEmpty &&
        previousPreviewCharacterId != genData.characterId) {
      appState.supersedePreviewCharacter(previousPreviewCharacterId);
    }

    // Đồng bộ chính xác Credit và lượt tạo còn lại từ Backend
    // (BE: tạo lần đầu giữ tạm -1 lượt & -150 Cr; Tạo Lại chỉ -50 Cr, KHÔNG gọi child-daily-usage-logs trừ thêm lượt)
    appState.updateCreditsAndLimits(
      remainingCredits: genData.remainingParentCredits,
      remainingLimit: genData.remainingDailyCharacterLimit,
    );
    appState.syncTodayDailyUsageFromBackend();

    if (!context.mounted) return;

    await _showPreviewCharacterDialog(
      context: context,
      appState: appState,
      genData: genData,
      drawingId: genData.drawingId.isNotEmpty ? genData.drawingId : drawingId,
      originalImageUrl: originalImageUrl,
      charTypeId:
          genData.charTypeId.isNotEmpty ? genData.charTypeId : charTypeId,
      charTypeName: charTypeName,
      standardizedPrompt: standardizedPrompt,
      childAdditionalIdea: childAdditionalIdea,
      detectedTags: detectedTags,
      childProfileIdOverride: childProfileIdOverride,
      canRegenerate: true,
      onSubmittedClearCanvas: onSubmittedClearCanvas,
      onOpenCollection: onOpenCollection,
      onOpenDrawing: onOpenDrawing,
      onToast: onToast,
      fromCollection: fromCollection,
    );
  }

  static Future<void> _showPreviewCharacterDialog({
    required BuildContext context,
    required AppState appState,
    required GenerateCharacterResponse genData,
    required String drawingId,
    required String originalImageUrl,
    required String charTypeId,
    required String charTypeName,
    required String? standardizedPrompt,
    required String? childAdditionalIdea,
    required List<String>? detectedTags,
    String? initialName,
    String? childProfileIdOverride,
    required bool canRegenerate,
    VoidCallback? onSubmittedClearCanvas,
    VoidCallback? onOpenCollection,
    VoidCallback? onOpenDrawing,
    required void Function(String msg) onToast,
    required bool fromCollection,
  }) async {
    await CharacterPreviewDialog.show(
      context,
      genResponse: genData,
      originalDrawingUrl: originalImageUrl,
      selectedTypeName: charTypeName,
      parentCredits: appState.parentCredits,
      initialName: initialName,
      canRegenerate: canRegenerate,
      onRetry: () async {
        if (fromCollection) {
          // Mở từ Góc Của Bé: chuyển thẳng sang màn hình Bé Vẽ (giữ nguyên bản Preview để bé không mất công đã tạo)
          onOpenDrawing?.call();
          onToast('Bé hãy vẽ một bức tranh mới thật xinh nhé!');
        } else {
          // Vẽ Lại: gọi POST /api/characters/{id}/cancel-preview để BE ẩn bản Preview và hoàn lại +1 lượt tạo
          // (chỉ trừ Credit đã gen, chỉ khi bé bấm "Gửi Ba Mẹ Duyệt" mới tính mất 1 lượt tạo trong ngày)
          final profileId =
              childProfileIdOverride ?? appState.effectiveChildProfileId;
          if (AppConfig.isValidUuid(genData.characterId)) {
            await CharacterService.cancelCharacterPreview(
              characterId: genData.characterId,
              childProfileId: profileId,
              token: appState.authToken,
            );
          }
          appState.supersedePreviewCharacter(genData.characterId);
          await appState.syncTodayDailyUsageFromBackend();
          onToast('Bé có thể vẽ lại bức tranh mới nhé!');
        }
      },
      onRegenerate: () {
        runStage2Generate(
          context: context,
          appState: appState,
          drawingId: drawingId,
          originalImageUrl: originalImageUrl,
          charTypeId: charTypeId,
          charTypeName: charTypeName,
          standardizedPrompt: standardizedPrompt,
          childAdditionalIdea: childAdditionalIdea,
          detectedTags: detectedTags,
          isRegenerate: true,
          previousPreviewCharacterId: genData.characterId,
          childProfileIdOverride: childProfileIdOverride,
          onSubmittedClearCanvas: onSubmittedClearCanvas,
          onOpenCollection: onOpenCollection,
          onOpenDrawing: onOpenDrawing,
          onToast: onToast,
          fromCollection: fromCollection,
        );
      },
      onConfirmAndSubmit: (finalName) async {
        final finalImg = genData.generateImageUrl;
        final finalDrawUrl =
            originalImageUrl.isNotEmpty ? originalImageUrl : finalImg;
        final profileId =
            childProfileIdOverride ?? appState.effectiveChildProfileId;

        // Gọi POST /api/characters/{id}/accept
        final result = await CharacterService.acceptCharacterPreview(
          characterId: genData.characterId,
          childProfileId: profileId,
          token: appState.authToken,
        );

        if (!result.isSuccess) {
          onToast(result.message);
          return;
        }

        // Cập nhật tên nhân vật lên máy chủ Backend nếu có
        if (finalName.isNotEmpty &&
            AppConfig.isValidUuid(genData.characterId)) {
          CharacterService.updateCharacterName(
            characterId: genData.characterId,
            newName: finalName,
            token: appState.authToken,
          ).ignore();
        }

        // Sau khi gửi accept thành công, chuyển trạng thái ngay sang Đang chờ duyệt (Pending)
        final parsedGenStatus = CharacterStatus.fromValue(
          genData.characterStatus,
        );
        final resolvedStatus = parsedGenStatus == CharacterStatus.approved
            ? CharacterStatus.approved
            : CharacterStatus.pending;

        final newChar = KidCharacter(
          id: genData.characterId,
          name: finalName,
          title: 'Nhân vật sáng tạo của bé',
          description:
              'Người bạn kỳ diệu được hóa phép từ chính nét vẽ tay của bé.',
          drawingUrl: finalDrawUrl,
          avatar3dUrl: finalImg,
          personality: charTypeName,
          assignedRole: charTypeName,
          status: resolvedStatus,
          isParentApproved: resolvedStatus == CharacterStatus.approved,
          voicePhrase:
              'Chào bé yêu! Tớ là bạn $finalName, cùng tớ phiêu lưu vào truyện cổ tích nào!',
          themeColor: AppColors.primaryContainer,
          createdAt: DateTime.now(),
        );

        appState.addNewCharacter(newChar);
        appState.removePreviewMetadata(genData.characterId);
        appState.setPersonality(charTypeName);
        appState.syncTodayDailyUsageFromBackend();
        onSubmittedClearCanvas?.call();

        if (context.mounted) {
          // Đóng CharacterPreviewDialog trước để không bị xếp chồng modal
          Navigator.of(context, rootNavigator: true).pop();

          ApprovalSentDialog.show(
            context,
            character: newChar,
            onDrawMore: () {
              if (fromCollection) {
                onOpenDrawing?.call();
              }
            },
            onOpenCollection: () => onOpenCollection?.call(),
          );
        }
      },
      onPlayVoice: () {
        onToast(
          'Bạn nhỏ: "Chào bé yêu! Tớ là bạn $charTypeName, cùng đi phiêu lưu vào truyện cổ tích nào!"',
        );
      },
    );
  }

  // --- PRIVATE DIALOG HELPERS ---

  void _showStage1Loading(BuildContext context) {
    _showKidFriendlyLoadingDialog(
      context,
      title: 'Mèo Miu Đang Ngắm Tranh...',
      subtitle: 'Bé chờ một xíu nhé, Mèo Miu đang xem tranh vẽ của bé nè!',
      accentColor: const Color(0xFFF59E0B),
    );
  }

  static void _showStage2Loading(
    BuildContext context, {
    required bool isRegenerate,
  }) {
    _showKidFriendlyLoadingDialog(
      context,
      title: 'Đang Biến Hình Phép Thuật...',
      subtitle: isRegenerate
          ? 'Mèo Miu đang vẽ lại một diện mạo mới thật lung linh cho bé!'
          : 'Mèo Miu đang thổi hồn để tạo nên người bạn tuyệt đẹp cho bé!',
      accentColor: const Color(0xFFF59E0B),
    );
  }

  static void _showKidFriendlyLoadingDialog(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Color accentColor,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
            decoration: DrawingStyles.dialogCardDecoration.copyWith(
              border: Border.all(
                color: const Color(0xFFFCD34D),
                width: 2.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.14),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.45),
                      width: 2.5,
                    ),
                  ),
                  child: const Center(child: AppLoadingLogo(size: 80)),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineMd(color: AppColors.onSurface)
                      .copyWith(fontWeight: FontWeight.w900, fontSize: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant)
                      .copyWith(height: 1.4, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 22),
                _RunningCatProgressBar(accentColor: accentColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void _showCreationLimitDialog(
    BuildContext context, {
    VoidCallback? onOpenLibrary,
  }) {
    CreationLimitDialog.show(context, onOpenLibrary: onOpenLibrary);
  }

  void _showFallbackDialog({
    required BuildContext context,
    required AppState appState,
    required AnalyzeDrawingResponse analyzeData,
    VoidCallback? onOpenCollection,
    required void Function(String msg) onToast,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AiFallbackDialog(
        analyzeData: analyzeData,
        availableCharTypes: appState.charTypes,
        onGenerate:
            ({
              required String drawingId,
              required String originalImageUrl,
              required String charTypeId,
              required String charTypeName,
              String? standardizedPrompt,
              String? childAdditionalIdea,
              List<String>? detectedTags,
              bool isRegenerate = false,
            }) {
              executeStage2Generate(
                context: context,
                appState: appState,
                drawingId: drawingId,
                originalImageUrl: originalImageUrl,
                charTypeId: charTypeId,
                charTypeName: charTypeName,
                standardizedPrompt: standardizedPrompt,
                childAdditionalIdea: childAdditionalIdea,
                detectedTags: detectedTags,
                isRegenerate: isRegenerate,
                onOpenCollection: onOpenCollection,
                onToast: onToast,
              );
            },
        onRedraw: () {},
        onShowToast: onToast,
      ),
    );
  }

  void _showRecognizedDialog({
    required BuildContext context,
    required AppState appState,
    required AnalyzeDrawingResponse analyzeData,
    VoidCallback? onOpenCollection,
    required void Function(String msg) onToast,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AiRecognitionDialog(
        analyzeData: analyzeData,
        fallbackCharTypes: appState.charTypes,
        onGenerate:
            ({
              required String drawingId,
              required String originalImageUrl,
              required String charTypeId,
              required String charTypeName,
              String? standardizedPrompt,
              String? childAdditionalIdea,
              List<String>? detectedTags,
              bool isRegenerate = false,
            }) {
              executeStage2Generate(
                context: context,
                appState: appState,
                drawingId: drawingId,
                originalImageUrl: originalImageUrl,
                charTypeId: charTypeId,
                charTypeName: charTypeName,
                standardizedPrompt: standardizedPrompt,
                childAdditionalIdea: childAdditionalIdea,
                detectedTags: detectedTags,
                isRegenerate: isRegenerate,
                onOpenCollection: onOpenCollection,
                onToast: onToast,
              );
            },
        onRedraw: () {},
      ),
    );
  }
}

/// Thanh loading chú mèo chạy lon ton đáng yêu dùng đồng bộ cho cả Analyze & Generate
class _RunningCatProgressBar extends StatefulWidget {
  final Color accentColor;

  const _RunningCatProgressBar({required this.accentColor});

  @override
  State<_RunningCatProgressBar> createState() => _RunningCatProgressBarState();
}

class _RunningCatProgressBarState extends State<_RunningCatProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double catSize = 44;
    const double trackHeight = 14;

    return SizedBox(
      height: catSize + 8,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          final travelWidth = math.max(0.0, maxWidth - catSize);

          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = _controller.value;
              final catLeft = travelWidth * t;
              final bounceY = -math.sin(t * 10 * math.pi).abs() * 5.0;
              final tilt = math.sin(t * 10 * math.pi) * 0.08;
              final progressWidth = (catLeft + catSize * 0.55).clamp(
                trackHeight,
                maxWidth,
              );

              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  // Đường chạy màu kem viền vàng ấm
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 4,
                    child: Container(
                      height: trackHeight,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFFFCD34D),
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                  // Dải màu chạy theo phía sau chú mèo
                  Positioned(
                    left: 0,
                    bottom: 4,
                    child: Container(
                      width: progressWidth,
                      height: trackHeight,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFFFDE68A),
                            widget.accentColor,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  // Chú mèo chạy nhảy lon ton
                  Positioned(
                    left: catLeft,
                    bottom: 6 - bounceY,
                    child: Transform.rotate(
                      angle: tilt,
                      child: child,
                    ),
                  ),
                ],
              );
            },
            child: Image.asset(
              kAppLoadingMascotAsset,
              width: catSize,
              height: catSize,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Text(
                '🐱',
                style: TextStyle(fontSize: 30),
              ),
            ),
          );
        },
      ),
    );
  }
}
