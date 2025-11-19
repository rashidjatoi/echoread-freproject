import 'package:flutter/material.dart';
import 'package:echoread/models/book_summary.dart';
import 'package:echoread/models/achievement.dart';
import 'package:echoread/supabase/echoread_service.dart';
import 'package:echoread/providers/auth_provider.dart';

class BooksProvider extends ChangeNotifier {
  List<BookSummary> _allBooks = [];
  List<BookSummary> _trendingIndonesia = [];
  List<BookSummary> _amazonBestsellers = [];
  List<BookSummary> _newestBooks = [];
  List<BookSummary> _bookmarkedBooks = [];
  List<BookSummary> _downloadedBooks = [];
  List<BookSummary> _recommendedBooks = [];
  List<BookSummary> _searchResults = [];
  List<Quote> _quotes = [];
  
  bool _isLoading = false;
  String? _error;

  List<BookSummary> get allBooks => _allBooks;
  List<BookSummary> get trendingIndonesia => _trendingIndonesia;
  List<BookSummary> get amazonBestsellers => _amazonBestsellers;
  List<BookSummary> get newestBooks => _newestBooks;
  List<BookSummary> get bookmarkedBooks => _bookmarkedBooks;
  List<BookSummary> get downloadedBooks => _downloadedBooks;
  List<BookSummary> get recommendedBooks => _recommendedBooks;
  List<BookSummary> get searchResults => _searchResults;
  List<Quote> get quotes => _quotes;
  
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load all book categories
  Future<void> loadAllBooks() async {
    try {
      _setLoading(true);
      _clearError();

      final results = await Future.wait([
        EchoreadService.getTrendingBooksIndonesia(),
        EchoreadService.getAmazonBestsellers(),
        EchoreadService.getNewestBooks(),
        EchoreadService.getBookSummaries(limit: 50),
        EchoreadService.getRandomQuotes(),
      ]);

      _trendingIndonesia = results[0] as List<BookSummary>;
      _amazonBestsellers = results[1] as List<BookSummary>;
      _newestBooks = results[2] as List<BookSummary>;
      _allBooks = results[3] as List<BookSummary>;
      _quotes = results[4] as List<Quote>;

      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Load user-specific books (bookmarked, downloaded, recommended)
  Future<void> loadUserBooks(AuthProvider authProvider) async {
    if (!authProvider.isAuthenticated) return;

    try {
      _setLoading(true);
      _clearError();

      final userId = authProvider.supabaseUser!.id;
      final results = await Future.wait([
        EchoreadService.getBookmarkedBooks(userId),
        EchoreadService.getDownloadedBooks(userId),
        EchoreadService.getRecommendedBooks(userId),
      ]);

      _bookmarkedBooks = results[0] as List<BookSummary>;
      _downloadedBooks = results[1] as List<BookSummary>;
      _recommendedBooks = results[2] as List<BookSummary>;

      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Search books
  Future<void> searchBooks(String query) async {
    try {
      _setLoading(true);
      _clearError();

      _searchResults = await EchoreadService.searchBooks(query);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Clear search results
  void clearSearch() {
    _searchResults = [];
    notifyListeners();
  }

  /// Get book by ID
  Future<BookSummary?> getBookById(String bookId, AuthProvider authProvider) async {
    try {
      final userId = authProvider.isAuthenticated ? authProvider.supabaseUser!.id : null;
      return await EchoreadService.getBookSummaryById(bookId, userId);
    } catch (e) {
      _setError(e.toString());
      return null;
    }
  }

  /// Toggle bookmark for a book
  Future<void> toggleBookmark(String bookId, AuthProvider authProvider) async {
    if (!authProvider.isAuthenticated) return;

    try {
      final userId = authProvider.supabaseUser!.id;
      
      // Find the book in various lists
      BookSummary? book;
      int? index;
      List<BookSummary>? targetList;

      // Check all lists for the book
      for (final list in [_allBooks, _trendingIndonesia, _amazonBestsellers, _newestBooks, _recommendedBooks]) {
        index = list.indexWhere((b) => b.id == bookId);
        if (index != -1) {
          book = list[index];
          targetList = list;
          break;
        }
      }

      if (book != null && targetList != null && index != null) {
        final newBookmarkState = !book.isBookmarked;
        
        // Update local state immediately for better UX
        targetList[index] = book.copyWith(isBookmarked: newBookmarkState);
        
        // Update bookmarked list
        if (newBookmarkState) {
          _bookmarkedBooks.add(targetList[index]);
        } else {
          _bookmarkedBooks.removeWhere((b) => b.id == bookId);
        }
        
        notifyListeners();

        // Update database
        await EchoreadService.updateBookProgress(
          userId: userId,
          bookId: bookId,
          isBookmarked: newBookmarkState,
        );

        // Record interaction
        await EchoreadService.recordUserInteraction(
          userId: userId,
          bookId: bookId,
          interactionType: 'bookmark',
          interactionValue: newBookmarkState ? 1 : 0,
        );
      }
    } catch (e) {
      _setError(e.toString());
      // Revert local changes on error
      await loadUserBooks(authProvider);
    }
  }

  /// Toggle download for a book
  Future<void> toggleDownload(String bookId, AuthProvider authProvider) async {
    if (!authProvider.isAuthenticated) return;

    try {
      final userId = authProvider.supabaseUser!.id;
      
      // Find the book in various lists
      BookSummary? book;
      int? index;
      List<BookSummary>? targetList;

      // Check all lists for the book
      for (final list in [_allBooks, _trendingIndonesia, _amazonBestsellers, _newestBooks, _recommendedBooks]) {
        index = list.indexWhere((b) => b.id == bookId);
        if (index != -1) {
          book = list[index];
          targetList = list;
          break;
        }
      }

      if (book != null && targetList != null && index != null) {
        final newDownloadState = !book.isDownloaded;
        
        // Update local state immediately for better UX
        targetList[index] = book.copyWith(isDownloaded: newDownloadState);
        
        // Update downloaded list
        if (newDownloadState) {
          _downloadedBooks.add(targetList[index]);
        } else {
          _downloadedBooks.removeWhere((b) => b.id == bookId);
        }
        
        notifyListeners();

        // Update database
        await EchoreadService.updateBookProgress(
          userId: userId,
          bookId: bookId,
          isDownloaded: newDownloadState,
        );

        // Record interaction
        await EchoreadService.recordUserInteraction(
          userId: userId,
          bookId: bookId,
          interactionType: 'download',
          interactionValue: newDownloadState ? 1 : 0,
        );
      }
    } catch (e) {
      _setError(e.toString());
      // Revert local changes on error
      await loadUserBooks(authProvider);
    }
  }

  /// Record book view interaction
  Future<void> recordBookView(String bookId, AuthProvider authProvider) async {
    if (!authProvider.isAuthenticated) return;

    try {
      final userId = authProvider.supabaseUser!.id;
      await EchoreadService.recordUserInteraction(
        userId: userId,
        bookId: bookId,
        interactionType: 'view',
      );
    } catch (e) {
      debugPrint('Error recording book view: $e');
    }
  }

  /// Record reading session
  Future<void> recordReadingSession({
    required String bookId,
    required String sessionType,
    required int durationSeconds,
    required AuthProvider authProvider,
    double? completedPercentage,
  }) async {
    if (!authProvider.isAuthenticated) return;

    try {
      final userId = authProvider.supabaseUser!.id;
      await EchoreadService.recordReadingSession(
        userId: userId,
        bookId: bookId,
        sessionType: sessionType,
        durationSeconds: durationSeconds,
        completedPercentage: completedPercentage,
      );
    } catch (e) {
      debugPrint('Error recording reading session: $e');
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }
}