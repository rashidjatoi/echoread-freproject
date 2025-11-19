class Achievement {
  final String id;
  final String title;
  final String description;
  final String iconPath;
  final AchievementType type;
  final int targetValue;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconPath,
    required this.type,
    required this.targetValue,
    this.isUnlocked = false,
    this.unlockedAt,
  });

  Achievement copyWith({
    String? id,
    String? title,
    String? description,
    String? iconPath,
    AchievementType? type,
    int? targetValue,
    bool? isUnlocked,
    DateTime? unlockedAt,
  }) {
    return Achievement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      iconPath: iconPath ?? this.iconPath,
      type: type ?? this.type,
      targetValue: targetValue ?? this.targetValue,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'iconPath': iconPath,
      'type': type.toString(),
      'targetValue': targetValue,
      'isUnlocked': isUnlocked,
      'unlockedAt': unlockedAt?.toIso8601String(),
    };
  }

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      iconPath: json['iconPath'],
      type: AchievementType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => AchievementType.summariesRead,
      ),
      targetValue: json['targetValue'],
      isUnlocked: json['isUnlocked'] ?? false,
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.parse(json['unlockedAt'])
          : null,
    );
  }
}

enum AchievementType {
  summariesRead,
  streak,
  firstAudio,
  categoryExplorer,
  earlyBird,
  nightOwl,
}

class Quote {
  final String id;
  final String text;
  final String author;
  final String? bookTitle; // Made optional
  final String? imageUrl; // Made optional

  Quote({
    required this.id,
    required this.text,
    required this.author,
    this.bookTitle, // Optional
    this.imageUrl, // Optional
  });

  // JSON used locally within app (camelCase)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'author': author,
      'bookTitle': bookTitle,
      'imageUrl': imageUrl,
    };
  }

  // JSON used by Supabase (snake_case)
  Map<String, dynamic> toDbJson() {
    return {
      'id': id,
      'text': text,
      'author': author,
      'book_title': bookTitle?.trim().isEmpty == true ? null : bookTitle,
      'image_url': imageUrl?.isEmpty == true ? null : imageUrl,
    };
  }

  // Backward-compatible factory that accepts both camelCase and snake_case
  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      id: json['id'] ?? json['id']?.toString() ?? '',
      text: json['text'] ?? '',
      author: json['author'] ?? '',
      bookTitle: json['bookTitle'] ?? json['book_title'],
      imageUrl: json['imageUrl'] ?? json['image_url'],
    );
  }

  // Explicit factory for DB rows
  factory Quote.fromDb(Map<String, dynamic> json) {
    return Quote(
      id: json['id'] ?? '',
      text: json['text'] ?? '',
      author: json['author'] ?? '',
      bookTitle: json['book_title'],
      imageUrl: json['image_url'],
    );
  }
}