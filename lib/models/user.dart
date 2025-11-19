class User {
  final String id;
  final String email;
  final String displayName;
  final String? avatarUrl;
  final SubscriptionStatus subscriptionStatus;
  final DateTime? trialEndDate;
  final int currentStreak;
  final int totalSummariesRead;
  final DateTime? lastActivityDate;
  final List<String> achievements;
  final List<String> favoriteCategories;
  final UserPreferences preferences;
  final DateTime createdAt;

  User({
    required this.id,
    required this.email,
    required this.displayName,
    this.avatarUrl,
    this.subscriptionStatus = SubscriptionStatus.trial,
    this.trialEndDate,
    this.currentStreak = 0,
    this.totalSummariesRead = 0,
    this.lastActivityDate,
    this.achievements = const [],
    this.favoriteCategories = const [],
    required this.preferences,
    required this.createdAt,
  });

  User copyWith({
    String? id,
    String? email,
    String? displayName,
    String? avatarUrl,
    SubscriptionStatus? subscriptionStatus,
    DateTime? trialEndDate,
    int? currentStreak,
    int? totalSummariesRead,
    DateTime? lastActivityDate,
    List<String>? achievements,
    List<String>? favoriteCategories,
    UserPreferences? preferences,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      trialEndDate: trialEndDate ?? this.trialEndDate,
      currentStreak: currentStreak ?? this.currentStreak,
      totalSummariesRead: totalSummariesRead ?? this.totalSummariesRead,
      lastActivityDate: lastActivityDate ?? this.lastActivityDate,
      achievements: achievements ?? this.achievements,
      favoriteCategories: favoriteCategories ?? this.favoriteCategories,
      preferences: preferences ?? this.preferences,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool get hasActiveTrial {
    if (subscriptionStatus != SubscriptionStatus.trial) return false;
    if (trialEndDate == null) return false;
    return DateTime.now().isBefore(trialEndDate!);
  }

  bool get hasActiveSubscription {
    return subscriptionStatus == SubscriptionStatus.monthly ||
           subscriptionStatus == SubscriptionStatus.yearly ||
           hasActiveTrial;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'avatarUrl': avatarUrl,
      'subscriptionStatus': subscriptionStatus.toString(),
      'trialEndDate': trialEndDate?.toIso8601String(),
      'currentStreak': currentStreak,
      'totalSummariesRead': totalSummariesRead,
      'lastActivityDate': lastActivityDate?.toIso8601String(),
      'achievements': achievements,
      'favoriteCategories': favoriteCategories,
      'preferences': preferences.toJson(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'],
      displayName: json['displayName'],
      avatarUrl: json['avatarUrl'],
      subscriptionStatus: SubscriptionStatus.values.firstWhere(
        (e) => e.toString() == json['subscriptionStatus'],
        orElse: () => SubscriptionStatus.trial,
      ),
      trialEndDate: json['trialEndDate'] != null
          ? DateTime.parse(json['trialEndDate'])
          : null,
      currentStreak: json['currentStreak'] ?? 0,
      totalSummariesRead: json['totalSummariesRead'] ?? 0,
      lastActivityDate: json['lastActivityDate'] != null
          ? DateTime.parse(json['lastActivityDate'])
          : null,
      achievements: List<String>.from(json['achievements'] ?? []),
      favoriteCategories: List<String>.from(json['favoriteCategories'] ?? []),
      preferences: UserPreferences.fromJson(json['preferences']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

enum SubscriptionStatus { trial, free, monthly, yearly }

class UserPreferences {
  final bool darkMode;
  final bool highContrastMode;
  final double fontSize;
  final double audioSpeed;
  final bool voiceNavigation;
  final bool notificationsEnabled;
  final bool autoPlayNext;

  const UserPreferences({
    this.darkMode = false,
    this.highContrastMode = false,
    this.fontSize = 16.0,
    this.audioSpeed = 1.0,
    this.voiceNavigation = false,
    this.notificationsEnabled = true,
    this.autoPlayNext = false,
  });

  UserPreferences copyWith({
    bool? darkMode,
    bool? highContrastMode,
    double? fontSize,
    double? audioSpeed,
    bool? voiceNavigation,
    bool? notificationsEnabled,
    bool? autoPlayNext,
  }) {
    return UserPreferences(
      darkMode: darkMode ?? this.darkMode,
      highContrastMode: highContrastMode ?? this.highContrastMode,
      fontSize: fontSize ?? this.fontSize,
      audioSpeed: audioSpeed ?? this.audioSpeed,
      voiceNavigation: voiceNavigation ?? this.voiceNavigation,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      autoPlayNext: autoPlayNext ?? this.autoPlayNext,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'darkMode': darkMode,
      'highContrastMode': highContrastMode,
      'fontSize': fontSize,
      'audioSpeed': audioSpeed,
      'voiceNavigation': voiceNavigation,
      'notificationsEnabled': notificationsEnabled,
      'autoPlayNext': autoPlayNext,
    };
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      darkMode: json['darkMode'] ?? false,
      highContrastMode: json['highContrastMode'] ?? false,
      fontSize: json['fontSize']?.toDouble() ?? 16.0,
      audioSpeed: json['audioSpeed']?.toDouble() ?? 1.0,
      voiceNavigation: json['voiceNavigation'] ?? false,
      notificationsEnabled: json['notificationsEnabled'] ?? true,
      autoPlayNext: json['autoPlayNext'] ?? false,
    );
  }
}