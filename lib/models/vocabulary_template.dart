import '../utils/app_config.dart';

/// Model representing VocabularyTemplate from Swagger
/// GET /api/story-pages/{pageId}/vocabularies
/// GET / PUT / DELETE /api/story-vocabulary/{id}
class VocabularyTemplate {
  final String id;
  final String storyPageTemplateId;
  final String word;
  final String meaning;
  final String? audioUrl;
  final String? createdAt;
  final String? createBy;
  final String? updatedAt;
  final String? updateBy;
  final String? storyId;
  final String? storyTitle;
  final String? learnedAt;
  final String? ipa;
  final String? wordEn;
  final String? progressId;
  final bool isLearned;
  final int totalListenCount;

  const VocabularyTemplate({
    required this.id,
    required this.storyPageTemplateId,
    required this.word,
    required this.meaning,
    this.audioUrl,
    this.createdAt,
    this.createBy,
    this.updatedAt,
    this.updateBy,
    this.storyId,
    this.storyTitle,
    this.learnedAt,
    this.ipa,
    this.wordEn,
    this.progressId,
    this.isLearned = false,
    this.totalListenCount = 0,
  });

  /// Alias tương thích ngược cho UI cũ
  bool get isMastered => isLearned;

  bool get isLearnedOnServer => isLearned || totalListenCount > 0;

  static String? _pickNonEmpty(List<dynamic> candidates) {
    for (final c in candidates) {
      if (c == null) continue;
      final str = c.toString().trim();
      if (str.isEmpty) continue;
      final lower = str.toLowerCase();
      if (lower == 'null' || lower == 'string') continue;
      return str;
    }
    return null;
  }

  factory VocabularyTemplate.fromJson(Map<String, dynamic> json) {
    final parsedWord = _pickNonEmpty([
          json['wordVi'],
          json['WordVi'],
          json['word'],
          json['Word'],
          json['wordEn'],
          json['WordEn'],
        ]) ??
        '';
    final parsedMeaning = _pickNonEmpty([
          json['meaning'],
          json['Meaning'],
          json['definition'],
          json['Definition'],
        ]) ??
        '';
    final parsedAudio = _pickNonEmpty([
      json['audioUrlVi'],
      json['AudioUrlVi'],
      json['audioUrl'],
      json['AudioUrl'],
      json['audioUrlEn'],
      json['AudioUrlEn'],
    ]);
    final vocabId = _pickNonEmpty([
          json['vocabularyTemplateId'],
          json['VocabularyTemplateId'],
          json['id'],
          json['Id'],
        ]) ??
        '';
    final pageId = _pickNonEmpty([
          json['storyPageTemplateId'],
          json['StoryPageTemplateId'],
        ]) ??
        '';

    return VocabularyTemplate(
      id: vocabId,
      storyPageTemplateId: pageId,
      word: parsedWord,
      meaning: parsedMeaning,
      audioUrl: parsedAudio,
      createdAt: (json['createdAt'] ?? json['CreatedAt'])?.toString(),
      createBy: (json['createBy'] ?? json['CreateBy'])?.toString(),
      updatedAt: (json['updatedAt'] ?? json['UpdatedAt'])?.toString(),
      updateBy: (json['updateBy'] ?? json['UpdateBy'])?.toString(),
      storyId: _pickNonEmpty([
        json['storyTemplateId'],
        json['StoryTemplateId'],
        json['storyId'],
        json['StoryId'],
      ]),
      storyTitle: _pickNonEmpty([json['storyTitle'], json['StoryTitle']]),
      learnedAt: (json['learnedAt'] ?? json['LearnedAt'])?.toString(),
      ipa: _pickNonEmpty([json['ipa'], json['IPA']]),
      wordEn: _pickNonEmpty([json['wordEn'], json['WordEn']]),
      progressId: _pickNonEmpty([
        if (json['vocabularyTemplateId'] != null ||
            json['VocabularyTemplateId'] != null) ...[
          json['id'],
          json['Id'],
        ],
        json['progressId'],
        json['ProgressId'],
      ]),
      isLearned: json['isLearned'] == true ||
          json['IsLearned'] == true ||
          json['isMastered'] == true ||
          json['IsMastered'] == true,
      totalListenCount:
          ((json['totalListenCount'] ?? json['TotalListenCount']) as num?)
                  ?.toInt() ??
              0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vocabularyTemplateId': id,
      'storyPageTemplateId': storyPageTemplateId,
      'word': word,
      'wordVi': word,
      'meaning': meaning,
      if (audioUrl != null) 'audioUrl': audioUrl,
      if (audioUrl != null) 'audioUrlVi': audioUrl,
      'createdAt': createdAt,
      'createBy': createBy,
      'updatedAt': updatedAt,
      'updateBy': updateBy,
      if (storyId != null) 'storyId': storyId,
      if (storyTitle != null) 'storyTitle': storyTitle,
      if (learnedAt != null) 'learnedAt': learnedAt,
      if (ipa != null) 'ipa': ipa,
      if (wordEn != null) 'wordEn': wordEn,
      if (progressId != null) 'progressId': progressId,
      'isLearned': isLearned,
      'totalListenCount': totalListenCount,
    };
  }

  VocabularyTemplate copyWith({
    String? id,
    String? storyPageTemplateId,
    String? word,
    String? meaning,
    String? audioUrl,
    String? createdAt,
    String? createBy,
    String? updatedAt,
    String? updateBy,
    String? storyId,
    String? storyTitle,
    String? learnedAt,
    String? ipa,
    String? wordEn,
    String? progressId,
    bool? isLearned,
    int? totalListenCount,
  }) {
    return VocabularyTemplate(
      id: id ?? this.id,
      storyPageTemplateId: storyPageTemplateId ?? this.storyPageTemplateId,
      word: word ?? this.word,
      meaning: meaning ?? this.meaning,
      audioUrl: audioUrl ?? this.audioUrl,
      createdAt: createdAt ?? this.createdAt,
      createBy: createBy ?? this.createBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updateBy: updateBy ?? this.updateBy,
      storyId: storyId ?? this.storyId,
      storyTitle: storyTitle ?? this.storyTitle,
      learnedAt: learnedAt ?? this.learnedAt,
      ipa: ipa ?? this.ipa,
      wordEn: wordEn ?? this.wordEn,
      progressId: progressId ?? this.progressId,
      isLearned: isLearned ?? this.isLearned,
      totalListenCount: totalListenCount ?? this.totalListenCount,
    );
  }

  /// Gộp hai bản ghi của cùng một từ vựng, giữ lại các thông tin đầy đủ nhất
  VocabularyTemplate mergeWith(VocabularyTemplate other) {
    final preferOtherId =
        !AppConfig.isValidUuid(id) && AppConfig.isValidUuid(other.id);
    return VocabularyTemplate(
      id: preferOtherId ? other.id : (id.isNotEmpty ? id : other.id),
      storyPageTemplateId: storyPageTemplateId.isNotEmpty
          ? storyPageTemplateId
          : other.storyPageTemplateId,
      word: word.isNotEmpty ? word : other.word,
      meaning: meaning.length >= other.meaning.length ? meaning : other.meaning,
      audioUrl: (audioUrl != null && audioUrl!.isNotEmpty)
          ? audioUrl
          : other.audioUrl,
      createdAt: createdAt ?? other.createdAt,
      createBy: createBy ?? other.createBy,
      updatedAt: updatedAt ?? other.updatedAt,
      updateBy: updateBy ?? other.updateBy,
      storyId: (storyId != null && storyId!.isNotEmpty)
          ? storyId
          : other.storyId,
      storyTitle: (storyTitle != null && storyTitle!.isNotEmpty)
          ? storyTitle
          : other.storyTitle,
      learnedAt: learnedAt ?? other.learnedAt,
      ipa: (ipa != null && ipa!.isNotEmpty) ? ipa : other.ipa,
      wordEn: (wordEn != null && wordEn!.isNotEmpty) ? wordEn : other.wordEn,
      progressId: (progressId != null && progressId!.isNotEmpty)
          ? progressId
          : other.progressId,
      isLearned: isLearned || other.isLearned,
      totalListenCount: totalListenCount >= other.totalListenCount
          ? totalListenCount
          : other.totalListenCount,
    );
  }

  bool get hasValidAudio {
    final raw = audioUrl?.trim() ?? '';
    if (raw.isEmpty) return false;
    final lower = raw.toLowerCase();
    return lower != 'null' && lower != 'string';
  }

  /// Resolves audio URL
  String get fullAudioUrl => AppConfig.resolveImageUrl(audioUrl);
}
