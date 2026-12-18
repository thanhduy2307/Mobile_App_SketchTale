import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models.dart';

/// 2D percentage point (0..100) on the 16:9 story stage, matching Web FE `storyAnimation.js`.
class StoryAnimationPoint {
  final double x;
  final double y;

  const StoryAnimationPoint({
    required this.x,
    required this.y,
  });

  factory StoryAnimationPoint.fromJson(Map<String, dynamic> json) {
    return StoryAnimationPoint(
      x: (json['x'] as num?)?.toDouble() ?? 0.0,
      y: (json['y'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
      };
}

/// Keyframe inside a `keyframes` animation clip (`storyAnimation.js`).
class StoryAnimationKeyframe {
  final double timeMs;
  final double? x;
  final double? y;
  final double? scale;
  final double? rotation;
  final double? opacity;
  final String easing;

  const StoryAnimationKeyframe({
    required this.timeMs,
    this.x,
    this.y,
    this.scale,
    this.rotation,
    this.opacity,
    this.easing = 'linear',
  });

  double? valueForProperty(String property) {
    switch (property) {
      case 'x':
        return x;
      case 'y':
        return y;
      case 'scale':
        return scale;
      case 'rotation':
        return rotation;
      case 'opacity':
        return opacity;
      default:
        return null;
    }
  }

  factory StoryAnimationKeyframe.fromJson(Map<String, dynamic> json) {
    double? parseNum(dynamic value) {
      if (value is num) return value.toDouble();
      if (value != null) return double.tryParse(value.toString());
      return null;
    }

    return StoryAnimationKeyframe(
      timeMs: parseNum(json['timeMs']) ?? 0.0,
      x: parseNum(json['x']),
      y: parseNum(json['y']),
      scale: parseNum(json['scale']),
      rotation: parseNum(json['rotation']),
      opacity: parseNum(json['opacity']),
      easing: json['easing']?.toString() ?? 'linear',
    );
  }

  Map<String, dynamic> toJson() => {
        'timeMs': timeMs,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        if (scale != null) 'scale': scale,
        if (rotation != null) 'rotation': rotation,
        if (opacity != null) 'opacity': opacity,
        'easing': easing,
      };
}

/// Animation clip set by Content Manager on a slot (`preset` | `keyframes` | `path`).
/// Matches `FE/src/features/content/utils/storyAnimation.js`.
class StoryAnimationClip {
  final String id;
  final String targetId;
  final String? targetRoleId;
  final double? anchorPosX;
  final double? anchorPosY;
  final String kind; // 'preset' | 'keyframes' | 'path'
  final String? preset; // 'appear' | 'move' | 'jump' | 'spin' | 'walk'
  final double startMs;
  final double durationMs;
  final String easing;
  final double distance;
  final List<StoryAnimationKeyframe> keyframes;
  final List<StoryAnimationPoint> points;

  const StoryAnimationClip({
    required this.id,
    required this.targetId,
    this.targetRoleId,
    this.anchorPosX,
    this.anchorPosY,
    this.kind = 'preset',
    this.preset,
    this.startMs = 0.0,
    this.durationMs = 900.0,
    this.easing = 'linear',
    this.distance = 12.0,
    this.keyframes = const [],
    this.points = const [],
  });

  StoryAnimationClip copyWith({
    String? id,
    String? targetId,
    String? targetRoleId,
    double? anchorPosX,
    double? anchorPosY,
    String? kind,
    String? preset,
    double? startMs,
    double? durationMs,
    String? easing,
    double? distance,
    List<StoryAnimationKeyframe>? keyframes,
    List<StoryAnimationPoint>? points,
  }) {
    return StoryAnimationClip(
      id: id ?? this.id,
      targetId: targetId ?? this.targetId,
      targetRoleId: targetRoleId ?? this.targetRoleId,
      anchorPosX: anchorPosX ?? this.anchorPosX,
      anchorPosY: anchorPosY ?? this.anchorPosY,
      kind: kind ?? this.kind,
      preset: preset ?? this.preset,
      startMs: startMs ?? this.startMs,
      durationMs: durationMs ?? this.durationMs,
      easing: easing ?? this.easing,
      distance: distance ?? this.distance,
      keyframes: keyframes ?? this.keyframes,
      points: points ?? this.points,
    );
  }

  /// Trích xuất tọa độ xuất phát `(x, y)` của clip (từ slot gốc trong compositionJson, hoặc điểm đầu của path/keyframes)
  StoryAnimationPoint? get initialAnchorPoint {
    if (anchorPosX != null &&
        anchorPosY != null &&
        anchorPosX!.isFinite &&
        anchorPosY!.isFinite) {
      return StoryAnimationPoint(x: anchorPosX!, y: anchorPosY!);
    }
    if (kind == 'path' && points.isNotEmpty) {
      return points.first;
    }
    if (kind == 'keyframes' && keyframes.isNotEmpty) {
      final sorted = List<StoryAnimationKeyframe>.from(keyframes)
        ..sort((a, b) => a.timeMs.compareTo(b.timeMs));
      double? kx;
      double? ky;
      for (final kf in sorted) {
        if (kx == null && kf.x != null && kf.x!.isFinite) kx = kf.x;
        if (ky == null && kf.y != null && kf.y!.isFinite) ky = kf.y;
        if (kx != null && ky != null) break;
      }
      if (kx != null && ky != null) {
        return StoryAnimationPoint(x: kx, y: ky);
      }
    }
    return null;
  }

  factory StoryAnimationClip.fromJson(Map<String, dynamic> json) {
    double parseNum(dynamic value, double fallback) {
      if (value is num) return value.toDouble();
      if (value != null) return double.tryParse(value.toString()) ?? fallback;
      return fallback;
    }

    double? parseNullableNum(dynamic value) {
      if (value is num) return value.toDouble();
      if (value != null) return double.tryParse(value.toString());
      return null;
    }

    final params = json['params'] ?? json['Params'];
    double distance = 12.0;
    if (params is Map && (params['distance'] ?? params['Distance']) != null) {
      distance = parseNum(params['distance'] ?? params['Distance'], 12.0);
    } else if ((json['distance'] ?? json['Distance']) != null) {
      distance = parseNum(json['distance'] ?? json['Distance'], 12.0);
    }

    final rawKeyframes = json['keyframes'] ??
        json['Keyframes'] ??
        (params is Map ? (params['keyframes'] ?? params['Keyframes']) : null);
    final parsedKeyframes = rawKeyframes is List
        ? rawKeyframes
            .whereType<Map>()
            .map((k) => StoryAnimationKeyframe.fromJson(Map<String, dynamic>.from(k)))
            .toList()
        : const <StoryAnimationKeyframe>[];

    final rawPoints = json['points'] ??
        json['Points'] ??
        json['path'] ??
        json['Path'] ??
        json['waypoints'] ??
        json['Waypoints'] ??
        (params is Map
            ? (params['points'] ??
                params['Points'] ??
                params['path'] ??
                params['Path'] ??
                params['waypoints'])
            : null);
    final parsedPoints = rawPoints is List
        ? rawPoints
            .whereType<Map>()
            .map((p) => StoryAnimationPoint.fromJson(Map<String, dynamic>.from(p)))
            .toList()
        : <StoryAnimationPoint>[];

    // Hỗ trợ trường hợp clip trong compositionJson dùng fromX/fromY -> toX/toY (hoặc startX/endX)
    if (parsedPoints.isEmpty) {
      final rawToX = json['toX'] ??
          json['endX'] ??
          json['targetX'] ??
          (params is Map ? (params['toX'] ?? params['endX'] ?? params['targetX']) : null);
      final rawToY = json['toY'] ??
          json['endY'] ??
          json['targetY'] ??
          (params is Map ? (params['toY'] ?? params['endY'] ?? params['targetY']) : null);
      if (rawToX != null && rawToY != null) {
        final rawFromX = json['fromX'] ??
            json['startX'] ??
            (params is Map ? (params['fromX'] ?? params['startX']) : null);
        final rawFromY = json['fromY'] ??
            json['startY'] ??
            (params is Map ? (params['fromY'] ?? params['startY']) : null);
        if (rawFromX != null && rawFromY != null) {
          parsedPoints.add(
            StoryAnimationPoint(
              x: parseNum(rawFromX, 50.0),
              y: parseNum(rawFromY, 50.0),
            ),
          );
        }
        parsedPoints.add(
          StoryAnimationPoint(
            x: parseNum(rawToX, 50.0),
            y: parseNum(rawToY, 50.0),
          ),
        );
      }
    }

    String resolvedKind =
        (json['kind'] ?? json['Kind'] ?? json['type'] ?? json['Type'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
    const validKinds = {'preset', 'keyframes', 'path'};
    if (!validKinds.contains(resolvedKind)) {
      if (parsedPoints.isNotEmpty) {
        resolvedKind = 'path';
      } else if (parsedKeyframes.isNotEmpty) {
        resolvedKind = 'keyframes';
      } else {
        resolvedKind = 'preset';
      }
    }

    final resolvedTargetId = (json['targetId'] ??
            json['TargetId'] ??
            json['slotId'] ??
            json['SlotId'] ??
            json['characterSlotId'] ??
            json['roleId'] ??
            json['storyRoleTemplateId'] ??
            '')
        .toString();

    final rawRoleId = (json['storyRoleTemplateId'] ??
            json['StoryRoleTemplateId'] ??
            json['roleId'] ??
            json['RoleId'])
        ?.toString()
        .trim();

    return StoryAnimationClip(
      id: (json['id'] ?? json['Id'] ?? 'clip').toString(),
      targetId: resolvedTargetId,
      targetRoleId: (rawRoleId != null && rawRoleId.isNotEmpty) ? rawRoleId : null,
      anchorPosX: parseNullableNum(json['anchorPosX'] ?? json['posX'] ?? json['PosX']),
      anchorPosY: parseNullableNum(json['anchorPosY'] ?? json['posY'] ?? json['PosY']),
      kind: resolvedKind,
      preset: (json['preset'] ?? json['Preset'])?.toString(),
      startMs: parseNum(json['startMs'] ?? json['StartMs'] ?? json['delayMs'], 0.0),
      durationMs: parseNum(json['durationMs'] ?? json['DurationMs'] ?? json['duration'], 900.0),
      easing: (json['easing'] ?? json['Easing'] ?? 'linear').toString(),
      distance: distance,
      keyframes: parsedKeyframes,
      points: parsedPoints,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'targetId': targetId,
        'kind': kind,
        if (preset != null) 'preset': preset,
        'startMs': startMs,
        'durationMs': durationMs,
        'easing': easing,
        'params': {'distance': distance},
        if (keyframes.isNotEmpty)
          'keyframes': keyframes.map((k) => k.toJson()).toList(),
        if (points.isNotEmpty)
          'points': points.map((p) => p.toJson()).toList(),
      };

  /// Port of `migrateSequenceToClips` from Web FE `storyAnimation.js`.
  static List<StoryAnimationClip> migrateSequenceToClips(List<dynamic> sequence) {
    double startMs = 0.0;
    final result = <StoryAnimationClip>[];
    for (var i = 0; i < sequence.length; i++) {
      final raw = sequence[i];
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final duration = (item['durationMs'] is num)
          ? (item['durationMs'] as num).toDouble()
          : double.tryParse(item['durationMs']?.toString() ?? '') ?? 900.0;
      final safeDuration = duration > 0 ? duration : 900.0;
      final params = item['params'];
      final distance = (params is Map && params['distance'] is num)
          ? (params['distance'] as num).toDouble()
          : 12.0;

      final clip = StoryAnimationClip(
        id: item['id']?.toString() ?? 'legacy-animation-${i + 1}',
        targetId: (item['slotId'] ?? item['targetId'] ?? '').toString(),
        kind: 'preset',
        preset: item['preset']?.toString(),
        startMs: startMs,
        durationMs: safeDuration,
        easing: item['easing']?.toString() ?? 'ease-in-out',
        distance: distance,
      );
      startMs += safeDuration;
      result.add(clip);
    }
    return result;
  }

  /// Resilient parser supporting `animationClips`, `sequence`, `slots`, or serialized JSON strings
  /// so Mobile automatically plays CM timeline animations from `compositionJson`.
  static List<StoryAnimationClip> parsePageClips(Map<String, dynamic> json) {
    final collected = <StoryAnimationClip>[];
    final seenIds = <String>{};

    // Lưu thông tin (roleId, posX, posY) của từng slot trong compositionJson theo slotId
    // để ánh xạ chính xác tuyệt đối với slot thực tế từ API /slots
    final slotMetaById = <String, ({String? roleId, double? posX, double? posY})>{};

    double? parseNum(dynamic val) {
      if (val is num) return val.toDouble();
      if (val != null) return double.tryParse(val.toString());
      return null;
    }

    void collectSlotMeta(Map<String, dynamic> map) {
      final innerSlots = map['slots'] ??
          map['Slots'] ??
          map['characterSlots'] ??
          map['CharacterSlots'] ??
          map['stageSlots'];
      if (innerSlots is List) {
        for (var i = 0; i < innerSlots.length; i++) {
          final s = innerSlots[i];
          if (s is Map) {
            final sMap = Map<String, dynamic>.from(s);
            final slotId = (sMap['id'] ??
                    sMap['Id'] ??
                    sMap['slotId'] ??
                    sMap['storyRoleTemplateId'] ??
                    'comp-slot-$i')
                .toString()
                .trim()
                .toLowerCase();
            final roleId = (sMap['storyRoleTemplateId'] ??
                    sMap['StoryRoleTemplateId'] ??
                    sMap['roleId'] ??
                    sMap['RoleId'])
                ?.toString()
                .trim();
            final px = parseNum(sMap['posX'] ?? sMap['PosX'] ?? sMap['x']);
            final py = parseNum(sMap['posY'] ?? sMap['PosY'] ?? sMap['y']);
            if (slotId.isNotEmpty) {
              slotMetaById[slotId] = (
                roleId: (roleId != null && roleId.isNotEmpty) ? roleId : null,
                posX: px,
                posY: py,
              );
            }
          }
        }
      }

      // Đọc thêm imageObjects từ compositionJson (ảnh phụ có tọa độ x, y và có thể gắn animationClips)
      final rawImageObjects = map['imageObjects'] ?? map['ImageObjects'];
      if (rawImageObjects is List) {
        for (final obj in rawImageObjects) {
          if (obj is! Map) continue;
          final oMap = Map<String, dynamic>.from(obj);
          final objId = (oMap['id'] ?? oMap['Id'] ?? '').toString().trim().toLowerCase();
          if (objId.isEmpty) continue;
          final px = parseNum(oMap['x'] ?? oMap['posX']);
          final py = parseNum(oMap['y'] ?? oMap['posY']);
          slotMetaById[objId] = (
            roleId: null,
            posX: px,
            posY: py,
          );
        }
      }

      // Đọc thêm slotExtensions từ compositionJson (chứa ánh xạ slotId -> assetId: "role-default:<roleId>")
      final rawSlotExt = map['slotExtensions'] ?? map['SlotExtensions'];
      if (rawSlotExt is Map) {
        for (final entry in rawSlotExt.entries) {
          final slotId = entry.key.toString().trim().toLowerCase();
          final val = entry.value;
          if (slotId.isEmpty || val is! Map) continue;
          final assetId = val['assetId']?.toString().trim() ?? '';
          if (assetId.startsWith('role-default:')) {
            final roleId = assetId.substring('role-default:'.length).trim();
            if (roleId.isNotEmpty) {
              final existing = slotMetaById[slotId];
              slotMetaById[slotId] = (
                roleId: roleId,
                posX: existing?.posX,
                posY: existing?.posY,
              );
            }
          }
        }
      }
    }

    collectSlotMeta(json);
    for (final nestedKey in [
      'compositionJson',
      'CompositionJson',
      'animationJson',
      'AnimationJson',
    ]) {
      dynamic nested = json[nestedKey];
      if (nested is String && nested.trim().isNotEmpty) {
        try {
          nested = jsonDecode(nested);
        } catch (_) {}
      }
      if (nested is Map) {
        collectSlotMeta(Map<String, dynamic>.from(nested));
      }
    }

    void addClip(StoryAnimationClip clip) {
      var enriched = clip;
      final tid = clip.targetId.trim().toLowerCase();
      if (tid.isNotEmpty && slotMetaById.containsKey(tid)) {
        final meta = slotMetaById[tid]!;
        enriched = clip.copyWith(
          targetRoleId: clip.targetRoleId ?? meta.roleId,
          anchorPosX: clip.anchorPosX ?? meta.posX,
          anchorPosY: clip.anchorPosY ?? meta.posY,
        );
      }
      final key =
          '${enriched.id}:${enriched.targetId}:${enriched.startMs}:${enriched.kind}';
      if (seenIds.add(key)) {
        collected.add(enriched);
      }
    }

    void extractFromMap(
      Map<String, dynamic> map, {
      String? defaultTargetId,
      String? defaultRoleId,
      double? defaultPosX,
      double? defaultPosY,
    }) {
      final directList = map['animationClips'] ??
          map['AnimationClips'] ??
          map['animation_clips'] ??
          map['clips'] ??
          map['Clips'] ??
          map['animations'] ??
          map['Animations'] ??
          map['timeline'] ??
          map['Timeline'];

      if (directList is List) {
        for (final item in directList) {
          if (item is Map) {
            final itemMap = Map<String, dynamic>.from(item);
            if (defaultTargetId != null &&
                defaultTargetId.isNotEmpty &&
                (itemMap['targetId'] == null ||
                    itemMap['targetId'].toString().isEmpty) &&
                (itemMap['slotId'] == null ||
                    itemMap['slotId'].toString().isEmpty)) {
              itemMap['targetId'] = defaultTargetId;
            }
            var parsed = StoryAnimationClip.fromJson(itemMap);
            if (defaultRoleId != null ||
                defaultPosX != null ||
                defaultPosY != null) {
              parsed = parsed.copyWith(
                targetRoleId: parsed.targetRoleId ?? defaultRoleId,
                anchorPosX: parsed.anchorPosX ?? defaultPosX,
                anchorPosY: parsed.anchorPosY ?? defaultPosY,
              );
            }
            addClip(parsed);
          }
        }
      }

      dynamic rawSeq = map['sequence'] ?? map['Sequence'];
      if (rawSeq is String && rawSeq.trim().isNotEmpty) {
        try {
          rawSeq = jsonDecode(rawSeq);
        } catch (_) {}
      }
      if (rawSeq is List && rawSeq.isNotEmpty) {
        for (final clip in migrateSequenceToClips(rawSeq)) {
          addClip(
            clip.copyWith(
              targetId: (defaultTargetId != null &&
                      defaultTargetId.isNotEmpty &&
                      clip.targetId.isEmpty)
                  ? defaultTargetId
                  : clip.targetId,
              targetRoleId: clip.targetRoleId ?? defaultRoleId,
              anchorPosX: clip.anchorPosX ?? defaultPosX,
              anchorPosY: clip.anchorPosY ?? defaultPosY,
            ),
          );
        }
      }

      // Kiểm tra các slot bên trong compositionJson (nếu CM lưu animationClips hoặc path trực tiếp trong từng slot)
      final innerSlots = map['slots'] ??
          map['Slots'] ??
          map['characterSlots'] ??
          map['CharacterSlots'] ??
          map['stageSlots'];
      if (innerSlots is List) {
        for (var i = 0; i < innerSlots.length; i++) {
          final s = innerSlots[i];
          if (s is Map) {
            final sMap = Map<String, dynamic>.from(s);
            final slotId = (sMap['id'] ??
                    sMap['Id'] ??
                    sMap['slotId'] ??
                    sMap['storyRoleTemplateId'] ??
                    'comp-slot-$i')
                .toString();
            final roleId = (sMap['storyRoleTemplateId'] ??
                    sMap['StoryRoleTemplateId'] ??
                    sMap['roleId'] ??
                    sMap['RoleId'])
                ?.toString()
                .trim();
            final px = parseNum(sMap['posX'] ?? sMap['PosX'] ?? sMap['x']);
            final py = parseNum(sMap['posY'] ?? sMap['PosY'] ?? sMap['y']);

            extractFromMap(
              sMap,
              defaultTargetId: slotId,
              defaultRoleId: (roleId != null && roleId.isNotEmpty) ? roleId : null,
              defaultPosX: px,
              defaultPosY: py,
            );

            // Nếu slot có trường path/points hoặc keyframes trực tiếp
            if ((sMap['path'] is List ||
                    sMap['points'] is List ||
                    sMap['keyframes'] is List) &&
                sMap['animationClips'] == null &&
                sMap['clips'] == null) {
              addClip(
                StoryAnimationClip.fromJson({
                  ...sMap,
                  'id': 'slot-direct-clip-$slotId',
                  'targetId': slotId,
                }).copyWith(
                  targetRoleId:
                      (roleId != null && roleId.isNotEmpty) ? roleId : null,
                  anchorPosX: px,
                  anchorPosY: py,
                ),
              );
            }
          }
        }
      }
    }

    extractFromMap(json);

    for (final nestedKey in [
      'compositionJson',
      'CompositionJson',
      'animationJson',
      'AnimationJson',
    ]) {
      dynamic nested = json[nestedKey];
      if (nested is String && nested.trim().isNotEmpty) {
        try {
          nested = jsonDecode(nested);
        } catch (_) {}
      }
      if (nested is Map) {
        extractFromMap(Map<String, dynamic>.from(nested));
      } else if (nested is List) {
        for (final item in nested) {
          if (item is Map) {
            addClip(
              StoryAnimationClip.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
    }

    return collected;
  }
}

/// Evaluated slot state at a given `playheadMs`, in 0..100% stage coordinates.
class SlotRenderState {
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final double opacity;

  const SlotRenderState({
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.opacity = 1.0,
  });

  /// Computes the exact pixel `Rect` inside a 16:9 `stageSize` matching Content Manager Web
  /// (`StoryPageRenderer.jsx`, where `.story-preview-stage` is 16:9, each slot has
  /// `left: x%`, `top: y%`, `width: (24 * scale)%`, and `aspect-ratio: 1`).
  Rect computeStageRect(
    Size stageSize, {
    String anchor = 'center',
    double baseWidthPercent = 24.0,
    double backgroundAspectRatio = 1.5,
    double cmStageAspectRatio = 16.0 / 9.0,
  }) {
    final safeScale = math.max(0.1, scale);
    final slotWidth = stageSize.width * (baseWidthPercent * safeScale / 100.0);
    final slotHeight = slotWidth;

    final anchorX = stageSize.width * (x / 100.0);
    final anchorY = stageSize.height * (y / 100.0);

    double left;
    double top;
    switch (anchor) {
      case 'top-left':
        left = anchorX;
        top = anchorY;
        break;
      case 'top-right':
        left = anchorX - slotWidth;
        top = anchorY;
        break;
      case 'bottom-left':
        left = anchorX;
        top = anchorY - slotHeight;
        break;
      case 'bottom-right':
        left = anchorX - slotWidth;
        top = anchorY - slotHeight;
        break;
      case 'center':
      default:
        left = anchorX - slotWidth / 2.0;
        top = anchorY - slotHeight / 2.0;
        break;
    }

    return Rect.fromLTWH(left, top, slotWidth, slotHeight);
  }
}

/// Resolved visual & animation data for rendering a CM character slot on `StoryCanvasView`.
class StoryStageSlotItem {
  final CharacterSlotTemplate slot;
  final SlotRenderState renderState;
  final String imageUrl;
  final String? cmReferenceImageUrl;
  final bool isKidCharacter;
  final String? fallbackAssetPath;
  final String displayName;
  final String speechPhrase;
  final bool flipHorizontal;

  const StoryStageSlotItem({
    required this.slot,
    required this.renderState,
    required this.imageUrl,
    this.cmReferenceImageUrl,
    this.isKidCharacter = false,
    this.fallbackAssetPath,
    required this.displayName,
    required this.speechPhrase,
    this.flipHorizontal = false,
  });
}

/// Dart port of Web FE `FE/src/features/content/utils/storyAnimation.js`.
class StoryAnimationEngine {
  static const List<String> animationProperties = [
    'x',
    'y',
    'scale',
    'rotation',
    'opacity',
  ];

  static double ease(double progress, [String easing = 'linear']) {
    final t = progress.clamp(0.0, 1.0);
    switch (easing) {
      case 'ease-in':
        return t * t;
      case 'ease-out':
        return 1.0 - math.pow(1.0 - t, 2).toDouble();
      case 'ease-in-out':
        return t < 0.5
            ? 2.0 * t * t
            : 1.0 - math.pow(-2.0 * t + 2.0, 2).toDouble() / 2.0;
      default:
        return t;
    }
  }

  static double interpolateKeyframes(
    List<StoryAnimationKeyframe> keyframes,
    String property,
    double localTime,
    double fallback,
  ) {
    final points = keyframes
        .where((f) => f.timeMs.isFinite && (f.valueForProperty(property)?.isFinite ?? false))
        .toList()
      ..sort((a, b) => a.timeMs.compareTo(b.timeMs));

    if (points.isEmpty) return fallback;
    if (localTime < points.first.timeMs) return fallback;
    if (localTime == points.first.timeMs) {
      return points.first.valueForProperty(property) ?? fallback;
    }
    final last = points.last;
    if (localTime >= last.timeMs) {
      return last.valueForProperty(property) ?? fallback;
    }

    final nextIndex = points.indexWhere((p) => p.timeMs >= localTime);
    if (nextIndex <= 0) {
      return points.first.valueForProperty(property) ?? fallback;
    }
    final from = points[nextIndex - 1];
    final to = points[nextIndex];
    final fromVal = from.valueForProperty(property) ?? fallback;
    final toVal = to.valueForProperty(property) ?? fallback;
    final duration = to.timeMs - from.timeMs;
    final progress = duration > 0 ? (localTime - from.timeMs) / duration : 1.0;
    final amount = ease(progress, from.easing);
    return fromVal + (toVal - fromVal) * amount;
  }

  static StoryAnimationPoint? pointOnPath(
    List<StoryAnimationPoint> points,
    double progress,
  ) {
    if (points.isEmpty) return null;
    if (points.length == 1) return points.first;

    final lengths = <double>[];
    double total = 0.0;
    for (var i = 1; i < points.length; i++) {
      final dx = points[i].x - points[i - 1].x;
      final dy = points[i].y - points[i - 1].y;
      final len = math.sqrt(dx * dx + dy * dy);
      lengths.add(len);
      total += len;
    }
    if (total <= 0) return points.first;

    double remaining = total * progress.clamp(0.0, 1.0);
    for (var i = 0; i < lengths.length; i++) {
      final len = lengths[i];
      if (remaining <= len || i == lengths.length - 1) {
        final amount = len > 0 ? remaining / len : 0.0;
        final from = points[i];
        final to = points[i + 1];
        return StoryAnimationPoint(
          x: from.x + (to.x - from.x) * amount,
          y: from.y + (to.y - from.y) * amount,
        );
      }
      remaining -= len;
    }
    return points.last;
  }

  /// Ánh xạ chính xác từng `targetId` trong `compositionJson` về đúng `slot.id` trên trang:
  /// 1. Ưu tiên khớp tuyệt đối theo `slot.id` hoặc `slot.storyRoleTemplateId` (hoặc `clip.targetRoleId`).
  /// 2. Nếu `targetId` là mã tạm từ trình soạn thảo CM Web (không trùng UUID trong bảng `/slots`),
  ///    đối chiếu tọa độ xuất phát của clip `(anchorPosX/Y, points.first, keyframes.first)` với tọa độ gốc `(posX, posY)`
  ///    của từng slot trên trang để gắn đúng 100% đường đi cho nhân vật đứng tại vị trí đó (tránh tuyệt đối việc nhân vật A chạy theo đường đi của nhân vật B).
  static Map<String, String> _resolveTargetIdToSlotIdMap(
    List<StoryAnimationClip> allClips,
    List<CharacterSlotTemplate> allPageSlots,
  ) {
    final result = <String, String>{};
    if (allPageSlots.isEmpty) return result;

    final clipsByTid = <String, List<StoryAnimationClip>>{};
    for (final c in allClips) {
      final tid = c.targetId.trim().toLowerCase();
      if (tid.isEmpty || tid == '*') continue;
      clipsByTid.putIfAbsent(tid, () => []).add(c);
    }

    final claimedSlotIds = <String>{};
    final unmappedTids = <String>[];

    // Bước 1: Khớp chính xác theo ID hoặc RoleID
    for (final entry in clipsByTid.entries) {
      final tid = entry.key;
      final tidClips = entry.value;
      String? matchedSlotId;

      for (final s in allPageSlots) {
        final sId = s.id.trim().toLowerCase();
        if (sId == tid || sId.endsWith(tid)) {
          matchedSlotId = s.id;
          break;
        }
      }

      if (matchedSlotId == null) {
        for (final s in allPageSlots) {
          final sRole = s.storyRoleTemplateId?.trim().toLowerCase() ?? '';
          if (sRole.isEmpty) continue;
          if (sRole == tid) {
            matchedSlotId = s.id;
            break;
          }
          for (final c in tidClips) {
            final cRole = c.targetRoleId?.trim().toLowerCase() ?? '';
            if (cRole.isNotEmpty && cRole == sRole) {
              matchedSlotId = s.id;
              break;
            }
          }
          if (matchedSlotId != null) break;
        }
      }

      if (matchedSlotId != null) {
        result[tid] = matchedSlotId;
        claimedSlotIds.add(matchedSlotId);
      } else {
        unmappedTids.add(tid);
      }
    }

    if (unmappedTids.isEmpty) return result;

    // Nếu trang chỉ có đúng 1 slot nhân vật duy nhất
    if (allPageSlots.length == 1) {
      for (final tid in unmappedTids) {
        result[tid] = allPageSlots.first.id;
      }
      return result;
    }

    // Bước 2: Đối chiếu theo khoảng cách Euclid từ điểm bắt đầu của clip tới (posX, posY) của các slot trên trang
    final candidatePairs = <({String tid, String slotId, double distance})>[];
    final tidsWithAnchor = <String>{};

    for (final tid in unmappedTids) {
      StoryAnimationPoint? anchor;
      for (final c in clipsByTid[tid]!) {
        anchor = c.initialAnchorPoint;
        if (anchor != null) break;
      }
      if (anchor != null) {
        tidsWithAnchor.add(tid);
        for (final s in allPageSlots) {
          final dx = s.posX - anchor.x;
          final dy = s.posY - anchor.y;
          final dist = math.sqrt(dx * dx + dy * dy);
          candidatePairs.add((tid: tid, slotId: s.id, distance: dist));
        }
      }
    }

    candidatePairs.sort((a, b) => a.distance.compareTo(b.distance));

    final assignedTids = <String>{};
    // Ưu tiên ghép 1-1 cho các slot chưa bị chiếm
    for (final pair in candidatePairs) {
      if (assignedTids.contains(pair.tid)) continue;
      if (claimedSlotIds.contains(pair.slotId)) continue;
      result[pair.tid] = pair.slotId;
      assignedTids.add(pair.tid);
      claimedSlotIds.add(pair.slotId);
    }
    // Nếu vẫn còn tid có tọa độ anchor chưa được ghép (ví dụ tất cả slot đã claimed), ghép vào slot gần nhất
    for (final pair in candidatePairs) {
      if (assignedTids.contains(pair.tid)) continue;
      result[pair.tid] = pair.slotId;
      assignedTids.add(pair.tid);
    }

    // Bước 3: Chỉ những clip preset không có tọa độ và khi số lượng unmappedTids bằng đúng số slot trên trang mới ghép theo thứ tự còn trống
    final remainingNoAnchor = unmappedTids
        .where((t) => !tidsWithAnchor.contains(t) && !result.containsKey(t))
        .toList();
    if (remainingNoAnchor.isNotEmpty &&
        unmappedTids.length == allPageSlots.length) {
      final freeSlots = allPageSlots
          .where((s) => !claimedSlotIds.contains(s.id))
          .toList();
      for (var i = 0;
          i < remainingNoAnchor.length && i < freeSlots.length;
          i++) {
        result[remainingNoAnchor[i]] = freeSlots[i].id;
      }
    }

    return result;
  }

  /// Evaluates `(x%, y%, scale, rotation, opacity)` for `slot` at `playheadMs`.
  static SlotRenderState evaluateSlotAnimation(
    CharacterSlotTemplate slot,
    List<StoryAnimationClip> clips,
    double playheadMs, {
    int slotIndex = 0,
    int totalSlots = 1,
    List<CharacterSlotTemplate> allPageSlots = const [],
  }) {
    double x = slot.posX;
    double y = slot.posY;
    double scale = slot.scale > 0 ? slot.scale : 1.0;
    double rotation = slot.rotation;
    double opacity = 1.0;

    final effectivePageSlots =
        allPageSlots.isNotEmpty ? allPageSlots : <CharacterSlotTemplate>[slot];
    final targetToSlotMap = _resolveTargetIdToSlotIdMap(
      clips,
      effectivePageSlots,
    );

    final related = <StoryAnimationClip>[
      ...slot.animationClips,
      ...clips.where((clip) {
        final tid = clip.targetId.trim().toLowerCase();
        if (tid == '*' || tid.isEmpty) return true;
        final mappedSlotId = targetToSlotMap[tid];
        if (mappedSlotId != null) {
          return mappedSlotId == slot.id;
        }
        return false;
      }),
    ];

    // Khử trùng lặp nếu cùng 1 clip vừa nằm trong slot.animationClips vừa nằm trong page.animationClips
    final deduped = <StoryAnimationClip>[];
    final seenClipKeys = <String>{};
    for (final c in related) {
      final key = '${c.id}:${c.startMs}:${c.durationMs}:${c.kind}:${c.preset ?? ""}';
      if (seenClipKeys.add(key)) {
        deduped.add(c);
      }
    }
    deduped.sort((a, b) => a.startMs.compareTo(b.startMs));

    for (final clip in deduped) {
      final start = math.max(0.0, clip.startMs);
      final duration = math.max(1.0, clip.durationMs);
      final local = playheadMs - start;
      if (local < 0) continue;

      if (clip.kind == 'keyframes') {
        x = interpolateKeyframes(clip.keyframes, 'x', local, x);
        y = interpolateKeyframes(clip.keyframes, 'y', local, y);
        scale = interpolateKeyframes(clip.keyframes, 'scale', local, scale);
        rotation = interpolateKeyframes(clip.keyframes, 'rotation', local, rotation);
        opacity = interpolateKeyframes(clip.keyframes, 'opacity', local, opacity);
        continue;
      }

      if (clip.kind == 'path') {
        final rawProgress = (local / duration).clamp(0.0, 1.0);
        final progress = ease(rawProgress, clip.easing);
        final effectivePoints = clip.points.length == 1
            ? <StoryAnimationPoint>[
                StoryAnimationPoint(x: x, y: y),
                clip.points.first,
              ]
            : clip.points;
        final pt = pointOnPath(effectivePoints, progress);
        if (pt != null) {
          x = pt.x;
          y = pt.y;
        }
        continue;
      }

      if (clip.kind != 'preset') continue;
      final rawProgress = (local / duration).clamp(0.0, 1.0);
      final progress = ease(rawProgress, clip.easing);
      final amount = progress.clamp(0.0, 1.0);
      final distance = clip.distance != 0 ? clip.distance : 12.0;
      final presetName = clip.preset?.trim().toLowerCase() ?? '';
      // Khớp 100% với FE/src/features/content/utils/storyAnimation.js (đủ 20 preset của CM)
      final wave = amount == 1.0 ? 0.0 : math.sin(amount * math.pi * 2.0);
      final arch = amount == 1.0 ? 0.0 : math.sin(amount * math.pi);

      switch (presetName) {
        case 'appear':
          opacity = amount;
          scale *= 0.88 + amount * 0.12;
          break;
        case 'move':
          x = (x + amount * distance).clamp(0.0, 100.0);
          break;
        case 'jump':
          y -= arch * distance;
          break;
        case 'spin':
          rotation += amount * 360.0;
          break;
        case 'walk':
          y -= amount == 1.0
              ? 0.0
              : (math.sin(amount * math.pi * 4.0)).abs() * 2.0;
          break;
        case 'fade-in':
          opacity = amount;
          break;
        case 'fade-out':
          opacity = 1.0 - amount;
          break;
        case 'slide-left':
          x = (x - amount * distance).clamp(0.0, 100.0);
          break;
        case 'slide-up':
          y = (y - amount * distance).clamp(0.0, 100.0);
          break;
        case 'slide-down':
          y = (y + amount * distance).clamp(0.0, 100.0);
          break;
        case 'zoom-in':
          scale *= 1.0 + amount * 0.3;
          break;
        case 'zoom-out':
          scale *= 1.0 - amount * 0.3;
          break;
        case 'pulse':
          scale *= 1.0 + arch * 0.2;
          break;
        case 'shake':
          x += amount == 1.0
              ? 0.0
              : math.sin(amount * math.pi * 8.0) *
                  (1.0 - amount) *
                  distance /
                  4.0;
          break;
        case 'wobble':
          rotation += wave * 15.0;
          break;
        case 'float':
          y -= arch * distance / 3.0;
          break;
        case 'bounce':
          y -= amount == 1.0
              ? 0.0
              : (math.sin(amount * math.pi * 3.0)).abs() *
                  (1.0 - amount) *
                  distance;
          break;
        case 'nod':
          rotation += amount == 1.0
              ? 0.0
              : (1.0 - math.cos(amount * math.pi * 4.0)) * 6.0;
          break;
        case 'spin-reverse':
          rotation -= amount * 360.0;
          break;
        case 'sway':
          x += wave * distance / 3.0;
          break;
      }
    }

    return SlotRenderState(
      x: x,
      y: y,
      scale: scale,
      rotation: rotation,
      opacity: opacity.clamp(0.0, 1.0),
    );
  }

  /// Total duration in ms for a set of clips on a page.
  static double animationDuration(
    List<StoryAnimationClip> clips, {
    List<CharacterSlotTemplate> slots = const [],
    double minDurationMs = 2400.0,
    double loopHoldMs = 0.0,
  }) {
    double maxEnd = 0.0;
    for (final clip in clips) {
      final end = math.max(0.0, clip.startMs) + math.max(0.0, clip.durationMs);
      if (end > maxEnd) maxEnd = end;
    }
    for (final slot in slots) {
      for (final clip in slot.animationClips) {
        final end = math.max(0.0, clip.startMs) + math.max(0.0, clip.durationMs);
        if (end > maxEnd) maxEnd = end;
      }
    }
    return math.max(minDurationMs, maxEnd + loopHoldMs);
  }

  /// Giu nguyen danh sach slot do Content Manager thiet lap, khong tu y gop waypoint
  static List<CharacterSlotTemplate> collapseRoleWaypoints(
    List<CharacterSlotTemplate> rawSlots,
  ) {
    return List<CharacterSlotTemplate>.from(rawSlots);
  }

  /// Xây dựng clips chuyển động chuẩn 100% theo `compositionJson` của Content Manager (CM):
  /// - Chỉ lấy đúng các animationClips do CM thiết lập trong `compositionJson` / `slot.animationClips`.
  /// - Không tự sinh đường đi giả khi trang không có thiết lập chuyển động.
  static List<StoryAnimationClip> buildContextualClipsForSlots({
    required List<CharacterSlotTemplate> slots,
    List<CharacterSlotTemplate> previousSlots = const [],
    required int pageNumber,
    String storyTitle = '',
    String? characterAction,
  }) {
    final clips = <StoryAnimationClip>[];
    for (final slot in slots) {
      if (slot.animationClips.isNotEmpty) {
        clips.addAll(slot.animationClips);
      }
    }
    return clips;
  }
}
