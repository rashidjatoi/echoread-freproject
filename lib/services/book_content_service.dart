import 'package:echoread/models/book_summary.dart';
import 'package:echoread/models/keypoint.dart';
import 'package:echoread/supabase/supabase_config.dart';

class BookContentService {
  /// Create a new book summary
  static Future<BookSummary> createBookSummary(BookSummary bookSummary) async {
    try {
      print('💾 Creating book summary: ${bookSummary.title}');
      
      // Check and refresh authentication
      final currentUser = SupabaseConfig.auth.currentUser;
      if (currentUser == null) {
        throw Exception('Authentication error. Please log in again.');
      }
      
      // Refresh the session to ensure token is valid
      final session = SupabaseConfig.auth.currentSession;
      if (session == null) {
        throw Exception('Session expired. Please log in again.');
      }
      
      // Refresh access token if needed
      if (session.isExpired) {
        print('🔄 Session expired, attempting to refresh...');
        try {
          await SupabaseConfig.auth.refreshSession();
        } catch (refreshError) {
          print('❌ Failed to refresh session: $refreshError');
          throw Exception('Session expired. Please log in again.');
        }
      }
      
      final data = await SupabaseConfig.client
          .from('book_summaries')
          .insert(bookSummary.toDatabaseJson())
          .select()
          .single();

      print('✅ Book summary created successfully');
      return BookSummary.fromJson(data);
    } catch (e) {
      print('❌ Create book summary error: $e');
      if (_isAuthError(e)) {
        throw Exception('Authentication error. Please log in again.');
      }
      throw Exception('Failed to create book summary: $e');
    }
  }

  /// Update existing book summary
  static Future<BookSummary> updateBookSummary(BookSummary bookSummary) async {
    try {
      print('💾 Updating book summary: ${bookSummary.title}');
      
      // Check and refresh authentication
      final currentUser = SupabaseConfig.auth.currentUser;
      if (currentUser == null) {
        throw Exception('Authentication error. Please log in again.');
      }
      
      // Refresh the session to ensure token is valid
      final session = SupabaseConfig.auth.currentSession;
      if (session == null) {
        throw Exception('Session expired. Please log in again.');
      }
      
      // Refresh access token if needed
      if (session.isExpired) {
        print('🔄 Session expired, attempting to refresh...');
        try {
          await SupabaseConfig.auth.refreshSession();
        } catch (refreshError) {
          print('❌ Failed to refresh session: $refreshError');
          throw Exception('Session expired. Please log in again.');
        }
      }
      
      final data = await SupabaseConfig.client
          .from('book_summaries')
          .update(bookSummary.toDatabaseJson())
          .eq('id', bookSummary.id)
          .select()
          .single();

      print('✅ Book summary updated successfully');
      return BookSummary.fromJson(data);
    } catch (e) {
      print('❌ Update book summary error: $e');
      if (_isAuthError(e)) {
        throw Exception('Authentication error. Please log in again.');
      }
      final lower = e.toString().toLowerCase();
      if (lower.contains('affiliatelink') || lower.contains('affiliate_link')) {
        throw Exception(
          'Database column “affiliateLink” is missing. Open the Admin page → top right “DB” button to copy the SQL fix, then open the Supabase panel in Dreamflow to apply it.'
        );
      }
      throw Exception('Failed to update book summary: $e');
    }
  }

  /// Create keypoints for a book
  static Future<List<Keypoint>> createKeypoints(String bookId, List<Keypoint> keypoints) async {
    try {
      print('🔑 Creating ${keypoints.length} keypoints for book: $bookId');
      
      // Check basic authentication
      final currentUser = SupabaseConfig.auth.currentUser;
      if (currentUser == null) {
        throw Exception('Authentication error. Please log in again.');
      }
      
      final keypointsData = keypoints.map((k) => {
        ...k.toDatabaseJson(),
        'book_id': bookId,
      }).toList();

      print('📤 Keypoints data being inserted:');
      for (int i = 0; i < keypointsData.length; i++) {
        print('   $i: ${keypointsData[i]['title']} (orderIndex: ${keypointsData[i]['orderIndex']})');
      }

      final data = await SupabaseConfig.client
          .from('keypoints')
          .insert(keypointsData)
          .select()
          .order('orderIndex', ascending: true);

      print('✅ Keypoints created successfully');
      final result = data.map((json) => Keypoint.fromJson(json)).toList();
      
      print('📥 Keypoints returned after creation:');
      for (int i = 0; i < result.length; i++) {
        print('   $i: ${result[i].title} (orderIndex: ${result[i].orderIndex})');
      }
      
      return result;
    } catch (e) {
      print('❌ Create keypoints error: $e');
      if (e.toString().contains('JWT') || e.toString().contains('unauthorized') || e.toString().contains('auth') || e.toString().contains('expired')) {
        throw Exception('Authentication error. Please log in again.');
      }
      throw Exception('Failed to create keypoints: $e');
    }
  }

  /// Update keypoints for a book
  static Future<List<Keypoint>> updateKeypoints(String bookId, List<Keypoint> keypoints) async {
    try {
      // Delete existing keypoints
      await SupabaseConfig.client
          .from('keypoints')
          .delete()
          .eq('book_id', bookId);

      // Insert new keypoints
      return await createKeypoints(bookId, keypoints);
    } catch (e) {
      throw Exception('Failed to update keypoints: $e');
    }
  }

  /// Get keypoints for a book
  static Future<List<Keypoint>> getKeypoints(String bookId) async {
    try {
      final data = await SupabaseConfig.client
          .from('keypoints')
          .select()
          .eq('book_id', bookId)
          .order('orderIndex', ascending: true);

      print('🔍 Raw keypoints data from DB: $data');
      final keypoints = data.map((json) => Keypoint.fromJson(json)).toList();
      print('📋 Loaded keypoints in order:');
      for (int i = 0; i < keypoints.length; i++) {
        print('   $i: ${keypoints[i].title} (orderIndex: ${keypoints[i].orderIndex})');
      }
      return keypoints;
    } catch (e) {
      print('❌ Error fetching keypoints: $e');
      throw Exception('Failed to fetch keypoints: $e');
    }
  }

  /// Delete book summary and all related data
  static Future<void> deleteBookSummary(String bookId) async {
    try {
      // Delete keypoints first
      await SupabaseConfig.client
          .from('keypoints')
          .delete()
          .eq('book_id', bookId);

      // Delete book summary
      await SupabaseConfig.client
          .from('book_summaries')
          .delete()
          .eq('id', bookId);
    } catch (e) {
      throw Exception('Failed to delete book summary: $e');
    }
  }

  /// Search book summaries
  static Future<List<BookSummary>> searchBooks(String query) async {
    try {
      final data = await SupabaseConfig.client
          .from('book_summaries')
          .select()
          .or('title.ilike.%$query%,author.ilike.%$query%,description.ilike.%$query%');

      return data.map((json) => BookSummary.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to search books: $e');
    }
  }

  static bool _isAuthError(Object e) {
    final msg = e.toString().toLowerCase();
    // Strict checks to avoid matching words like 'about_author'
    return msg.contains('jwt') ||
        msg.contains('unauthorized') ||
        msg.contains('invalid token') ||
        msg.contains('permission denied') ||
        msg.contains('forbidden') ||
        msg.contains('session expired') ||
        RegExp(r'\bauth(entication|orization)?\b').hasMatch(msg);
  }


}