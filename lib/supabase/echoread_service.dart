import 'package:echoread/models/book_summary.dart';
import 'package:echoread/models/user.dart';
import 'package:echoread/models/achievement.dart';
import 'package:echoread/supabase/supabase_config.dart';
import 'package:echoread/services/book_content_service.dart';

/// Echoread-specific database service
class EchoreadService {

  /// Test database schema and show missing columns
  static Future<Map<String, dynamic>> testDatabaseSchema() async {
    try {
      print('🔍 Testing database schema...');
      
      // Try to fetch a book with fields that may be missing in some schemas
      final result = await SupabaseConfig.client
          .from('book_summaries')
          .select('id, title, audioUrl, audioDurationMinutes, affiliateLink, isBestSellerIndonesia, isBestSellerAmazon')
          .limit(1);
      
      return {
        'status': 'success',
        'message': 'All tested columns exist and are accessible',
        'columns_tested': ['audioUrl', 'audioDurationMinutes', 'affiliateLink', 'isBestSellerIndonesia', 'isBestSellerAmazon'],
      };
    } catch (e) {
      String errorMsg = e.toString().toLowerCase();
      List<String> missingColumns = [];
      
      if (errorMsg.contains('audiourl') || errorMsg.contains('audio_url')) {
        missingColumns.add('audioUrl');
      }
      if (errorMsg.contains('audiodurationminutes') || errorMsg.contains('audio_duration_minutes')) {
        missingColumns.add('audioDurationMinutes');
      }
      if (errorMsg.contains('affiliatelink') || errorMsg.contains('affiliate_link')) {
        missingColumns.add('affiliateLink');
      }
      if (errorMsg.contains('isbestsellerindonesia') || errorMsg.contains('is_bestseller_indonesia') || errorMsg.contains('is_best_seller_indonesia')) {
        missingColumns.add('isBestSellerIndonesia');
      }
      if (errorMsg.contains('isbestselleramazon') || errorMsg.contains('is_bestseller_amazon') || errorMsg.contains('is_best_seller_amazon')) {
        missingColumns.add('isBestSellerAmazon');
      }
      
      return {
        'status': 'error',
        'message': 'Database schema missing columns',
        'error': e.toString(),
        'missing_columns': missingColumns,
        'sql_fix': missingColumns.isNotEmpty ? '''
-- Add missing columns to book_summaries table
-- Run this in Supabase panel → Open Project → SQL Editor

ALTER TABLE book_summaries 
  ${missingColumns.contains('audioUrl') ? 'ADD COLUMN IF NOT EXISTS "audioUrl" TEXT,' : ''}
  ${missingColumns.contains('audioDurationMinutes') ? 'ADD COLUMN IF NOT EXISTS "audioDurationMinutes" INTEGER DEFAULT 0,' : ''}
  ${missingColumns.contains('affiliateLink') ? 'ADD COLUMN IF NOT EXISTS "affiliateLink" TEXT,' : ''}
  ${missingColumns.contains('isBestSellerIndonesia') ? 'ADD COLUMN IF NOT EXISTS "isBestSellerIndonesia" BOOLEAN DEFAULT FALSE,' : ''}
  ${missingColumns.contains('isBestSellerAmazon') ? 'ADD COLUMN IF NOT EXISTS "isBestSellerAmazon" BOOLEAN DEFAULT FALSE,' : ''}
  ADD COLUMN IF NOT EXISTS dummy_column_for_trailing_comma TEXT; -- will be dropped below

-- Clean up helper column used to avoid trailing comma syntax issues
ALTER TABLE book_summaries DROP COLUMN IF EXISTS dummy_column_for_trailing_comma;
        ''' : 'No missing columns detected',
      };
    }
  }
  /// Get all book summaries with optional filtering
  static Future<List<BookSummary>> getBookSummaries({
    String? category,
    int? limit,
    String? orderBy,
    bool ascending = false,
  }) async {
    try {
      dynamic query = SupabaseConfig.client.from('book_summaries').select();

      if (category != null) {
        query = query.eq('category', category);
      }

      if (orderBy != null) {
        query = query.order(orderBy, ascending: ascending);
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final List<dynamic> data = await query;
      return data.map((json) => BookSummary.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch book summaries: $e');
    }
  }

  /// Get trending books in Indonesia
  static Future<List<BookSummary>> getTrendingBooksIndonesia({int limit = 10}) async {
    try {
      print('🔍 Fetching Indonesian bestsellers...');
      // Filter by the exact column name created in the database
      final List<dynamic> data = await SupabaseConfig.client
          .from('book_summaries')
          .select()
          .eq('isBestSellerIndonesia', true)
          .order('rating', ascending: false)
          .limit(limit);

      print('📚 Found ${data.length} Indonesian bestsellers');
      for (var book in data) {
        print('   - ${book['title']} (isBestSellerIndonesia: ${book['isBestSellerIndonesia']})');
      }

      return data.map((json) => BookSummary.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error fetching Indonesian bestsellers: $e');
      throw Exception('Failed to fetch trending books Indonesia: $e');
    }
  }

  /// Get Amazon bestselling books
  static Future<List<BookSummary>> getAmazonBestsellers({int limit = 10}) async {
    try {
      print('🔍 Fetching Amazon bestsellers...');
      // Filter by the exact column name created in the database
      final List<dynamic> data = await SupabaseConfig.client
          .from('book_summaries')
          .select()
          .eq('isBestSellerAmazon', true)
          .order('rating', ascending: false)
          .limit(limit);

      print('📚 Found ${data.length} Amazon bestsellers');
      for (var book in data) {
        print('   - ${book['title']} (isBestSellerAmazon: ${book['isBestSellerAmazon']})');
      }

      return data.map((json) => BookSummary.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error fetching Amazon bestsellers: $e');
      throw Exception('Failed to fetch Amazon bestsellers: $e');
    }
  }

  /// Get newest books ordered by upload date
  static Future<List<BookSummary>> getNewestBooks({int limit = 10}) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('book_summaries')
          .select()
          .order('created_at', ascending: false)
          .limit(limit);

      return data.map((json) => BookSummary.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch newest books: $e');
    }
  }

  /// Get book summary by ID with user-specific data
  static Future<BookSummary?> getBookSummaryById(String bookId, String? userId) async {
    try {
      final bookData = await SupabaseConfig.client
          .from('book_summaries')
          .select()
          .eq('id', bookId)
          .maybeSingle();

      if (bookData == null) return null;

      BookSummary book = BookSummary.fromJson(bookData);

      // Load keypoints for this book
      try {
        final keypoints = await BookContentService.getKeypoints(bookId);
        book = book.copyWith(keypoints: keypoints);
        print('Loaded ${keypoints.length} keypoints for book: ${book.title}');
      } catch (e) {
        print('Warning: Could not fetch keypoints for book $bookId: $e');
        // Continue without keypoints
      }

      // Get user-specific data if user is authenticated and userId is valid UUID format
      if (userId != null && _isValidUuid(userId)) {
        try {
          final progressData = await SupabaseConfig.client
              .from('user_book_progress')
              .select()
              .eq('user_id', userId)
              .eq('book_id', bookId)
              .maybeSingle();

          if (progressData != null) {
            book = book.copyWith(
              isDownloaded: progressData['is_downloaded'] ?? false,
              isBookmarked: progressData['is_bookmarked'] ?? false,
            );
          }
        } catch (e) {
          print('Warning: Could not fetch user progress (invalid user ID): $e');
          // Continue without user-specific data
        }
      }

      return book;
    } catch (e) {
      throw Exception('Failed to fetch book summary: $e');
    }
  }

  static bool _isValidUuid(String value) {
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$'
    );
    return uuidRegex.hasMatch(value);
  }

  /// Search book summaries
  static Future<List<BookSummary>> searchBooks(String query, {int limit = 20}) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('book_summaries')
          .select()
          .or('title.ilike.%$query%,author.ilike.%$query%,description.ilike.%$query%')
          .order('rating', ascending: false)
          .limit(limit);

      return data.map((json) => BookSummary.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to search books: $e');
    }
  }

  /// Get user profile
  static Future<User?> getUserProfile(String userId) async {
    try {
      final data = await SupabaseConfig.client
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data == null) return null;
      return User.fromJson(data);
    } catch (e) {
      throw Exception('Failed to fetch user profile: $e');
    }
  }

  /// Update user profile
  static Future<User> updateUserProfile(String userId, Map<String, dynamic> updates) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('users')
          .update({
            ...updates,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId)
          .select();

      return User.fromJson(data.first);
    } catch (e) {
      throw Exception('Failed to update user profile: $e');
    }
  }

  /// Update user book progress
  static Future<void> updateBookProgress({
    required String userId,
    required String bookId,
    bool? isDownloaded,
    bool? isBookmarked,
    double? progressPercentage,
    int? audioPositionSeconds,
  }) async {
    try {
      final Map<String, dynamic> updates = {};
      if (isDownloaded != null) updates['is_downloaded'] = isDownloaded;
      if (isBookmarked != null) updates['is_bookmarked'] = isBookmarked;
      if (progressPercentage != null) updates['progress_percentage'] = progressPercentage;
      if (audioPositionSeconds != null) updates['audio_position_seconds'] = audioPositionSeconds;
      
      updates['last_read_at'] = DateTime.now().toIso8601String();
      updates['updated_at'] = DateTime.now().toIso8601String();

      await SupabaseConfig.client
          .from('user_book_progress')
          .upsert({
            'user_id': userId,
            'book_id': bookId,
            ...updates,
          });
    } catch (e) {
      throw Exception('Failed to update book progress: $e');
    }
  }

  /// Get user's bookmarked books
  static Future<List<BookSummary>> getBookmarkedBooks(String userId) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('book_summaries')
          .select('*, user_book_progress!inner(*)')
          .eq('user_book_progress.user_id', userId)
          .eq('user_book_progress.is_bookmarked', true)
          .order('user_book_progress.updated_at', ascending: false);

      return data.map((json) {
        final book = BookSummary.fromJson(json);
        return book.copyWith(isBookmarked: true);
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch bookmarked books: $e');
    }
  }

  /// Get user's downloaded books
  static Future<List<BookSummary>> getDownloadedBooks(String userId) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('book_summaries')
          .select('*, user_book_progress!inner(*)')
          .eq('user_book_progress.user_id', userId)
          .eq('user_book_progress.is_downloaded', true)
          .order('user_book_progress.updated_at', ascending: false);

      return data.map((json) {
        final book = BookSummary.fromJson(json);
        return book.copyWith(isDownloaded: true);
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch downloaded books: $e');
    }
  }

  /// Record reading session
  static Future<void> recordReadingSession({
    required String userId,
    required String bookId,
    required String sessionType, // 'text' or 'audio'
    required int durationSeconds,
    double? completedPercentage,
  }) async {
    try {
      await SupabaseConfig.client.from('reading_sessions').insert({
        'user_id': userId,
        'book_id': bookId,
        'session_type': sessionType,
        'duration_seconds': durationSeconds,
        'completed_percentage': completedPercentage ?? 0.0,
      });
    } catch (e) {
      throw Exception('Failed to record reading session: $e');
    }
  }

  /// Record user interaction
  static Future<void> recordUserInteraction({
    required String userId,
    required String bookId,
    required String interactionType, // 'view', 'bookmark', 'download', 'complete', 'rate'
    int? interactionValue,
  }) async {
    try {
      await SupabaseConfig.client.from('user_interactions').insert({
        'user_id': userId,
        'book_id': bookId,
        'interaction_type': interactionType,
        'interaction_value': interactionValue,
      });
    } catch (e) {
      throw Exception('Failed to record user interaction: $e');
    }
  }

  /// Get all achievements
  static Future<List<Achievement>> getAchievements() async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('achievements')
          .select()
          .order('target_value');

      return data.map((json) => Achievement.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch achievements: $e');
    }
  }

  /// Get user's unlocked achievements
  static Future<List<Achievement>> getUserAchievements(String userId) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('achievements')
          .select('*, user_achievements!inner(*)')
          .eq('user_achievements.user_id', userId)
          .order('user_achievements.unlocked_at', ascending: false);

      return data.map((json) {
        final achievement = Achievement.fromJson(json);
        final userAchievement = json['user_achievements'][0];
        return achievement.copyWith(
          isUnlocked: true,
          unlockedAt: DateTime.parse(userAchievement['unlocked_at']),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch user achievements: $e');
    }
  }

  /// Unlock achievement for user
  static Future<void> unlockAchievement(String userId, String achievementId) async {
    try {
      await SupabaseConfig.client.from('user_achievements').upsert({
        'user_id': userId,
        'achievement_id': achievementId,
      });
    } catch (e) {
      throw Exception('Failed to unlock achievement: $e');
    }
  }

  /// Get random quotes
  static Future<List<Quote>> getRandomQuotes({int limit = 7}) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('quotes')
          .select()
          .order('created_at', ascending: false)
          .limit(limit);

      return data.map((json) => Quote.fromDb(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch quotes: $e');
    }
  }

  /// Admin: Get all quotes
  static Future<List<Quote>> getQuotes({int limit = 100}) async {
    try {
      final List<dynamic> data = await SupabaseConfig.client
          .from('quotes')
          .select()
          .order('created_at', ascending: false)
          .limit(limit);
      return data.map((json) => Quote.fromDb(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch quotes list: $e');
    }
  }

  /// Admin: Create a quote
  static Future<Quote> createQuote({
    required String text,
    required String author,
    String? bookTitle, // Made optional
    String? imageUrl, // Made optional
    String? bookId,
  }) async {
    try {
      final List<dynamic> inserted = await SupabaseConfig.client
          .from('quotes')
          .insert({
            'text': text,
            'author': author,
            'book_title': (bookTitle == null || bookTitle.trim().isEmpty) ? null : bookTitle.trim(),
            'image_url': (imageUrl == null || imageUrl.trim().isEmpty) ? null : imageUrl.trim(),
            if (bookId != null && bookId.isNotEmpty) 'book_id': bookId,
          })
          .select();
      return Quote.fromDb(inserted.first);
    } catch (e) {
      throw Exception('Failed to create quote: $e');
    }
  }

  /// Admin: Update a quote
  static Future<Quote> updateQuote({
    required String id,
    required String text,
    required String author,
    String? bookTitle, // Made optional
    String? imageUrl, // Made optional
    String? bookId,
  }) async {
    try {
      final List<dynamic> updated = await SupabaseConfig.client
          .from('quotes')
          .update({
            'text': text,
            'author': author,
            'book_title': (bookTitle == null || bookTitle.trim().isEmpty) ? null : bookTitle.trim(),
            'image_url': (imageUrl == null || imageUrl.trim().isEmpty) ? null : imageUrl.trim(),
            if (bookId != null && bookId.isNotEmpty) 'book_id': bookId else 'book_id': null,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id)
          .select();
      return Quote.fromDb(updated.first);
    } catch (e) {
      throw Exception('Failed to update quote: $e');
    }
  }

  /// Admin: Delete a quote
  static Future<void> deleteQuote(String id) async {
    try {
      await SupabaseConfig.client.from('quotes').delete().eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete quote: $e');
    }
  }

  /// Get recommended books for user based on their history
  static Future<List<BookSummary>> getRecommendedBooks(String userId, {int limit = 10}) async {
    try {
      // Get user's favorite categories from interactions
      final categoryData = await SupabaseConfig.client
          .from('user_interactions')
          .select('book_summaries!inner(category)')
          .eq('user_id', userId)
          .eq('interaction_type', 'view');

      final Set<String> categories = <String>{};
      for (final interaction in categoryData) {
        categories.add(interaction['book_summaries']['category']);
      }

      if (categories.isEmpty) {
        // Return popular books if no history
        return getBookSummaries(orderBy: 'rating', ascending: false, limit: limit);
      }

      // Get books from favorite categories that user hasn't interacted with
      final List<dynamic> data = await SupabaseConfig.client
          .from('book_summaries')
          .select()
          .inFilter('category', categories.toList())
          .order('rating', ascending: false)
          .limit(limit * 2); // Get more to filter out

      final List<BookSummary> books = data.map((json) => BookSummary.fromJson(json)).toList();
      
      // Filter out books user has already interacted with
      final interactedBookIds = await SupabaseConfig.client
          .from('user_interactions')
          .select('book_id')
          .eq('user_id', userId);

      final Set<String> interactedIds = interactedBookIds
          .map((item) => item['book_id'] as String)
          .toSet();

      return books
          .where((book) => !interactedIds.contains(book.id))
          .take(limit)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch recommended books: $e');
    }
  }
}