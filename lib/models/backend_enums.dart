/// Backend Enums definition for SketchTale
/// Converted from C# enums to Dart enums with index matching and helpers
library;

enum CommonStatus {
  draft, // 0
  pending, // 1
  active, // 2
  inactive, // 3
  archived; // 4

  static CommonStatus fromInt(int value) {
    if (value >= 0 && value < CommonStatus.values.length) {
      return CommonStatus.values[value];
    }
    return CommonStatus.active;
  }
}

enum TargetAgeGroup {
  ag6to7, // 0: Age 6 to 7
  age8to10, // 1: Age 8 to 10
  age11to12; // 2: Age 11 to 12

  static TargetAgeGroup fromInt(int value) {
    if (value >= 0 && value < TargetAgeGroup.values.length) {
      return TargetAgeGroup.values[value];
    }
    return TargetAgeGroup.ag6to7;
  }
}

enum ReadingLevel {
  beginner, // 0
  intermediate, // 1
  advanced; // 2

  static ReadingLevel fromInt(int value) {
    if (value >= 0 && value < ReadingLevel.values.length) {
      return ReadingLevel.values[value];
    }
    return ReadingLevel.beginner;
  }
}

enum ParentApprovalStatus {
  notRequired,
  pending,
  approved,
  rejected;

  static ParentApprovalStatus fromInt(int value) {
    if (value >= 0 && value < ParentApprovalStatus.values.length) {
      return ParentApprovalStatus.values[value];
    }
    return ParentApprovalStatus.notRequired;
  }
}

enum DrawingType {
  canvas,
  uploaded;

  static DrawingType fromInt(int value) {
    if (value >= 0 && value < DrawingType.values.length) {
      return DrawingType.values[value];
    }
    return DrawingType.canvas;
  }
}

enum AIGenStatus {
  pending,
  processing,
  success,
  failed;

  static AIGenStatus fromInt(int value) {
    if (value >= 0 && value < AIGenStatus.values.length) {
      return AIGenStatus.values[value];
    }
    return AIGenStatus.pending;
  }
}

enum CharacterStatus {
  preview,
  pending,
  approved,
  rejected,
  hidden;

  static CharacterStatus fromInt(int value) {
    if (value >= 0 && value < CharacterStatus.values.length) {
      return CharacterStatus.values[value];
    }
    return CharacterStatus.preview;
  }

  static CharacterStatus fromValue(dynamic value) {
    if (value == null) {
      return CharacterStatus.preview;
    }
    if (value is CharacterStatus) {
      return value;
    }
    if (value is num) {
      final v = value.toInt();
      switch (v) {
        case 0:
          return CharacterStatus.preview;
        case 1:
          return CharacterStatus.pending;
        case 2:
          return CharacterStatus.approved;
        case 3:
          return CharacterStatus.rejected;
        case 4:
          return CharacterStatus.hidden;
        default:
          return CharacterStatus.approved;
      }
    }
    if (value is String) {
      final str = value.trim().toLowerCase();
      switch (str) {
        case 'preview':
        case 'draft':
        case '0':
          return CharacterStatus.preview;
        case 'pending':
        case '1':
          return CharacterStatus.pending;
        case 'approved':
        case 'active':
        case '2':
          return CharacterStatus.approved;
        case 'rejected':
        case '3':
          return CharacterStatus.rejected;
        case 'hidden':
        case 'inactive':
        case '4':
          return CharacterStatus.hidden;
      }
      final parsed = int.tryParse(str);
      if (parsed != null) {
        return fromInt(parsed);
      }
    }
    return CharacterStatus.preview;
  }
}

extension CharacterStatusX on CharacterStatus {
  int get value => index;

  String get displayName {
    switch (this) {
      case CharacterStatus.preview:
        return 'Bản xem trước';
      case CharacterStatus.pending:
        return 'Đang chờ duyệt';
      case CharacterStatus.approved:
        return 'Ba Mẹ đã duyệt';
      case CharacterStatus.rejected:
        return 'Chưa được duyệt';
      case CharacterStatus.hidden:
        return 'Đã ẩn';
    }
  }

  bool get isApproved => this == CharacterStatus.approved;
  bool get isPending => this == CharacterStatus.pending;
  bool get isPreview => this == CharacterStatus.preview;
  bool get isRejected => this == CharacterStatus.rejected;
  bool get isHidden => this == CharacterStatus.hidden;
}

enum GeneratedStoryStatus {
  inProgress,
  completed,
  hidden;

  static GeneratedStoryStatus fromInt(int value) {
    if (value >= 0 && value < GeneratedStoryStatus.values.length) {
      return GeneratedStoryStatus.values[value];
    }
    return GeneratedStoryStatus.inProgress;
  }

  static GeneratedStoryStatus fromValue(dynamic value) {
    if (value is int) {
      return fromInt(value);
    }
    if (value is GeneratedStoryStatus) {
      return value;
    }
    if (value is String) {
      final str = value.trim().toLowerCase();
      switch (str) {
        case 'inprogress':
        case 'in_progress':
        case '0':
          return GeneratedStoryStatus.inProgress;
        case 'completed':
        case '1':
          return GeneratedStoryStatus.completed;
        case 'hidden':
        case '2':
          return GeneratedStoryStatus.hidden;
      }
    }
    return GeneratedStoryStatus.inProgress;
  }
}

extension GeneratedStoryStatusX on GeneratedStoryStatus {
  int get value => index;
  bool get isInProgress => this == GeneratedStoryStatus.inProgress;
  bool get isCompleted => this == GeneratedStoryStatus.completed;
  bool get isHidden => this == GeneratedStoryStatus.hidden;
}

enum StoryRoleType {
  mainCharacter,
  companion,
  supporting,
  other;

  static StoryRoleType fromInt(int value) {
    if (value >= 0 && value < StoryRoleType.values.length) {
      return StoryRoleType.values[value];
    }
    return StoryRoleType.mainCharacter;
  }
}

enum SubscriptionStatus {
  pendingPayment,
  active,
  expired,
  cancelled;

  static SubscriptionStatus fromInt(int value) {
    if (value >= 0 && value < SubscriptionStatus.values.length) {
      return SubscriptionStatus.values[value];
    }
    return SubscriptionStatus.pendingPayment;
  }
}

enum PaymentStatus {
  pending,
  success,
  failed;

  static PaymentStatus fromInt(int value) {
    if (value >= 0 && value < PaymentStatus.values.length) {
      return PaymentStatus.values[value];
    }
    return PaymentStatus.pending;
  }
}

enum MatchType {
  exact,
  contains,
  regex;

  static MatchType fromInt(int value) {
    if (value >= 0 && value < MatchType.values.length) {
      return MatchType.values[value];
    }
    return MatchType.exact;
  }
}

enum SeverityLevel {
  low,
  medium,
  high,
  blockImmediately;

  static SeverityLevel fromInt(int value) {
    if (value >= 0 && value < SeverityLevel.values.length) {
      return SeverityLevel.values[value];
    }
    return SeverityLevel.low;
  }
}

enum ModerationAction {
  reject,
  flagForReview,
  mask;

  static ModerationAction fromInt(int value) {
    if (value >= 0 && value < ModerationAction.values.length) {
      return ModerationAction.values[value];
    }
    return ModerationAction.reject;
  }
}

enum ModerationStatus {
  pending,
  approved,
  rejected,
  resolved;

  static ModerationStatus fromInt(int value) {
    if (value >= 0 && value < ModerationStatus.values.length) {
      return ModerationStatus.values[value];
    }
    return ModerationStatus.pending;
  }
}

enum ContentReportStatus {
  pending,
  processing,
  resolve,
  dismissed;

  static ContentReportStatus fromInt(int value) {
    if (value >= 0 && value < ContentReportStatus.values.length) {
      return ContentReportStatus.values[value];
    }
    return ContentReportStatus.pending;
  }
}

enum ReportTargetType {
  character,
  story,
  content;

  static ReportTargetType fromInt(int value) {
    if (value >= 0 && value < ReportTargetType.values.length) {
      return ReportTargetType.values[value];
    }
    return ReportTargetType.character;
  }
}

enum AIActionType {
  classifyImage,
  characterGenerate;

  static AIActionType fromInt(int value) {
    if (value >= 0 && value < AIActionType.values.length) {
      return AIActionType.values[value];
    }
    return AIActionType.classifyImage;
  }
}

enum CreditActionType {
  imageClassification,
  characterGeneration,
  characterRegeneration,
  storyExport;

  static CreditActionType fromInt(int value) {
    if (value >= 0 && value < CreditActionType.values.length) {
      return CreditActionType.values[value];
    }
    return CreditActionType.imageClassification;
  }
}

enum CharTypeCategory {
  animal, // 0
  vehicle, // 1
  human, // 2
  fantasy, // 3
  natureAndObject; // 4

  static CharTypeCategory? fromValue(dynamic value) {
    if (value == null) return null;
    if (value is CharTypeCategory) return value;
    if (value is num) {
      final idx = value.toInt();
      if (idx >= 0 && idx < CharTypeCategory.values.length) {
        return CharTypeCategory.values[idx];
      }
      return null;
    }
    final str = value.toString().trim().toLowerCase();
    if (str.isEmpty || str == 'null') return null;
    switch (str) {
      case '0':
      case 'animal':
        return CharTypeCategory.animal;
      case '1':
      case 'vehicle':
        return CharTypeCategory.vehicle;
      case '2':
      case 'human':
        return CharTypeCategory.human;
      case '3':
      case 'fantasy':
        return CharTypeCategory.fantasy;
      case '4':
      case 'natureandobject':
      case 'nature_and_object':
        return CharTypeCategory.natureAndObject;
    }
    final parsed = int.tryParse(str);
    if (parsed != null && parsed >= 0 && parsed < CharTypeCategory.values.length) {
      return CharTypeCategory.values[parsed];
    }
    return null;
  }
}

extension CharTypeCategoryX on CharTypeCategory {
  String get displayName {
    switch (this) {
      case CharTypeCategory.animal:
        return 'Động vật';
      case CharTypeCategory.vehicle:
        return 'Phương tiện';
      case CharTypeCategory.human:
        return 'Con người';
      case CharTypeCategory.fantasy:
        return 'Giả tưởng';
      case CharTypeCategory.natureAndObject:
        return 'Thiên nhiên & Đồ vật';
    }
  }
}
