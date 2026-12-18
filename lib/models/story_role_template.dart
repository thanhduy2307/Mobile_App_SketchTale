import '../utils/app_config.dart';
import 'backend_enums.dart';

/// Model representing StoryRoleTemplate from Swagger:
/// - GET /api/story-template/{storyId}/roles (Role Child: active roles)
/// - GET /api/role/{id} (Role Child: role by id)
/// (CM-only: all-roles, POST, PUT, DELETE)
class StoryRoleTemplate {
  final String id;
  final String storyTemplateId;
  final StoryRoleType storyRoleType;
  final String roleName;
  final String? description;
  final bool allowCustomCharacter;
  final bool requiresParentApproval;
  final String? defaultAssetUrl;
  final CharTypeCategory? category;
  final bool canFly;
  final bool canSwim;
  final int? status;
  final String? createdAt;
  final String? createBy;
  final String? updatedAt;
  final String? updateBy;

  const StoryRoleTemplate({
    required this.id,
    required this.storyTemplateId,
    this.storyRoleType = StoryRoleType.mainCharacter,
    required this.roleName,
    this.description,
    this.allowCustomCharacter = true,
    this.requiresParentApproval = false,
    this.defaultAssetUrl,
    this.category,
    this.canFly = false,
    this.canSwim = false,
    this.status,
    this.createdAt,
    this.createBy,
    this.updatedAt,
    this.updateBy,
  });

  /// Helper getter alias for roleName
  String get name => roleName;

  /// Tên vai diễn đã gộp bỏ số thứ tự trang/pose ở cuối (ví dụ: "Thỏ 1", "Thỏ 2" -> "Thỏ")
  String get baseRoleName => extractBaseRoleName(roleName);

  /// Chuẩn hóa tên vai diễn gốc bằng cách bỏ số thứ tự ở cuối
  static String extractBaseRoleName(String rawName) {
    final cleaned = rawName
        .trim()
        .replaceAll(RegExp(r'[\s_\-#()]*\d+\s*\)?$'), '')
        .trim();
    return cleaned.isNotEmpty ? cleaned : rawName.trim();
  }

  /// Full URL for role default visual asset
  String get fullDefaultAssetUrl => AppConfig.resolveImageUrl(defaultAssetUrl);

  /// Kid-friendly role title
  String get roleTitleWithEmoji {
    return roleName;
  }

  /// Danh sách nhãn đặc điểm vai diễn (Category, CanFly, CanSwim) từ Backend
  List<String> get traitBadges {
    final badges = <String>[];
    if (category != null) {
      badges.add(category!.displayName);
    }
    if (canFly) {
      badges.add('Biết bay');
    }
    if (canSwim) {
      badges.add('Biết bơi');
    }
    return badges;
  }

  /// Kid-friendly type badge
  String get typeLabel {
    switch (storyRoleType) {
      case StoryRoleType.mainCharacter:
        return 'Nhân Vật Chính';
      case StoryRoleType.companion:
        return 'Bạn Đồng Hành';
      case StoryRoleType.supporting:
        return 'Nhân Vật Phụ';
      case StoryRoleType.other:
        return 'Vai Trò Khác';
    }
  }

  factory StoryRoleTemplate.fromJson(Map<String, dynamic> json) {
    int rawType = 0;
    if (json['storyRoleType'] is int) {
      rawType = json['storyRoleType'] as int;
    } else if (json['storyRoleType'] != null) {
      rawType = int.tryParse(json['storyRoleType'].toString()) ?? 0;
    }

    return StoryRoleTemplate(
      id: json['id']?.toString() ?? '',
      storyTemplateId: json['storyTemplateId']?.toString() ?? '',
      storyRoleType: StoryRoleType.fromInt(rawType),
      roleName: json['roleName']?.toString() ?? 'Nhân vật',
      description: json['description']?.toString(),
      allowCustomCharacter: json['allowCustomCharacter'] == true ||
          json['allowCustomCharacter']?.toString() == 'true',
      requiresParentApproval: json['requiresParentApproval'] == true ||
          json['requiresParentApproval']?.toString() == 'true',
      defaultAssetUrl: json['defaultAssetUrl']?.toString(),
      category: CharTypeCategory.fromValue(json['category'] ?? json['Category']),
      canFly: json['canFly'] == true ||
          json['CanFly'] == true ||
          json['canFly']?.toString().toLowerCase() == 'true',
      canSwim: json['canSwim'] == true ||
          json['CanSwim'] == true ||
          json['canSwim']?.toString().toLowerCase() == 'true',
      status: json['status'] is int ? json['status'] as int : null,
      createdAt: json['createdAt']?.toString(),
      createBy: json['createBy']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      updateBy: json['updateBy']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'storyTemplateId': storyTemplateId,
      'storyRoleType': storyRoleType.index,
      'roleName': roleName,
      'description': description,
      'allowCustomCharacter': allowCustomCharacter,
      'requiresParentApproval': requiresParentApproval,
      'defaultAssetUrl': defaultAssetUrl,
      if (category != null) 'category': category!.index,
      'canFly': canFly,
      'canSwim': canSwim,
      'status': status,
      'createdAt': createdAt,
      'createBy': createBy,
      'updatedAt': updatedAt,
      'updateBy': updateBy,
    };
  }

  StoryRoleTemplate copyWith({
    String? id,
    String? storyTemplateId,
    StoryRoleType? storyRoleType,
    String? roleName,
    String? description,
    bool? allowCustomCharacter,
    bool? requiresParentApproval,
    String? defaultAssetUrl,
    CharTypeCategory? category,
    bool? canFly,
    bool? canSwim,
    int? status,
    String? createdAt,
    String? createBy,
    String? updatedAt,
    String? updateBy,
  }) {
    return StoryRoleTemplate(
      id: id ?? this.id,
      storyTemplateId: storyTemplateId ?? this.storyTemplateId,
      storyRoleType: storyRoleType ?? this.storyRoleType,
      roleName: roleName ?? this.roleName,
      description: description ?? this.description,
      allowCustomCharacter: allowCustomCharacter ?? this.allowCustomCharacter,
      requiresParentApproval: requiresParentApproval ?? this.requiresParentApproval,
      defaultAssetUrl: defaultAssetUrl ?? this.defaultAssetUrl,
      category: category ?? this.category,
      canFly: canFly ?? this.canFly,
      canSwim: canSwim ?? this.canSwim,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      createBy: createBy ?? this.createBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updateBy: updateBy ?? this.updateBy,
    );
  }
}

/// Nhóm các vai diễn cùng một nhân vật xuyên suốt nhiều trang truyện
/// (Ví dụ: gộp "Thỏ 1", "Thỏ 2", "Thỏ 3" thành 1 nhóm vai diễn duy nhất là "Thỏ").
class StoryRoleGroup {
  final String baseName;
  final StoryRoleTemplate primaryRole;
  final List<StoryRoleTemplate> roles;

  const StoryRoleGroup({
    required this.baseName,
    required this.primaryRole,
    required this.roles,
  });

  String get id => primaryRole.id;

  StoryRoleType get storyRoleType => primaryRole.storyRoleType;

  String get fullDefaultAssetUrl {
    for (final r in roles) {
      if (r.fullDefaultAssetUrl.isNotEmpty) {
        return r.fullDefaultAssetUrl;
      }
    }
    return primaryRole.fullDefaultAssetUrl;
  }

  bool containsRoleId(String? roleId) {
    if (roleId == null || roleId.isEmpty) return false;
    final clean = roleId.toLowerCase().trim();
    return roles.any((r) => r.id.toLowerCase().trim() == clean);
  }

  /// Gom danh sách `StoryRoleTemplate` của truyện thành các nhóm nhân vật duy nhất theo `baseRoleName`
  static List<StoryRoleGroup> groupRoles(List<StoryRoleTemplate> rawRoles) {
    if (rawRoles.isEmpty) return const [];
    final map = <String, List<StoryRoleTemplate>>{};
    final displayNames = <String, String>{};

    for (final role in rawRoles) {
      final base = role.baseRoleName;
      final key = base.toLowerCase().trim();
      if (key.isEmpty) continue;
      map.putIfAbsent(key, () => <StoryRoleTemplate>[]).add(role);
      displayNames.putIfAbsent(key, () => base);
    }

    final groups = <StoryRoleGroup>[];
    for (final entry in map.entries) {
      final list = entry.value;
      if (list.isEmpty) continue;
      final baseName = displayNames[entry.key] ?? list.first.baseRoleName;
      final primary = list.first.copyWith(roleName: baseName);
      groups.add(
        StoryRoleGroup(
          baseName: baseName,
          primaryRole: primary,
          roles: list,
        ),
      );
    }
    return groups;
  }
}
