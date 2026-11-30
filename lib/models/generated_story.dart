import 'backend_enums.dart';
import 'character_mapping.dart';

/// Model đại diện cho phiên truyện cá nhân hóa của bé (GeneratedStoryDto & GeneratedStoryDetailsDto)
/// từ các endpoint /api/generated-stories
class GeneratedStoryModel {
  final String id;
  final String childProfileId;
  final String storyTemplateId;
  final int lastPageRead;
  final int status;
  final bool isFavorite;
  final List<UserStoryCharacterMapping> mappings;

  const GeneratedStoryModel({
    required this.id,
    required this.childProfileId,
    required this.storyTemplateId,
    this.lastPageRead = 0,
    this.status = 0,
    this.isFavorite = false,
    this.mappings = const [],
  });

  GeneratedStoryStatus get storyStatus => GeneratedStoryStatus.fromInt(status);

  factory GeneratedStoryModel.fromJson(Map<String, dynamic> json) {
    final rawMappings = json['userStoryCharacterMappings'] ??
        json['UserStoryCharacterMappings'];
    final parsedMappings = rawMappings is List
        ? rawMappings
            .whereType<Map>()
            .map((m) => UserStoryCharacterMapping.fromJson(
                  Map<String, dynamic>.from(m),
                ))
            .toList()
        : const <UserStoryCharacterMapping>[];

    final rawStatus = json['status'] ?? json['Status'] ?? 0;
    final int parsedStatus;
    if (rawStatus is num) {
      parsedStatus = rawStatus.toInt();
    } else {
      parsedStatus = int.tryParse(rawStatus.toString()) ?? 0;
    }

    final rawLastPage = json['lastPageRead'] ?? json['LastPageRead'] ?? 0;
    final int parsedLastPage = (rawLastPage is num)
        ? rawLastPage.toInt()
        : (int.tryParse(rawLastPage.toString()) ?? 0);

    return GeneratedStoryModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      childProfileId:
          (json['childProfileId'] ?? json['ChildProfileId'] ?? '').toString(),
      storyTemplateId:
          (json['storyTemplateId'] ?? json['StoryTemplateId'] ?? '').toString(),
      lastPageRead: parsedLastPage,
      status: parsedStatus,
      isFavorite: json['isFavorite'] == true || json['IsFavorite'] == true,
      mappings: parsedMappings,
    );
  }
}

