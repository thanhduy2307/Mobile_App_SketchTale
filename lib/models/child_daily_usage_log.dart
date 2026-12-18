/// Models for ChildDailyUsageLog endpoints (`/api/child-daily-usage-logs`)
class ChildDailyUsageLog {
  final String id;
  final String childProfileId;
  final String childNickName;
  final String logDate; // yyyy-MM-dd
  final int durationSecond;
  final double durationMinutes;
  final int characterCreatedCount;
  final int storyReadCount;
  final int dailyTimeLimitMinutes;
  final int remainingTimeLimitMinutes;
  final int dailyCharacterLimit;
  final int remainingCharacterLimit;
  final bool isTimeLimitReached;
  final bool isCharacterLimitReached;
  final String message;

  const ChildDailyUsageLog({
    this.id = '',
    required this.childProfileId,
    this.childNickName = '',
    required this.logDate,
    this.durationSecond = 0,
    this.durationMinutes = 0,
    this.characterCreatedCount = 0,
    this.storyReadCount = 0,
    this.dailyTimeLimitMinutes = 45,
    this.remainingTimeLimitMinutes = 45,
    this.dailyCharacterLimit = 5,
    this.remainingCharacterLimit = 5,
    this.isTimeLimitReached = false,
    this.isCharacterLimitReached = false,
    this.message = '',
  });

  static int _asInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double _asDouble(dynamic value, {double fallback = 0}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static bool _asBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    if (value is num) return value != 0;
    return fallback;
  }

  factory ChildDailyUsageLog.fromJson(Map<String, dynamic> json) {
    final durationSec = _asInt(
      json['durationSecond'] ?? json['DurationSecond'],
    );
    final durationMin = _asDouble(
      json['durationMinutes'] ?? json['DurationMinutes'],
      fallback: durationSec / 60.0,
    );
    final remainingTime = _asInt(
      json['remainingTimeLimitMinutes'] ?? json['RemainingTimeLimitMinutes'],
      fallback: 45,
    );
    final remainingChar = _asInt(
      json['remainingCharacterLimit'] ?? json['RemainingCharacterLimit'],
      fallback: 5,
    );

    return ChildDailyUsageLog(
      id: (json['id'] ?? json['Id'])?.toString() ?? '',
      childProfileId:
          (json['childProfileId'] ?? json['ChildProfileId'])?.toString() ?? '',
      childNickName:
          (json['childNickName'] ?? json['ChildNickName'])?.toString() ?? '',
      logDate: (json['logDate'] ?? json['LogDate'])?.toString() ?? '',
      durationSecond: durationSec,
      durationMinutes: durationMin,
      characterCreatedCount: _asInt(
        json['characterCreatedCount'] ?? json['CharacterCreatedCount'],
      ),
      storyReadCount: _asInt(
        json['storyReadCount'] ?? json['StoryReadCount'],
      ),
      dailyTimeLimitMinutes: _asInt(
        json['dailyTimeLimitMinutes'] ?? json['DailyTimeLimitMinutes'],
        fallback: 45,
      ),
      remainingTimeLimitMinutes: remainingTime,
      dailyCharacterLimit: _asInt(
        json['dailyCharacterLimit'] ?? json['DailyCharacterLimit'],
        fallback: 5,
      ),
      remainingCharacterLimit: remainingChar,
      isTimeLimitReached: _asBool(
        json['isTimeLimitReached'] ?? json['IsTimeLimitReached'],
        fallback: remainingTime <= 0,
      ),
      isCharacterLimitReached: _asBool(
        json['isCharacterLimitReached'] ?? json['IsCharacterLimitReached'],
        fallback: remainingChar <= 0,
      ),
      message: (json['message'] ?? json['Message'])?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'childProfileId': childProfileId,
        'childNickName': childNickName,
        'logDate': logDate,
        'durationSecond': durationSecond,
        'durationMinutes': durationMinutes,
        'characterCreatedCount': characterCreatedCount,
        'storyReadCount': storyReadCount,
        'dailyTimeLimitMinutes': dailyTimeLimitMinutes,
        'remainingTimeLimitMinutes': remainingTimeLimitMinutes,
        'dailyCharacterLimit': dailyCharacterLimit,
        'remainingCharacterLimit': remainingCharacterLimit,
        'isTimeLimitReached': isTimeLimitReached,
        'isCharacterLimitReached': isCharacterLimitReached,
        'message': message,
      };

  /// Thời lượng hiển thị thân thiện (vd: "15 phút", "1 giờ 10 phút", "42 giây")
  String get formattedDuration {
    if (durationSecond <= 0) return '0 phút';
    if (durationSecond < 60) return '$durationSecond giây';
    final totalMinutes = (durationSecond / 60).floor();
    if (totalMinutes < 60) return '$totalMinutes phút';
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (mins == 0) return '$hours giờ';
    return '$hours giờ $mins phút';
  }

  /// Số phút đã dùng (làm tròn xuống theo chuẩn Backend)
  int get usedMinutes => (durationSecond / 60).floor();

  ChildDailyUsageLog copyWith({
    int? dailyTimeLimitMinutes,
    int? remainingTimeLimitMinutes,
    int? dailyCharacterLimit,
    int? remainingCharacterLimit,
    bool? isTimeLimitReached,
    bool? isCharacterLimitReached,
    String? message,
  }) {
    return ChildDailyUsageLog(
      id: id,
      childProfileId: childProfileId,
      childNickName: childNickName,
      logDate: logDate,
      durationSecond: durationSecond,
      durationMinutes: durationMinutes,
      characterCreatedCount: characterCreatedCount,
      storyReadCount: storyReadCount,
      dailyTimeLimitMinutes:
          dailyTimeLimitMinutes ?? this.dailyTimeLimitMinutes,
      remainingTimeLimitMinutes:
          remainingTimeLimitMinutes ?? this.remainingTimeLimitMinutes,
      dailyCharacterLimit: dailyCharacterLimit ?? this.dailyCharacterLimit,
      remainingCharacterLimit:
          remainingCharacterLimit ?? this.remainingCharacterLimit,
      isTimeLimitReached: isTimeLimitReached ?? this.isTimeLimitReached,
      isCharacterLimitReached:
          isCharacterLimitReached ?? this.isCharacterLimitReached,
      message: message ?? this.message,
    );
  }
}

class ChildDailyUsageSummary {
  final String childProfileId;
  final String childNickName;
  final int totalActiveDays;
  final int totalDurationSeconds;
  final double totalDurationMinutes;
  final double averageDailyDurationMinutes;
  final int totalCharactersCreated;
  final int totalStoriesRead;
  final int dailyTimeLimitMinutes;
  final int remainingTimeLimitMinutes;
  final int dailyCharacterLimit;
  final int remainingCharacterLimit;
  final List<ChildDailyUsageLog> dailyLogs;

  const ChildDailyUsageSummary({
    required this.childProfileId,
    this.childNickName = '',
    this.totalActiveDays = 0,
    this.totalDurationSeconds = 0,
    this.totalDurationMinutes = 0,
    this.averageDailyDurationMinutes = 0,
    this.totalCharactersCreated = 0,
    this.totalStoriesRead = 0,
    this.dailyTimeLimitMinutes = 45,
    this.remainingTimeLimitMinutes = 45,
    this.dailyCharacterLimit = 5,
    this.remainingCharacterLimit = 5,
    this.dailyLogs = const [],
  });

  factory ChildDailyUsageSummary.fromJson(Map<String, dynamic> json) {
    final rawLogs =
        json['dailyLogs'] ?? json['DailyLogs'] ?? const <dynamic>[];
    final parsedLogs = <ChildDailyUsageLog>[];
    if (rawLogs is List) {
      for (final item in rawLogs) {
        if (item is Map<String, dynamic>) {
          parsedLogs.add(ChildDailyUsageLog.fromJson(item));
        } else if (item is Map) {
          parsedLogs.add(
            ChildDailyUsageLog.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return ChildDailyUsageSummary(
      childProfileId:
          (json['childProfileId'] ?? json['ChildProfileId'])?.toString() ?? '',
      childNickName:
          (json['childNickName'] ?? json['ChildNickName'])?.toString() ?? '',
      totalActiveDays: ChildDailyUsageLog._asInt(
        json['totalActiveDays'] ?? json['TotalActiveDays'],
      ),
      totalDurationSeconds: ChildDailyUsageLog._asInt(
        json['totalDurationSeconds'] ?? json['TotalDurationSeconds'],
      ),
      totalDurationMinutes: ChildDailyUsageLog._asDouble(
        json['totalDurationMinutes'] ?? json['TotalDurationMinutes'],
      ),
      averageDailyDurationMinutes: ChildDailyUsageLog._asDouble(
        json['averageDailyDurationMinutes'] ??
            json['AverageDailyDurationMinutes'],
      ),
      totalCharactersCreated: ChildDailyUsageLog._asInt(
        json['totalCharactersCreated'] ?? json['TotalCharactersCreated'],
      ),
      totalStoriesRead: ChildDailyUsageLog._asInt(
        json['totalStoriesRead'] ?? json['TotalStoriesRead'],
      ),
      dailyTimeLimitMinutes: ChildDailyUsageLog._asInt(
        json['dailyTimeLimitMinutes'] ?? json['DailyTimeLimitMinutes'],
        fallback: 45,
      ),
      remainingTimeLimitMinutes: ChildDailyUsageLog._asInt(
        json['remainingTimeLimitMinutes'] ?? json['RemainingTimeLimitMinutes'],
        fallback: 45,
      ),
      dailyCharacterLimit: ChildDailyUsageLog._asInt(
        json['dailyCharacterLimit'] ?? json['DailyCharacterLimit'],
        fallback: 5,
      ),
      remainingCharacterLimit: ChildDailyUsageLog._asInt(
        json['remainingCharacterLimit'] ?? json['RemainingCharacterLimit'],
        fallback: 5,
      ),
      dailyLogs: parsedLogs,
    );
  }
}
