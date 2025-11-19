import 'keypoint.dart';

class BookSummary {
  final String id;
  final String title;
  final String author;
  final String aboutAuthor;
  final String category;
  final String coverImageUrl;
  final String textContent;
  final String? audioUrl;
  final int audioDurationMinutes;
  final int readingTimeMinutes;
  final double rating;
  final int totalReviews;
  final List<String> keyInsights;
  final List<String> whatsInside;
  final List<String> youllLearn;
  final List<Keypoint> keypoints;
  final String description;
  final DateTime publishedDate;
  final bool isPremium;
  final bool isDownloaded;
  final bool isBookmarked;
  // New flags for bestseller categories
  final bool isBestSellerIndonesia;
  final bool isBestSellerAmazon;
  // Optional affiliate link for "Get the full book" button
  final String? affiliateLink;

  BookSummary({
    required this.id,
    required this.title,
    required this.author,
    required this.aboutAuthor,
    required this.category,
    required this.coverImageUrl,
    required this.textContent,
    this.audioUrl,
    this.audioDurationMinutes = 0,
    required this.readingTimeMinutes,
    this.rating = 0.0,
    this.totalReviews = 0,
    this.keyInsights = const [],
    this.whatsInside = const [],
    this.youllLearn = const [],
    this.keypoints = const [],
    required this.description,
    required this.publishedDate,
    this.isPremium = false,
    this.isDownloaded = false,
    this.isBookmarked = false,
    this.isBestSellerIndonesia = false,
    this.isBestSellerAmazon = false,
    this.affiliateLink,
  });

  /// Returns a cache-busted cover image URL so updated covers load immediately.
  /// If the URL already has a version query (v=), it is returned as is.
  /// Otherwise we append a stable version derived from publishedDate.
  String get coverImageUrlVersioned {
    if (coverImageUrl.isEmpty) return coverImageUrl;
    if (coverImageUrl.contains('v=')) return coverImageUrl;
    final ver = publishedDate.millisecondsSinceEpoch;
    if (coverImageUrl.contains('?')) {
      return '$coverImageUrl&v=$ver';
    }
    return '$coverImageUrl?v=$ver';
  }

  BookSummary copyWith({
    String? id,
    String? title,
    String? author,
    String? aboutAuthor,
    String? category,
    String? coverImageUrl,
    String? textContent,
    String? audioUrl,
    int? audioDurationMinutes,
    int? readingTimeMinutes,
    double? rating,
    int? totalReviews,
    List<String>? keyInsights,
    List<String>? whatsInside,
    List<String>? youllLearn,
    List<Keypoint>? keypoints,
    String? description,
    DateTime? publishedDate,
    bool? isPremium,
    bool? isDownloaded,
    bool? isBookmarked,
    bool? isBestSellerIndonesia,
    bool? isBestSellerAmazon,
    String? affiliateLink,
  }) {
    return BookSummary(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      aboutAuthor: aboutAuthor ?? this.aboutAuthor,
      category: category ?? this.category,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      textContent: textContent ?? this.textContent,
      audioUrl: audioUrl ?? this.audioUrl,
      audioDurationMinutes: audioDurationMinutes ?? this.audioDurationMinutes,
      readingTimeMinutes: readingTimeMinutes ?? this.readingTimeMinutes,
      rating: rating ?? this.rating,
      totalReviews: totalReviews ?? this.totalReviews,
      keyInsights: keyInsights ?? this.keyInsights,
      whatsInside: whatsInside ?? this.whatsInside,
      youllLearn: youllLearn ?? this.youllLearn,
      keypoints: keypoints ?? this.keypoints,
      description: description ?? this.description,
      publishedDate: publishedDate ?? this.publishedDate,
      isPremium: isPremium ?? this.isPremium,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isBestSellerIndonesia: isBestSellerIndonesia ?? this.isBestSellerIndonesia,
      isBestSellerAmazon: isBestSellerAmazon ?? this.isBestSellerAmazon,
      affiliateLink: affiliateLink ?? this.affiliateLink,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'aboutAuthor': aboutAuthor,
      'category': category,
      'coverImageUrl': coverImageUrl,
      'textContent': textContent,
      'audioUrl': audioUrl,
      'audioDurationMinutes': audioDurationMinutes,
      'readingTimeMinutes': readingTimeMinutes,
      'rating': rating,
      'totalReviews': totalReviews,
      'keyInsights': keyInsights,
      'whatsInside': whatsInside,
      'youllLearn': youllLearn,
      'keypoints': keypoints.map((k) => k.toJson()).toList(),
      'description': description,
      'publishedDate': publishedDate.toIso8601String(),
      'isPremium': isPremium,
      'isDownloaded': isDownloaded,
      'isBookmarked': isBookmarked,
      'isBestSellerIndonesia': isBestSellerIndonesia,
      'isBestSellerAmazon': isBestSellerAmazon,
      'affiliateLink': affiliateLink,
    };
  }

  /// Convert to JSON for database operations (excludes client-side only fields)
  Map<String, dynamic> toDatabaseJson() {
    // Use camelCase keys to match current Supabase schema (case-sensitive columns created with quotes).
    // Excludes client-only fields (isDownloaded, isBookmarked).
    return {
      'id': id,
      'title': title,
      'author': author,
      'aboutAuthor': aboutAuthor,
      'category': category,
      'coverImageUrl': coverImageUrl,
      'textContent': textContent,
      'readingTimeMinutes': readingTimeMinutes,
      'rating': rating,
      'totalReviews': totalReviews,
      'keyInsights': keyInsights,
      'whatsInside': whatsInside,
      'youllLearn': youllLearn,
      'description': description,
      'publishedDate': publishedDate.toIso8601String(),
      'isPremium': isPremium,
      // Persist bestseller flags now that columns exist
      'isBestSellerIndonesia': isBestSellerIndonesia,
      'isBestSellerAmazon': isBestSellerAmazon,
      // Include audio fields
      'audioUrl': audioUrl,
      'audioDurationMinutes': audioDurationMinutes,
      // Include affiliate link if provided
      'affiliateLink': affiliateLink,
    };
  }

  factory BookSummary.fromJson(Map<String, dynamic> json) {
    // Helper to read bool from multiple possible keys
    bool _readBool(Map<String, dynamic> j, List<String> keys, {bool defaultValue = false}) {
      for (final k in keys) {
        if (j.containsKey(k) && j[k] != null) {
          final v = j[k];
          if (v is bool) return v;
          if (v is int) return v != 0;
          if (v is String) return v.toLowerCase() == 'true' || v == '1';
        }
      }
      return defaultValue;
    }

    return BookSummary(
      id: json['id'],
      title: json['title'],
      author: json['author'],
      aboutAuthor: json['aboutAuthor'] ?? json['about_author'] ?? '',
      category: json['category'],
      coverImageUrl: json['coverImageUrl'] ?? json['cover_image_url'] ?? '',
      textContent: json['textContent'] ?? json['text_content'] ?? '',
      audioUrl: json['audioUrl'] ?? json['audio_url'],
      audioDurationMinutes: json['audioDurationMinutes'] ?? json['audio_duration_minutes'] ?? 0,
      readingTimeMinutes: json['readingTimeMinutes'] ?? json['reading_time_minutes'] ?? 0,
      rating: (json['rating'] is int) ? (json['rating'] as int).toDouble() : (json['rating']?.toDouble() ?? 0.0),
      totalReviews: json['totalReviews'] ?? json['total_reviews'] ?? 0,
      keyInsights: List<String>.from(json['keyInsights'] ?? json['key_insights'] ?? []),
      whatsInside: List<String>.from(json['whatsInside'] ?? json['whats_inside'] ?? []),
      youllLearn: List<String>.from(json['youllLearn'] ?? json['you_ll_learn'] ?? json['youll_learn'] ?? []),
      keypoints: (json['keypoints'] as List<dynamic>?)?.map((k) => Keypoint.fromJson(k)).toList() ?? [],
      description: json['description'] ?? '',
      publishedDate: DateTime.tryParse(json['publishedDate'] ?? json['published_date'] ?? '') ?? DateTime.now(),
      isPremium: _readBool(json, ['isPremium', 'is_premium'], defaultValue: false),
      isDownloaded: _readBool(json, ['isDownloaded', 'is_downloaded'], defaultValue: false),
      isBookmarked: _readBool(json, ['isBookmarked', 'is_bookmarked'], defaultValue: false),
      isBestSellerIndonesia: _readBool(json, ['isBestSellerIndonesia', 'is_bestseller_indonesia', 'is_best_seller_indonesia'], defaultValue: false),
      isBestSellerAmazon: _readBool(json, ['isBestSellerAmazon', 'is_bestseller_amazon', 'is_best_seller_amazon'], defaultValue: false),
      affiliateLink: json['affiliateLink'] ?? json['affiliate_link'],
    );
  }
}