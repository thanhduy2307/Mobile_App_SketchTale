import 'dart:convert';
import 'package:flutter/material.dart';
import '../utils/app_config.dart';
import 'backend_enums.dart';
import 'vocabulary_template.dart';
import 'story_quiz_template.dart';
import 'story_role_template.dart';
import 'story_animation.dart';
export 'backend_enums.dart';
export 'child_daily_usage_log.dart';
export 'child_profile.dart';
export 'vocabulary_template.dart';
export 'story_quiz_template.dart';
export 'story_role_template.dart';
export 'story_animation.dart';
export 'reading_log_quiz.dart';
export 'auth_models.dart';
export 'character_mapping.dart';
export 'generated_story.dart';
export 'char_type.dart';
export 'content_report.dart';
export 'credit_cost.dart';
export 'drawing_ai_models.dart';

/// Represents a stroke point drawn on the canvas
class DrawingPoint {
  final Offset offset;
  final Paint paint;

  const DrawingPoint({
    required this.offset,
    required this.paint,
  });
}

/// Represents a character drawn and animated by the kid
class KidCharacter {
  final String id;
  final String name;
  final String title;
  final String description;
  final String drawingUrl;
  final String avatar3dUrl;
  final CharacterStatus? status;
  final bool isParentApproved;
  final String voicePhrase;
  final Color themeColor;
  final String? assignedRole; // e.g. "Hiệp Sĩ Rồng Con", "Dũng Sĩ", "Thỏ Trắng"
  final String personality; // "Dũng Sĩ", "Thú Cưng", "Phù Thủy"
  final DateTime createdAt;

  const KidCharacter({
    required this.id,
    required this.name,
    required this.title,
    required this.description,
    required this.drawingUrl,
    required this.avatar3dUrl,
    this.status,
    required this.isParentApproved,
    required this.voicePhrase,
    required this.themeColor,
    this.assignedRole,
    this.personality = 'Dũng Sĩ',
    required this.createdAt,
  });

  /// Avatar URL (ưu tiên ảnh 3D, nếu chưa có thì dùng ảnh nét vẽ)
  String get avatarAsset => avatar3dUrl.isNotEmpty ? avatar3dUrl : drawingUrl;

  /// Status an toàn không bao giờ null, tự động ánh xạ theo enum backend
  CharacterStatus get effectiveStatus {
    if (status != null) return status!;
    return isParentApproved ? CharacterStatus.approved : CharacterStatus.preview;
  }

  KidCharacter copyWith({
    String? name,
    String? title,
    String? description,
    String? drawingUrl,
    String? avatar3dUrl,
    CharacterStatus? status,
    bool? isParentApproved,
    String? voicePhrase,
    Color? themeColor,
    String? assignedRole,
    String? personality,
  }) {
    final newStatus = status ?? this.status ?? (isParentApproved == true ? CharacterStatus.approved : CharacterStatus.preview);
    final bool newApproved = isParentApproved ??
        (newStatus == CharacterStatus.approved ? true : this.isParentApproved);
    return KidCharacter(
      id: id,
      name: name ?? this.name,
      title: title ?? this.title,
      description: description ?? this.description,
      drawingUrl: drawingUrl ?? this.drawingUrl,
      avatar3dUrl: avatar3dUrl ?? this.avatar3dUrl,
      status: newStatus,
      isParentApproved: newApproved,
      voicePhrase: voicePhrase ?? this.voicePhrase,
      themeColor: themeColor ?? this.themeColor,
      assignedRole: assignedRole ?? this.assignedRole,
      personality: personality ?? this.personality,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    final s = effectiveStatus;
    return {
      'id': id,
      'status': s.index,
      'characterStatus': s.name,
      'name': name,
      'title': title,
      'description': description,
      'drawingUrl': drawingUrl,
      'avatar3dUrl': avatar3dUrl,
      'isParentApproved': isParentApproved,
      'voicePhrase': voicePhrase,
      'themeColor': themeColor.toARGB32(),
      if (assignedRole != null) 'assignedRole': assignedRole,
      'personality': personality,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory KidCharacter.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['parentApprovalStatus'] ??
        json['characterStatus'] ??
        json['status'] ??
        json['approvalStatus'];
    final CharacterStatus charStatus;
    if (rawStatus != null) {
      charStatus = CharacterStatus.fromValue(rawStatus);
    } else if (json['isParentApproved'] == true || json['isApproved'] == true || json['parentApproved'] == true) {
      charStatus = CharacterStatus.approved;
    } else {
      charStatus = CharacterStatus.preview;
    }

    final bool isApproved = charStatus == CharacterStatus.approved ||
        json['isParentApproved'] == true ||
        json['isApproved'] == true ||
        json['parentApproved'] == true;

    final charId = json['characterId']?.toString() ??
        json['id']?.toString() ??
        '';
    final charName = json['characterName']?.toString() ??
        json['name']?.toString() ??
        'Bạn 3D';
    final pronoun = json['defaultPronoun']?.toString() ?? '';
    final prompt = json['aiPromptUsed']?.toString() ??
        json['description']?.toString() ??
        '';
    final rawAvatar = json['finalImageUrl']?.toString() ??
        json['avatar3dUrl']?.toString() ??
        '';
    final rawDrawing = json['originalDrawingUrl']?.toString() ??
        json['drawingUrl']?.toString() ??
        '';
    final avatar3dUrl = AppConfig.resolveImageUrl(rawAvatar);
    final drawingUrl = AppConfig.resolveImageUrl(rawDrawing);

    return KidCharacter(
      id: charId,
      name: charName,
      title: pronoun.isNotEmpty
          ? pronoun
          : (json['title']?.toString() ?? 'Nhân vật sáng tạo của bé'),
      description: prompt,
      drawingUrl: drawingUrl,
      avatar3dUrl: avatar3dUrl,
      status: charStatus,
      isParentApproved: isApproved,
      voicePhrase: json['voicePhrase']?.toString() ??
          'Chào bé yêu, tớ là bạn $charName!',
      themeColor: json['themeColor'] != null
          ? Color((json['themeColor'] as num).toInt())
          : const Color(0xFFF59E0B),
      assignedRole: json['assignedRole']?.toString() ??
          (pronoun.isNotEmpty ? pronoun : null),
      personality: pronoun.isNotEmpty
          ? pronoun
          : (json['personality']?.toString() ?? 'Dũng Sĩ'),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// A vocabulary highlight inside a story
class VocabItem {
  final String word;
  final String phonetic;
  final String definition;
  final String iconName;

  const VocabItem({
    required this.word,
    required this.phonetic,
    required this.definition,
    this.iconName = 'shield',
  });
}

/// Represents a Character Slot Template on a Story Page (/api/story-pages/{pageId}/slots)
/// Coordinates `posX` and `posY` are stage percentages (0..100) matching Content Manager Studio.
class CharacterSlotTemplate {
  final String id;
  final String storyPageId;
  final String? storyRoleTemplateId;
  final double posX;
  final double posY;
  final double scale;
  final double rotation;
  final int layer;
  final String anchor;
  final String? assetUrl;
  final bool flipHorizontal;
  final int status;
  final List<StoryAnimationClip> animationClips;
  final bool isImageObject;
  final String? displayLabel;

  const CharacterSlotTemplate({
    required this.id,
    required this.storyPageId,
    this.storyRoleTemplateId,
    this.posX = 40.0,
    this.posY = 80.0,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.layer = 1,
    this.anchor = 'center',
    this.assetUrl,
    this.flipHorizontal = false,
    this.status = 1,
    this.animationClips = const [],
    this.isImageObject = false,
    this.displayLabel,
  });

  String get fullAssetUrl => AppConfig.resolveImageUrl(assetUrl);

  factory CharacterSlotTemplate.fromJson(Map<String, dynamic> json) {
    double parseNum(dynamic val, double fallback) {
      if (val is num) return val.toDouble();
      if (val != null) return double.tryParse(val.toString()) ?? fallback;
      return fallback;
    }

    final rawX = json['posX'] ?? json['PosX'] ?? json['x'];
    final rawY = json['posY'] ?? json['PosY'] ?? json['y'];
    final rawScale = json['scale'] ?? json['Scale'];
    final rawRotation = json['rotation'] ?? json['Rotation'];
    final rawLayer = json['layer'] ?? json['Layer'];
    final rawFlip = json['flipHorizontal'] ?? json['FlipHorizontal'] ?? json['flip'];

    return CharacterSlotTemplate(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      storyPageId: (json['storyPageId'] ?? json['StoryPageId'] ?? json['pageId'] ?? '').toString(),
      storyRoleTemplateId: (json['storyRoleTemplateId'] ?? json['StoryRoleTemplateId'] ?? json['roleId'])?.toString(),
      posX: parseNum(rawX, 40.0),
      posY: parseNum(rawY, 80.0),
      scale: parseNum(rawScale, 1.0),
      rotation: parseNum(rawRotation, 0.0),
      layer: rawLayer is int ? rawLayer : int.tryParse(rawLayer?.toString() ?? '') ?? 1,
      anchor: (json['anchor'] ?? json['Anchor'] ?? 'center').toString(),
      assetUrl: (json['assetUrl'] ?? json['AssetUrl'])?.toString(),
      flipHorizontal: rawFlip == true || rawFlip?.toString() == 'true',
      status: json['status'] is int ? json['status'] as int : 1,
      animationClips: StoryAnimationClip.parsePageClips(json),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'storyPageId': storyPageId,
      if (storyRoleTemplateId != null) 'storyRoleTemplateId': storyRoleTemplateId,
      'posX': posX,
      'posY': posY,
      'scale': scale,
      if (rotation != 0.0) 'rotation': rotation,
      if (layer != 1) 'layer': layer,
      if (anchor != 'center') 'anchor': anchor,
      if (assetUrl != null) 'assetUrl': assetUrl,
      'flipHorizontal': flipHorizontal,
      'status': status,
      if (animationClips.isNotEmpty)
        'animationClips': animationClips.map((c) => c.toJson()).toList(),
    };
  }

  CharacterSlotTemplate copyWith({
    String? id,
    String? storyPageId,
    String? storyRoleTemplateId,
    double? posX,
    double? posY,
    double? scale,
    double? rotation,
    int? layer,
    String? anchor,
    String? assetUrl,
    bool? flipHorizontal,
    int? status,
    List<StoryAnimationClip>? animationClips,
    bool? isImageObject,
    String? displayLabel,
  }) {
    return CharacterSlotTemplate(
      id: id ?? this.id,
      storyPageId: storyPageId ?? this.storyPageId,
      storyRoleTemplateId: storyRoleTemplateId ?? this.storyRoleTemplateId,
      posX: posX ?? this.posX,
      posY: posY ?? this.posY,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      layer: layer ?? this.layer,
      anchor: anchor ?? this.anchor,
      assetUrl: assetUrl ?? this.assetUrl,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      status: status ?? this.status,
      animationClips: animationClips ?? this.animationClips,
      isImageObject: isImageObject ?? this.isImageObject,
      displayLabel: displayLabel ?? this.displayLabel,
    );
  }
}

/// Item phụ đề trong Timeline của trang truyện (từ compositionJson.subtitles)
class StoryPageSubtitleItem {
  final String id;
  final String text;
  final double startMs;
  final double durationMs;

  const StoryPageSubtitleItem({
    required this.id,
    required this.text,
    required this.startMs,
    required this.durationMs,
  });

  factory StoryPageSubtitleItem.fromJson(Map<String, dynamic> json) {
    final start = (json['startMs'] is num)
        ? (json['startMs'] as num).toDouble()
        : double.tryParse(json['startMs']?.toString() ?? '') ?? 0.0;
    final duration = (json['durationMs'] is num)
        ? (json['durationMs'] as num).toDouble()
        : double.tryParse(json['durationMs']?.toString() ?? '') ?? 4000.0;
    return StoryPageSubtitleItem(
      id: json['id']?.toString() ?? '',
      text: (json['text'] ?? json['content'] ?? '').toString().trim(),
      startMs: start,
      durationMs: duration,
    );
  }
}

/// Thông tin mở rộng của một Slot trong `compositionJson.slotExtensions` & `compositionJson.assets`
class StorySlotExtensionMeta {
  final String slotId;
  final int layer;
  final double rotation;
  final String anchor;
  final String? roleId;
  final String? roleName;
  final String? assetUrl;

  const StorySlotExtensionMeta({
    required this.slotId,
    this.layer = 1,
    this.rotation = 0.0,
    this.anchor = 'center',
    this.roleId,
    this.roleName,
    this.assetUrl,
  });
}

/// Parse và quản lý Timeline compositionJson của từng trang truyện:
/// - Trích xuất phụ đề subtitles theo thời gian thực (startMs, durationMs, text)
/// - Ghép fullSubtitleText thay thế triệt để rawText cũ của server
/// - Trích xuất audio, animation clips, slotExtensions và assets từ timeline
class StoryPageComposition {
  final String? rawJson;
  final List<StoryPageSubtitleItem> subtitles;
  final String fullSubtitleText;
  final String? audioUrl;
  final double? timelineDurationMs;
  final List<StoryAnimationClip> animationClips;
  final List<CharacterSlotTemplate> slots;
  final List<CharacterSlotTemplate> imageObjects;
  final Map<String, StorySlotExtensionMeta> slotExtensions;
  final String backgroundMode;
  final String? backgroundAssetId;
  final String? backgroundUrl;
  final double backgroundScale;
  final double backgroundOffsetX;
  final double backgroundOffsetY;

  const StoryPageComposition({
    this.rawJson,
    this.subtitles = const [],
    this.fullSubtitleText = '',
    this.audioUrl,
    this.timelineDurationMs,
    this.animationClips = const [],
    this.slots = const [],
    this.imageObjects = const [],
    this.slotExtensions = const {},
    this.backgroundMode = '',
    this.backgroundAssetId,
    this.backgroundUrl,
    this.backgroundScale = 1.0,
    this.backgroundOffsetX = 0.0,
    this.backgroundOffsetY = 0.0,
  });

  factory StoryPageComposition.parse(dynamic rawInput, {String fallbackText = ''}) {
    if (rawInput == null) {
      return StoryPageComposition(
        fullSubtitleText: _cleanText(fallbackText),
      );
    }

    dynamic map;
    String? rawJsonStr;
    if (rawInput is String) {
      rawJsonStr = rawInput;
      final trimmed = rawInput.trim();
      if (trimmed.isNotEmpty && trimmed != 'string' && trimmed != 'null') {
        try {
          map = jsonDecode(trimmed);
        } catch (_) {}
      }
    } else if (rawInput is Map) {
      map = rawInput;
    }

    if (map is! Map) {
      return StoryPageComposition(
        rawJson: rawJsonStr,
        fullSubtitleText: _cleanText(fallbackText),
      );
    }

    // 1. Parse Subtitles từ timeline của Content Manager
    final parsedSubtitles = <StoryPageSubtitleItem>[];
    final rawSubtitles = map['subtitles'] ?? map['Subtitles'];
    if (rawSubtitles is List) {
      for (final item in rawSubtitles) {
        if (item is Map) {
          final sub = StoryPageSubtitleItem.fromJson(Map<String, dynamic>.from(item));
          if (sub.text.isNotEmpty &&
              sub.text.toLowerCase() != 'string' &&
              sub.text.toLowerCase() != 'null') {
            parsedSubtitles.add(sub);
          }
        }
      }
      parsedSubtitles.sort((a, b) => a.startMs.compareTo(b.startMs));
    }

    // Ghép các câu phụ đề theo thứ tự timeline thành một đoạn văn bản hoàn chỉnh
    String extractedText = '';
    if (parsedSubtitles.isNotEmpty) {
      extractedText = parsedSubtitles.map((s) => s.text).join(' ').trim();
    } else {
      final singleSub = map['subtitleText'] ??
          map['SubtitleText'] ??
          map['subtitle'] ??
          map['Subtitle'] ??
          map['text'] ??
          map['Text'];
      extractedText = _cleanText(singleSub?.toString() ?? '');
    }

    final finalSubtitleText = extractedText.isNotEmpty
        ? extractedText
        : _cleanText(fallbackText);

    // 2. Parse Audio từ assets trong timeline nếu audio bên ngoài root bị null
    String? audioUrl;
    final rawAssets = map['assets'] ?? map['Assets'];
    if (rawAssets is List) {
      for (final asset in rawAssets) {
        if (asset is Map) {
          final kind = asset['kind']?.toString().toLowerCase();
          final mime = asset['mimeType']?.toString().toLowerCase();
          final url = asset['url']?.toString().trim();
          if ((kind == 'audio' || (mime != null && mime.contains('audio'))) &&
              url != null &&
              url.isNotEmpty &&
              url != 'string') {
            audioUrl = url;
            break;
          }
        }
      }
    }

    // 3. Timeline duration
    double? timelineDuration;
    final rawTracks = map['audioTracks'] ?? map['AudioTracks'];
    if (rawTracks is List && rawTracks.isNotEmpty) {
      final firstTrack = rawTracks.first;
      if (firstTrack is Map && firstTrack['durationMs'] is num) {
        timelineDuration = (firstTrack['durationMs'] as num).toDouble();
      }
    }
    if (timelineDuration == null && parsedSubtitles.isNotEmpty) {
      final lastSub = parsedSubtitles.last;
      timelineDuration = lastSub.startMs + lastSub.durationMs;
    }

    // 4. Parse assets & slotExtensions từ compositionJson (chứa URL ảnh nền, ảnh nhân vật, roleId, tên vai, layer, rotation, anchor của từng trang)
    final imageAssetById = <String, ({String url, String name})>{};
    final imageAssetByIdLower = <String, ({String url, String name})>{};
    if (rawAssets is List) {
      for (final asset in rawAssets) {
        if (asset is Map) {
          final aId = asset['id']?.toString().trim() ?? '';
          final aKind = asset['kind']?.toString().toLowerCase() ?? '';
          final aUrl = asset['url']?.toString().trim() ?? '';
          final aName = asset['name']?.toString().trim() ?? '';
          if (aId.isNotEmpty &&
              aUrl.isNotEmpty &&
              aUrl.toLowerCase() != 'string' &&
              aUrl.toLowerCase() != 'null' &&
              (aKind == 'image' || aId.startsWith('role-default:'))) {
            final info = (url: aUrl, name: aName);
            imageAssetById[aId] = info;
            imageAssetByIdLower[aId.toLowerCase()] = info;
          }
        }
      }
    }

    final parsedSlotExtensions = <String, StorySlotExtensionMeta>{};
    final rawSlotExt = map['slotExtensions'] ?? map['SlotExtensions'];
    if (rawSlotExt is Map) {
      for (final entry in rawSlotExt.entries) {
        final slotId = entry.key.toString().trim();
        final val = entry.value;
        if (slotId.isEmpty || val is! Map) continue;
        final extMap = Map<String, dynamic>.from(val);
        final layerVal = extMap['layer'];
        final rotVal = extMap['rotation'];
        final anchorVal = extMap['anchor']?.toString().trim();
        final assetId = extMap['assetId']?.toString().trim() ?? '';

        String? roleId;
        if (assetId.startsWith('role-default:')) {
          roleId = assetId.substring('role-default:'.length).trim();
        }
        final assetInfo = imageAssetById[assetId];
        String? roleName;
        if (assetInfo != null && assetInfo.name.isNotEmpty) {
          final parts = assetInfo.name.split('·');
          roleName = parts.last.trim();
        }

        parsedSlotExtensions[slotId.toLowerCase()] = StorySlotExtensionMeta(
          slotId: slotId,
          layer: layerVal is int
              ? layerVal
              : int.tryParse(layerVal?.toString() ?? '') ?? 1,
          rotation: rotVal is num
              ? rotVal.toDouble()
              : double.tryParse(rotVal?.toString() ?? '') ?? 0.0,
          anchor: (anchorVal != null && anchorVal.isNotEmpty)
              ? anchorVal
              : 'center',
          roleId: (roleId != null && roleId.isNotEmpty) ? roleId : null,
          roleName: (roleName != null && roleName.isNotEmpty) ? roleName : null,
          assetUrl: assetInfo?.url,
        );
      }
    }

    // 5. Animation clips và slots từ timeline compositionJson
    final clips = StoryAnimationClip.parsePageClips(Map<String, dynamic>.from(map));
    final rawCompSlots = map['slots'] ??
        map['Slots'] ??
        map['characterSlots'] ??
        map['CharacterSlots'];
    final compSlots = rawCompSlots is List
        ? rawCompSlots
            .whereType<Map>()
            .map((s) => CharacterSlotTemplate.fromJson(Map<String, dynamic>.from(s)))
            .toList()
        : const <CharacterSlotTemplate>[];

    // 5b. Parse imageObjects (Ảnh phụ đặt trên sân khấu 16:9 theo StoryPageRenderer.jsx)
    final parsedImageObjects = <CharacterSlotTemplate>[];
    final rawImageObjects = map['imageObjects'] ?? map['ImageObjects'];
    if (rawImageObjects is List) {
      double parseObjNum(dynamic val, double fallback) {
        if (val is num) return val.toDouble();
        if (val != null) return double.tryParse(val.toString()) ?? fallback;
        return fallback;
      }

      for (final rawObj in rawImageObjects) {
        if (rawObj is! Map) continue;
        final obj = Map<String, dynamic>.from(rawObj);
        final objId = (obj['id'] ?? obj['Id'] ?? '').toString().trim();
        if (objId.isEmpty) continue;
        final assetId = (obj['assetId'] ?? obj['AssetId'] ?? '').toString().trim();
        final matchedAsset =
            imageAssetById[assetId] ?? imageAssetByIdLower[assetId.toLowerCase()];
        final directUrl = _cleanText(
          (obj['url'] ?? obj['assetUrl'] ?? obj['imageUrl'])?.toString() ?? '',
        );
        final resolvedUrl = (matchedAsset != null && matchedAsset.url.isNotEmpty)
            ? matchedAsset.url
            : directUrl;
        if (resolvedUrl.isEmpty) continue;

        final rawLayer = obj['layer'] ?? obj['Layer'];
        final rawFlip = obj['flip'] ?? obj['flipHorizontal'] ?? obj['Flip'];
        final rawAnchor = (obj['anchor'] ?? obj['Anchor'])?.toString().trim();
        final rawName = (obj['name'] ?? obj['Name'])?.toString().trim();

        parsedImageObjects.add(
          CharacterSlotTemplate(
            id: objId,
            storyPageId: '',
            storyRoleTemplateId: null,
            posX: parseObjNum(obj['x'] ?? obj['posX'], 50.0),
            posY: parseObjNum(obj['y'] ?? obj['posY'], 50.0),
            scale: parseObjNum(obj['scale'] ?? obj['Scale'], 1.0),
            rotation: parseObjNum(obj['rotation'] ?? obj['Rotation'], 0.0),
            layer: rawLayer is int
                ? rawLayer
                : int.tryParse(rawLayer?.toString() ?? '') ?? 1,
            anchor: (rawAnchor != null && rawAnchor.isNotEmpty)
                ? rawAnchor
                : 'center',
            assetUrl: resolvedUrl,
            flipHorizontal: rawFlip == true || rawFlip?.toString() == 'true',
            isImageObject: true,
            displayLabel: (rawName != null && rawName.isNotEmpty)
                ? rawName
                : 'Ảnh phụ',
          ),
        );
      }
    }

    // 6. Background mode, assetId/url và transform (scale, offsetX, offsetY) từ compositionJson.background của CM
    String bgMode = '';
    String? bgAssetId;
    String? bgUrl;
    double bgScale = 1.0;
    double bgOffsetX = 0.0;
    double bgOffsetY = 0.0;
    final rawBg = map['background'] ?? map['Background'];
    if (rawBg is Map) {
      double parseBgNum(dynamic val, double fallback) {
        if (val is num) return val.toDouble();
        if (val != null) return double.tryParse(val.toString()) ?? fallback;
        return fallback;
      }

      bgMode =
          (rawBg['mode'] ?? rawBg['Mode'])?.toString().trim().toLowerCase() ??
              '';
      final rawAssetId =
          (rawBg['assetId'] ?? rawBg['AssetId'])?.toString().trim() ?? '';
      if (rawAssetId.isNotEmpty && rawAssetId.toLowerCase() != 'null') {
        bgAssetId = rawAssetId;
        final matchedAsset =
            imageAssetById[rawAssetId] ??
            imageAssetByIdLower[rawAssetId.toLowerCase()];
        if (matchedAsset != null && matchedAsset.url.isNotEmpty) {
          bgUrl = matchedAsset.url;
        }
      }
      final directBgUrl = _cleanText(
        (rawBg['url'] ??
                rawBg['Url'] ??
                rawBg['backgroundUrl'] ??
                rawBg['BackgroundUrl'] ??
                rawBg['imageUrl'] ??
                rawBg['ImageUrl'])
            ?.toString() ??
            '',
      );
      if ((bgUrl == null || bgUrl.isEmpty) &&
          directBgUrl.isNotEmpty &&
          !directBgUrl.toLowerCase().contains('story-page-default-background')) {
        bgUrl = directBgUrl;
      }

      bgScale = parseBgNum(rawBg['scale'] ?? rawBg['Scale'], 1.0).clamp(1.0, 3.0);
      bgOffsetX = parseBgNum(rawBg['offsetX'] ?? rawBg['OffsetX'], 0.0).clamp(-100.0, 100.0);
      bgOffsetY = parseBgNum(rawBg['offsetY'] ?? rawBg['OffsetY'], 0.0).clamp(-100.0, 100.0);
    }

    return StoryPageComposition(
      rawJson: rawJsonStr,
      subtitles: parsedSubtitles,
      fullSubtitleText: finalSubtitleText,
      audioUrl: audioUrl,
      timelineDurationMs: timelineDuration,
      animationClips: clips,
      slots: compSlots,
      imageObjects: parsedImageObjects,
      slotExtensions: parsedSlotExtensions,
      backgroundMode: bgMode,
      backgroundAssetId: bgAssetId,
      backgroundUrl: bgUrl,
      backgroundScale: bgScale,
      backgroundOffsetX: bgOffsetX,
      backgroundOffsetY: bgOffsetY,
    );
  }

  static String _cleanText(String input) {
    final t = input.trim();
    if (t.isEmpty || t.toLowerCase() == 'string' || t.toLowerCase() == 'null') {
      return '';
    }
    return t;
  }
}

/// A single story page
class StoryPage {
  final String? id; // Backend page UUID
  final int pageNumber;
  final String imageUrl;
  final String textContent;
  final String? englishSubtitle;
  final String chapterTitle;
  final VocabItem? vocab;
  final String narratorName;
  final String? audioNarrationUrl;
  final String? characterAction; // e.g. 'sleep', 'patrol', 'dance', 'fly', 'stomp', 'idle'
  final String? characterSpeech; // Lời thoại theo ngữ cảnh trang của nhân vật
  final List<CharacterSlotTemplate> slots;
  final List<CharacterSlotTemplate> imageObjects;
  final List<StoryAnimationClip> animationClips;
  final List<VocabularyTemplate> vocabularies;
  final List<StoryPageSubtitleItem> subtitles;
  final Map<String, StorySlotExtensionMeta> slotExtensions;
  final String backgroundMode;
  final double backgroundScale;
  final double backgroundOffsetX;
  final double backgroundOffsetY;

  const StoryPage({
    this.id,
    required this.pageNumber,
    required this.imageUrl,
    required this.textContent,
    this.englishSubtitle,
    this.chapterTitle = 'Chương 2: Chìa Khóa Ánh Sáng',
    this.vocab,
    this.narratorName = 'Chú Gấu Pô',
    this.audioNarrationUrl,
    this.characterAction,
    this.characterSpeech,
    this.slots = const [],
    this.imageObjects = const [],
    this.animationClips = const [],
    this.vocabularies = const [],
    this.subtitles = const [],
    this.slotExtensions = const {},
    this.backgroundMode = 'native',
    this.backgroundScale = 1.0,
    this.backgroundOffsetX = 0.0,
    this.backgroundOffsetY = 0.0,
  });

  /// Lấy câu phụ đề tương ứng với thời điểm phát hiện tại (playheadMs)
  String subtitleAtPlayhead(double playheadMs) {
    if (subtitles.isEmpty) return textContent;
    for (final s in subtitles) {
      if (playheadMs >= s.startMs && playheadMs < (s.startMs + s.durationMs)) {
        return s.text;
      }
    }
    if (playheadMs >= subtitles.last.startMs) {
      return subtitles.last.text;
    }
    return subtitles.first.text;
  }

  StoryPage copyWith({
    String? id,
    int? pageNumber,
    String? imageUrl,
    String? textContent,
    String? englishSubtitle,
    String? chapterTitle,
    VocabItem? vocab,
    String? narratorName,
    String? audioNarrationUrl,
    String? characterAction,
    String? characterSpeech,
    List<CharacterSlotTemplate>? slots,
    List<CharacterSlotTemplate>? imageObjects,
    List<StoryAnimationClip>? animationClips,
    List<VocabularyTemplate>? vocabularies,
    List<StoryPageSubtitleItem>? subtitles,
    Map<String, StorySlotExtensionMeta>? slotExtensions,
    String? backgroundMode,
    double? backgroundScale,
    double? backgroundOffsetX,
    double? backgroundOffsetY,
  }) {
    return StoryPage(
      id: id ?? this.id,
      pageNumber: pageNumber ?? this.pageNumber,
      imageUrl: imageUrl ?? this.imageUrl,
      textContent: textContent ?? this.textContent,
      englishSubtitle: englishSubtitle ?? this.englishSubtitle,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      vocab: vocab ?? this.vocab,
      narratorName: narratorName ?? this.narratorName,
      audioNarrationUrl: audioNarrationUrl ?? this.audioNarrationUrl,
      characterAction: characterAction ?? this.characterAction,
      characterSpeech: characterSpeech ?? this.characterSpeech,
      slots: slots ?? this.slots,
      imageObjects: imageObjects ?? this.imageObjects,
      animationClips: animationClips ?? this.animationClips,
      vocabularies: vocabularies ?? this.vocabularies,
      subtitles: subtitles ?? this.subtitles,
      slotExtensions: slotExtensions ?? this.slotExtensions,
      backgroundMode: backgroundMode ?? this.backgroundMode,
      backgroundScale: backgroundScale ?? this.backgroundScale,
      backgroundOffsetX: backgroundOffsetX ?? this.backgroundOffsetX,
      backgroundOffsetY: backgroundOffsetY ?? this.backgroundOffsetY,
    );
  }
}

/// Quiz Option details
class QuizOptionDetail {
  final String letter; // 'A', 'B', 'C', 'D'
  final String title;
  final String subtitle;
  final String imageUrl;

  const QuizOptionDetail({
    required this.letter,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
  });
}

/// Quiz Question after completing a chapter
class QuizQuestion {
  final String questionText;
  final String visualClueUrl;
  final List<String> options;
  final List<String> optionEmojis;
  final List<QuizOptionDetail> optionDetails;
  final int correctIndex;
  final String celebrationTitle;
  final String celebrationMessage;
  final int rewardStars;
  final String hint;

  const QuizQuestion({
    required this.questionText,
    required this.visualClueUrl,
    required this.options,
    required this.optionEmojis,
    this.optionDetails = const [],
    required this.correctIndex,
    required this.celebrationTitle,
    required this.celebrationMessage,
    this.rewardStars = 10,
    this.hint = 'Bé hãy nhớ lại lúc bạn Rồng bước vào hang đá tối nhé!',
  });

  String get hintText => hint;
  String get explanation => celebrationMessage;
}

/// Interactive Kid Story
class Story {
  final String id;
  final String title;
  final String subtitle;
  final String coverUrl;
  final String ageRange;
  final String category;
  final int totalPages;
  final int currentPage;
  final bool isCompleted;
  final int durationMinutes;
  final double rating;
  final String narrator;
  final String characterName;
  final List<StoryPage> pages;
  final QuizQuestion quiz;
  final List<StoryQuizTemplate> quizTemplates;
  final List<StoryRoleTemplate> roles;
  final String heroRoleTitle;
  final String companionRoleTitle;

  const Story({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.coverUrl,
    required this.ageRange,
    required this.category,
    required this.totalPages,
    required this.currentPage,
    required this.isCompleted,
    this.durationMinutes = 6,
    this.rating = 5.0,
    this.narrator = 'Chú Gấu Pô',
    this.characterName = 'Rồng Con',
    required this.pages,
    required this.quiz,
    this.quizTemplates = const [],
    this.roles = const [],
    this.heroRoleTitle = 'Hiệp Sĩ Rồng Con',
    this.companionRoleTitle = 'Chú Gấu Pô',
  });

  /// All playable quizzes for this story
  List<QuizQuestion> get allQuizzes => quizTemplates.isNotEmpty
      ? quizTemplates.map((q) => q.toQuizQuestion()).toList()
      : [quiz];

  Story copyWith({
    int? currentPage,
    bool? isCompleted,
    QuizQuestion? quiz,
    List<StoryQuizTemplate>? quizTemplates,
    List<StoryRoleTemplate>? roles,
  }) {
    return Story(
      id: id,
      title: title,
      subtitle: subtitle,
      coverUrl: coverUrl,
      ageRange: ageRange,
      category: category,
      totalPages: totalPages,
      currentPage: currentPage ?? this.currentPage,
      isCompleted: isCompleted ?? this.isCompleted,
      durationMinutes: durationMinutes,
      rating: rating,
      narrator: narrator,
      characterName: characterName,
      pages: pages,
      quiz: quiz ?? this.quiz,
      quizTemplates: quizTemplates ?? this.quizTemplates,
      roles: roles ?? this.roles,
      heroRoleTitle: heroRoleTitle,
      companionRoleTitle: companionRoleTitle,
    );
  }
}

/// Represents an Education Theme from /api/education-themes
class EducationTheme {
  final String id;
  final String name;
  final String description;
  final int? status;
  final String? createdAt;

  const EducationTheme({
    required this.id,
    required this.name,
    required this.description,
    this.status,
    this.createdAt,
  });

  factory EducationTheme.fromJson(Map<String, dynamic> json) {
    final viName = json['nameVi']?.toString() ?? json['NameVi']?.toString();
    final enName = json['nameEn']?.toString() ?? json['NameEn']?.toString();
    final fallbackName = json['name']?.toString() ?? json['Name']?.toString() ?? 'Chủ đề';
    final resolvedName = (viName != null && viName.isNotEmpty)
        ? viName
        : ((enName != null && enName.isNotEmpty) ? enName : fallbackName);

    return EducationTheme(
      id: json['id'] as String? ?? json['Id'] as String? ?? '',
      name: resolvedName,
      description: json['description'] as String? ?? json['Description'] as String? ?? '',
      status: json['status'] as int? ?? json['Status'] as int?,
      createdAt: json['createdAt'] as String? ?? json['CreatedAt'] as String?,
    );
  }

  String get emoji => '';

  String get displayName => name;
}

/// Represents a single Page in a Story Template from /api/story-template-page/{id}
class StoryTemplatePage {
  final String id;
  final String storyTemplateId;
  final int pageNumber;
  final String imageUrl;
  final String rawText;
  final String? audioNarrationUrl;
  final List<CharacterSlotTemplate> slots;
  final List<CharacterSlotTemplate> imageObjects;
  final List<StoryAnimationClip> animationClips;
  final StoryPageComposition? composition;

  const StoryTemplatePage({
    required this.id,
    required this.storyTemplateId,
    required this.pageNumber,
    required this.imageUrl,
    required this.rawText,
    this.audioNarrationUrl,
    this.slots = const [],
    this.imageObjects = const [],
    this.animationClips = const [],
    this.composition,
  });

  factory StoryTemplatePage.fromJson(Map<String, dynamic> json) {
    final rawBg = json['backgroundUrl'] ??
        json['BackgroundUrl'] ??
        json['imageUrl'] ??
        json['ImageUrl'] ??
        json['image_url'] ??
        '';
    final rawTextVal = json['rawText'] ??
        json['RawText'] ??
        json['text'] ??
        json['content'] ??
        '';
    final pageNumVal = json['pageNumber'] ??
        json['PageNumber'] ??
        json['page_number'] ??
        1;
    final audioVal = json['audioNarrationUrl'] ??
        json['AudioNarrationUrl'] ??
        json['audio_url'];
    final idVal = json['id'] ?? json['Id'] ?? '';
    final storyIdVal = json['storyTemplateId'] ??
        json['StoryTemplateId'] ??
        json['story_template_id'] ??
        '';

    final rawSlots = json['slots'] ?? json['Slots'];
    final parsedSlots = rawSlots is List
        ? rawSlots
            .whereType<Map>()
            .map((s) => CharacterSlotTemplate.fromJson(Map<String, dynamic>.from(s)))
            .toList()
        : const <CharacterSlotTemplate>[];

    final rawBgStr = rawBg.toString().trim();
    final lowerBg = rawBgStr.toLowerCase();
    final cleanBg = (lowerBg == 'string' ||
            lowerBg.endsWith('/string') ||
            lowerBg == 'null' ||
            lowerBg.contains('story-page-default-background') ||
            rawBgStr.isEmpty)
        ? ''
        : rawBgStr;

    final rawTextStr = rawTextVal.toString().trim();
    final cleanText = (rawTextStr.toLowerCase() == 'string' ||
            rawTextStr.toLowerCase() == 'null' ||
            rawTextStr.isEmpty)
        ? ''
        : rawTextStr;

    final audioStr = audioVal?.toString().trim();
    final cleanAudio = (audioStr == null ||
            audioStr.toLowerCase() == 'string' ||
            audioStr.toLowerCase().endsWith('/string') ||
            audioStr.toLowerCase() == 'null' ||
            audioStr.isEmpty)
        ? null
        : audioStr;

    // Parse Timeline tu compositionJson do Content Manager thiet lap
    final comp = StoryPageComposition.parse(
      json['compositionJson'] ?? json['CompositionJson'],
      fallbackText: cleanText,
    );

    // UU TIEN SO 1: Lay phu de subtitles/subtitleText tu compositionJson thay the rawText
    final effectiveText = comp.fullSubtitleText.isNotEmpty
        ? comp.fullSubtitleText
        : cleanText;

    // Parse audio neu root null
    final finalAudio = cleanAudio ?? comp.audioUrl;

    // Hop nhat animation clips tu timeline va root DTO
    final rootClips = StoryAnimationClip.parsePageClips(json);
    final combinedClips = <StoryAnimationClip>[];
    final seenClipKeys = <String>{};
    for (final c in [...comp.animationClips, ...rootClips]) {
      final key = '${c.id}:${c.targetId}:${c.startMs}:${c.kind}';
      if (seenClipKeys.add(key)) {
        combinedClips.add(c);
      }
    }

    final effectiveSlots = parsedSlots.isNotEmpty ? parsedSlots : comp.slots;

    // Giai quyet anh nen dung theo quy tac CM (StoryPageRenderer.jsx):
    // - mode == 'asset': uu tien anh duoc tham chieu tu compositionJson.assets[background.assetId]
    // - mode == 'inherit': ke thua anh bia truyen (de rong de toStory/StoryPlayer dung story.coverUrl)
    // - mode == 'none': khong dung anh nen
    // - mode == 'native'/legacy: dung BackgroundUrl goc (hoac fallback sang comp.backgroundUrl neu goc la placeholder)
    final String effectiveBg;
    if (comp.backgroundMode == 'asset' &&
        comp.backgroundUrl != null &&
        comp.backgroundUrl!.isNotEmpty) {
      effectiveBg = comp.backgroundUrl!;
    } else if (comp.backgroundMode == 'inherit' ||
        comp.backgroundMode == 'none') {
      effectiveBg = '';
    } else {
      effectiveBg = cleanBg.isNotEmpty ? cleanBg : (comp.backgroundUrl ?? '');
    }

    return StoryTemplatePage(
      id: idVal.toString(),
      storyTemplateId: storyIdVal.toString(),
      pageNumber: (pageNumVal is num)
          ? pageNumVal.toInt()
          : int.tryParse(pageNumVal.toString()) ?? 1,
      imageUrl: effectiveBg,
      rawText: effectiveText,
      audioNarrationUrl: finalAudio,
      slots: effectiveSlots,
      animationClips: combinedClips,
      composition: comp,
    );
  }

  String get fullImageUrl => AppConfig.resolveImageUrl(imageUrl);
}

/// Represents a Story Template from /api/story-template/getallstories
class StoryTemplate {
  final String id;
  final String educationThemeId;
  final String title;
  final String description;
  final int ageGroup;
  final String coverImageUrl;
  final int totalPageNumbers;
  final int status;
  final bool? parentAllow;
  final String? createdAt;
  final EducationTheme? educationTheme;
  final List<StoryTemplatePage> pages;

  const StoryTemplate({
    required this.id,
    required this.educationThemeId,
    required this.title,
    required this.description,
    required this.ageGroup,
    required this.coverImageUrl,
    required this.totalPageNumbers,
    required this.status,
    this.parentAllow,
    this.createdAt,
    this.educationTheme,
    this.pages = const [],
  });

  factory StoryTemplate.fromJson(
    Map<String, dynamic> json, {
    Map<String, EducationTheme>? themesMap,
    List<StoryTemplatePage>? pages,
  }) {
    final themeId = json['educationThemeId'] as String? ?? '';
    final theme = themesMap != null ? themesMap[themeId] : null;

    final rawParentAllow = json['parentAllow'] ??
        json['parentAllowed'] ??
        json['isParentAllowed'] ??
        json['isParentAllow'];
    final bool? parentAllow = rawParentAllow is bool
        ? rawParentAllow
        : (rawParentAllow is num ? rawParentAllow == 1 : null);

    return StoryTemplate(
      id: json['id'] as String? ?? '',
      educationThemeId: themeId,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      ageGroup: json['ageGroup'] as int? ?? 1,
      coverImageUrl: json['coverImageUrl'] as String? ?? '',
      totalPageNumbers: json['totalPageNumbers'] as int? ?? 2,
      status: json['status'] as int? ?? 2,
      parentAllow: parentAllow,
      createdAt: json['createdAt'] as String?,
      educationTheme: theme,
      pages: pages ?? const [],
    );
  }

  StoryTemplate copyWith({
    EducationTheme? educationTheme,
    List<StoryTemplatePage>? pages,
    int? status,
    bool? parentAllow,
  }) {
    return StoryTemplate(
      id: id,
      educationThemeId: educationThemeId,
      title: title,
      description: description,
      ageGroup: ageGroup,
      coverImageUrl: coverImageUrl,
      totalPageNumbers: totalPageNumbers,
      status: status ?? this.status,
      parentAllow: parentAllow ?? this.parentAllow,
      createdAt: createdAt,
      educationTheme: educationTheme ?? this.educationTheme,
      pages: pages ?? this.pages,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'educationThemeId': educationThemeId,
      'title': title,
      'description': description,
      'ageGroup': ageGroup,
      'coverImageUrl': coverImageUrl,
      'totalPageNumbers': totalPageNumbers,
      'status': status,
      if (parentAllow != null) 'parentAllow': parentAllow,
      'createdAt': createdAt,
    };
  }

  String get fullCoverUrl => AppConfig.resolveImageUrl(coverImageUrl);

  String get ageGroupTitle {
    switch (ageGroup) {
      case 1:
        return '3 - 5 tuổi';
      case 2:
        return '6 - 8 tuổi';
      case 3:
        return '9 - 12 tuổi';
      default:
        return 'Nhóm $ageGroup';
    }
  }

  String get ageGroupBadge {
    switch (ageGroup) {
      case 1:
        return '3-5 tuổi (Nhóm 1)';
      case 2:
        return '6-8 tuổi (Nhóm 2)';
      case 3:
        return '9-12 tuổi (Nhóm 3)';
      default:
        return 'Nhóm $ageGroup';
    }
  }

  /// Converts this API StoryTemplate into a full interactive Story model
  Story toStory() {
    final themeName = educationTheme?.displayName ?? 'Khám Phá';
    final cleanCover = (coverImageUrl.trim().isNotEmpty &&
            coverImageUrl.trim().toLowerCase() != 'string' &&
            !coverImageUrl.trim().toLowerCase().endsWith('/string') &&
            fullCoverUrl.isNotEmpty)
        ? fullCoverUrl
        : 'assets/images/Br.png';

    final List<StoryPage> storyPages;
    if (pages.isNotEmpty) {
      final basePages = pages.map((p) {
        final bgMode = (p.composition?.backgroundMode.isNotEmpty ?? false)
            ? p.composition!.backgroundMode
            : 'native';
        final pageImg = bgMode == 'none'
            ? ''
            : ((p.imageUrl.isNotEmpty &&
                    !p.imageUrl.toLowerCase().endsWith('/string') &&
                    p.imageUrl.toLowerCase() != 'string' &&
                    p.fullImageUrl.isNotEmpty)
                ? p.fullImageUrl
                : cleanCover);
        final rawPageText = p.rawText.trim();
        final pageText = (rawPageText.isNotEmpty &&
                rawPageText.toLowerCase() != 'string' &&
                rawPageText.toLowerCase() != 'null')
            ? rawPageText
            : '';
        final audioUrl = (p.audioNarrationUrl != null &&
                !p.audioNarrationUrl!.toLowerCase().endsWith('/string') &&
                p.audioNarrationUrl!.toLowerCase() != 'string')
            ? p.audioNarrationUrl
            : AppConfig.fallbackAudioUrlForPage(p.pageNumber);

        return StoryPage(
          id: p.id,
          pageNumber: p.pageNumber,
          imageUrl: pageImg,
          textContent: pageText,
          englishSubtitle: pageText,
          chapterTitle: 'Trang ${p.pageNumber}: $title',
          narratorName: 'Chú Gấu Pô',
          audioNarrationUrl: audioUrl,
          slots: p.slots,
          imageObjects: p.composition?.imageObjects ?? const [],
          animationClips: p.animationClips,
          subtitles: p.composition?.subtitles ?? const [],
          slotExtensions: p.composition?.slotExtensions ?? const {},
          backgroundMode: bgMode,
          backgroundScale: p.composition?.backgroundScale ?? 1.0,
          backgroundOffsetX: p.composition?.backgroundOffsetX ?? 0.0,
          backgroundOffsetY: p.composition?.backgroundOffsetY ?? 0.0,
        );
      }).toList();
      basePages.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
      storyPages = basePages;
    } else {
      storyPages = const [];
    }

    return Story(
      id: id,
      title: title,
      subtitle: description,
      coverUrl: fullCoverUrl,
      ageRange: ageGroupTitle,
      category: themeName,
      totalPages: storyPages.isNotEmpty
          ? storyPages.length
          : (totalPageNumbers > 0 ? totalPageNumbers : 0),
      currentPage: 1,
      isCompleted: false,
      durationMinutes: (storyPages.length * 2).clamp(3, 15),
      rating: 5.0,
      narrator: 'Chú Gấu Pô',
      characterName: title,
      heroRoleTitle: 'Nhân vật chính',
      companionRoleTitle: 'Bạn đồng hành',
      pages: storyPages,
      quiz: QuizQuestion(
        questionText: 'Câu chuyện "$title" đã mang lại bài học quý giá gì cho bé nhỉ?',
        visualClueUrl: fullCoverUrl,
        options: [
          'A. Tinh thần ${educationTheme?.name ?? "học hỏi"} & yêu thương',
          'B. Luôn vui vẻ và lạc quan',
          'C. Cùng nhau chia sẻ điều tốt lành',
          'D. Cả 3 điều trên đều đúng!',
        ],
        optionEmojis: ['', '', '', ''],
        optionDetails: [
          QuizOptionDetail(letter: 'A', title: 'A. Tinh thần ${educationTheme?.name ?? "học hỏi"}', subtitle: 'Học hỏi điều mới', imageUrl: fullCoverUrl),
          QuizOptionDetail(letter: 'B', title: 'B. Luôn vui vẻ', subtitle: 'Lạc quan yêu đời', imageUrl: fullCoverUrl),
          QuizOptionDetail(letter: 'C', title: 'C. Chia sẻ', subtitle: 'Yêu thương bạn bè', imageUrl: fullCoverUrl),
          QuizOptionDetail(letter: 'D', title: 'D. Cả 3 điều trên', subtitle: 'Đúng nhất luôn!', imageUrl: fullCoverUrl),
        ],
        correctIndex: 3,
        celebrationTitle: 'Bé Giỏi Lắm!',
        celebrationMessage: 'Bé đã hoàn thành câu chuyện $title và ghi nhớ thông điệp thật tuyệt vời!',
        rewardStars: 10,
      ),
      quizTemplates: const [],
      roles: const [],
    );
  }
}

