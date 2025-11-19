class Keypoint {
  final String id;
  final String title;
  final String content;
  final String summary;
  final List<String> examples;
  final String? imageUrl;
  final int readingTimeMinutes;
  final int orderIndex;

  Keypoint({
    required this.id,
    required this.title,
    required this.content,
    required this.summary,
    this.examples = const [],
    this.imageUrl,
    required this.readingTimeMinutes,
    required this.orderIndex,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'summary': summary,
      'examples': examples,
      'imageUrl': imageUrl,
      'readingTimeMinutes': readingTimeMinutes,
      'orderIndex': orderIndex,
    };
  }

  // Database-specific JSON for Supabase insertion - use camelCase
  Map<String, dynamic> toDatabaseJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'summary': summary,
      'examples': examples,
      'imageUrl': imageUrl,
      'readingTimeMinutes': readingTimeMinutes,
      'orderIndex': orderIndex,
    };
  }

  factory Keypoint.fromJson(Map<String, dynamic> json) {
    return Keypoint(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      summary: json['summary'],
      examples: List<String>.from(json['examples'] ?? []),
      imageUrl: json['imageUrl'],
      readingTimeMinutes: json['readingTimeMinutes'],
      orderIndex: json['orderIndex'] ?? 0,
    );
  }
}