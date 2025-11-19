import 'package:flutter/material.dart';
import 'package:echoread/models/user.dart';
import 'package:echoread/models/book_summary.dart';
import 'package:echoread/models/achievement.dart';
import 'package:echoread/services/data_service.dart';
import 'package:echoread/supabase/echoread_service.dart';

class AppProvider with ChangeNotifier {
  User? _currentUser;
  List<BookSummary> _summaries = [];
  List<Achievement> _achievements = [];
  List<Quote> _quotes = [];
  List<String> _bookmarkedIds = [];
  List<String> _downloadedIds = [];
  String _selectedCategory = 'All';
  bool _isLoading = false;
  String? _error;
  // Temporary onboarding preferences before account exists or is saved
  List<String>? _tempFavoriteCategories;

  // Getters
  User? get currentUser => _currentUser;
  List<BookSummary> get summaries => _summaries;
  List<Achievement> get achievements => _achievements;
  List<Quote> get quotes => _quotes;
  List<String> get bookmarkedIds => _bookmarkedIds;
  List<String> get downloadedIds => _downloadedIds;
  String get selectedCategory => _selectedCategory;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isUserLoggedIn => _currentUser != null;

  List<BookSummary> get bookmarkedSummaries {
    return _summaries.where((s) => _bookmarkedIds.contains(s.id)).toList();
  }

  List<BookSummary> get downloadedSummaries {
    return _summaries.where((s) => _downloadedIds.contains(s.id)).toList();
  }

  List<BookSummary> get filteredSummaries {
    if (_selectedCategory == 'All') return _summaries;
    return _summaries.where((s) => s.category == _selectedCategory).toList();
  }

  List<String> get categories {
    Set<String> cats = {'All'};
    cats.addAll(_summaries.map((s) => s.category));
    return cats.toList();
  }

  List<BookSummary> get recommendedSummaries {
    // Determine preference sources (user saved or temp from onboarding)
    final prefs = _currentUser?.favoriteCategories;
    final effectiveFavs = (prefs != null && prefs.isNotEmpty)
        ? prefs
        : (_tempFavoriteCategories ?? const []);

    if (effectiveFavs.isEmpty) {
      // No preferences yet: fall back to top rated
      return _summaries.take(5).toList();
    }

    // Recommendation based on preferences using canonical/legacy category matching
    List<BookSummary> recommended = [];
    for (String category in effectiveFavs) {
      recommended.addAll(
        _summaries.where((s) => _matchesCategory(s.category, category)).take(2),
      );
      if (recommended.length >= 10) break; // cap to avoid overfill
    }

    // Fill with popular summaries if not enough
    if (recommended.length < 5) {
      var popular = _summaries.where((s) => s.rating > 4.5).toList();
      for (var summary in popular) {
        if (!recommended.contains(summary) && recommended.length < 5) {
          recommended.add(summary);
        }
      }
    }

    return recommended;
  }

  Quote get todayQuote {
    if (_quotes.isEmpty) return _getDummyQuote();
    final now = DateTime.now();
    final index = now.day % _quotes.length;
    return _quotes[index];
  }

  Quote _getDummyQuote() {
    return Quote(
      id: 'default',
      text: 'Knowledge is power, but enthusiasm pulls the switch.',
      author: 'Ivern Ball',
      bookTitle: 'Motivation Mastery',
      imageUrl: '',
    );
  }

  // Initialize app data
  Future<void> initializeApp() async {
    _setLoading(true);
    try {
      await DataService.instance.init();
      
      // Load real data from Supabase
      await loadSummariesFromDatabase();
      _achievements = DataService.instance.getSampleAchievements();
      try {
        final fetched = await EchoreadService.getRandomQuotes(limit: 7);
        _quotes = fetched.isNotEmpty ? fetched : DataService.instance.getSampleQuotes();
      } catch (e) {
        print('Failed to fetch quotes: $e');
        _quotes = DataService.instance.getSampleQuotes();
      }
      
      // Load user data
      _currentUser = await DataService.instance.getUser();
      _bookmarkedIds = await DataService.instance.getBookmarkedIds();
      _downloadedIds = await DataService.instance.getDownloadedIds();
      
      _setError(null);
    } catch (e) {
      _setError('Failed to initialize app: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Load summaries from database
  Future<void> loadSummariesFromDatabase() async {
    try {
      _summaries = await EchoreadService.getBookSummaries();
      notifyListeners();
    } catch (e) {
      print('Failed to load summaries from database: $e');
      // Fallback to sample data if database fails
      _summaries = DataService.instance.getSampleSummaries();
    }
  }

  // Refresh summaries data
  Future<void> refreshSummaries() async {
    await loadSummariesFromDatabase();
  }

  // Refresh quotes data
  Future<void> refreshQuotes() async {
    try {
      final fetched = await EchoreadService.getRandomQuotes(limit: 7);
      _quotes = fetched.isNotEmpty ? fetched : DataService.instance.getSampleQuotes();
      notifyListeners();
    } catch (e) {
      print('Failed to refresh quotes: $e');
      _quotes = DataService.instance.getSampleQuotes();
      notifyListeners();
    }
  }

  // User authentication (mock)
  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    try {
      // Simulate API call
      await Future.delayed(const Duration(seconds: 1));
      
      _currentUser = User(
        id: 'user123',
        email: email,
        displayName: email.split('@').first,
        subscriptionStatus: SubscriptionStatus.trial,
        trialEndDate: DateTime.now().add(const Duration(days: 3)),
        preferences: const UserPreferences(),
        createdAt: DateTime.now(),
      );
      
      await DataService.instance.saveUser(_currentUser!);
      _setError(null);
    } catch (e) {
      _setError('Failed to sign in: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signUp(String email, String password, String displayName) async {
    _setLoading(true);
    try {
      // Simulate API call
      await Future.delayed(const Duration(seconds: 1));
      
      _currentUser = User(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        email: email,
        displayName: displayName,
        subscriptionStatus: SubscriptionStatus.trial,
        trialEndDate: DateTime.now().add(const Duration(days: 3)),
        preferences: const UserPreferences(),
        createdAt: DateTime.now(),
      );
      
      await DataService.instance.saveUser(_currentUser!);
      _setError(null);
    } catch (e) {
      _setError('Failed to sign up: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await DataService.instance.clearUser();
    _currentUser = null;
    notifyListeners();
  }

  // Update current user (e.g., after subscription changes)
  void updateUser(User user) {
    _currentUser = user;
    // Persist to local storage
    DataService.instance.saveUser(user);
    notifyListeners();
  }

  // Bookmark management
  Future<void> toggleBookmark(String summaryId) async {
    await DataService.instance.toggleBookmark(summaryId);
    _bookmarkedIds = await DataService.instance.getBookmarkedIds();
    notifyListeners();
  }

  bool isBookmarked(String summaryId) {
    return _bookmarkedIds.contains(summaryId);
  }

  // Download management
  Future<void> toggleDownload(String summaryId) async {
    if (_downloadedIds.contains(summaryId)) {
      await DataService.instance.removeDownloaded(summaryId);
    } else {
      await DataService.instance.addDownloaded(summaryId);
    }
    _downloadedIds = await DataService.instance.getDownloadedIds();
    notifyListeners();
  }

  bool isDownloaded(String summaryId) {
    return _downloadedIds.contains(summaryId);
  }

  // Category filter
  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  // User preferences
  Future<void> updateUserPreferences(UserPreferences preferences) async {
    if (_currentUser == null) return;
    
    _currentUser = _currentUser!.copyWith(preferences: preferences);
    await DataService.instance.saveUser(_currentUser!);
    notifyListeners();
  }

  // Achievement unlocking
  Future<void> checkAndUnlockAchievements() async {
    if (_currentUser == null) return;
    
    bool hasNewAchievements = false;
    List<Achievement> updatedAchievements = [];
    
    for (var achievement in _achievements) {
      if (achievement.isUnlocked) {
        updatedAchievements.add(achievement);
        continue;
      }
      
      bool shouldUnlock = false;
      switch (achievement.type) {
        case AchievementType.summariesRead:
          shouldUnlock = _currentUser!.totalSummariesRead >= achievement.targetValue;
          break;
        case AchievementType.streak:
          shouldUnlock = _currentUser!.currentStreak >= achievement.targetValue;
          break;
        case AchievementType.firstAudio:
          // This would be tracked when user plays first audio
          shouldUnlock = false;
          break;
        case AchievementType.categoryExplorer:
          shouldUnlock = _currentUser!.favoriteCategories.length >= achievement.targetValue;
          break;
        default:
          shouldUnlock = false;
      }
      
      if (shouldUnlock) {
        updatedAchievements.add(achievement.copyWith(
          isUnlocked: true,
          unlockedAt: DateTime.now(),
        ));
        hasNewAchievements = true;
      } else {
        updatedAchievements.add(achievement);
      }
    }
    
    if (hasNewAchievements) {
      _achievements = updatedAchievements;
      notifyListeners();
    }
  }

  // Reading progress
  Future<void> markSummaryAsRead(String summaryId) async {
    if (_currentUser == null) return;
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastActivity = _currentUser!.lastActivityDate;
    final lastActivityDate = lastActivity != null 
        ? DateTime(lastActivity.year, lastActivity.month, lastActivity.day)
        : null;
    
    int newStreak = _currentUser!.currentStreak;
    
    // Update streak logic
    if (lastActivityDate == null) {
      // First time reading
      newStreak = 1;
    } else if (lastActivityDate == today) {
      // Already read today, keep current streak
      newStreak = _currentUser!.currentStreak;
    } else if (lastActivityDate == today.subtract(const Duration(days: 1))) {
      // Read yesterday, increment streak
      newStreak = _currentUser!.currentStreak + 1;
    } else {
      // Missed days, reset streak
      newStreak = 1;
    }
    
    _currentUser = _currentUser!.copyWith(
      totalSummariesRead: _currentUser!.totalSummariesRead + 1,
      currentStreak: newStreak,
      lastActivityDate: now,
    );
    
    await DataService.instance.saveUser(_currentUser!);
    await checkAndUnlockAchievements();
    notifyListeners();
  }

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Onboarding: allow setting favorite categories even before account exists
  void setTempFavoriteCategories(List<String> categories) {
    _tempFavoriteCategories = List.of(categories);
    // If we already have a user, persist to user profile too
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(favoriteCategories: _tempFavoriteCategories);
      DataService.instance.saveUser(_currentUser!);
    }
    notifyListeners();
  }

  // Update persisted favorite categories when user modifies them elsewhere
  void updateFavoriteCategories(List<String> categories) {
    if (_currentUser == null) {
      setTempFavoriteCategories(categories);
      return;
    }
    _currentUser = _currentUser!.copyWith(favoriteCategories: categories);
    DataService.instance.saveUser(_currentUser!);
    notifyListeners();
  }

  // Category matcher (shared semantics with CategoryDetailScreen)
  bool _matchesCategory(String bookCategory, String targetCanonicalCategory) {
    // Inline small proxy to shared util without introducing circular deps
    // To avoid importing UI-layer files, we replicate the logic tersely.
    final bookCatLower = bookCategory.toLowerCase().trim();
    final target = targetCanonicalCategory.toLowerCase().trim();
    if (bookCatLower == target) return true;
    switch (target) {
      case 'uang dan investasi':
        return ['finance', 'financial', 'money', 'investment', 'investasi', 'uang']
            .contains(bookCatLower);
      case 'produktivitas':
        return ['self-help', 'productivity', 'efficiency', 'work', 'time management', 'produktifitas']
            .contains(bookCatLower);
      case 'karir dan bisnis':
        return ['business', 'leadership', 'strategy', 'career', 'management', 'entrepreneurship', 'bisnis', 'karir']
            .contains(bookCatLower);
      case 'kesehatan mental & fisik':
        return ['psychology', 'health', 'wellness', 'mental health', 'fitness', 'kesehatan', 'psikologi']
            .contains(bookCatLower);
      case 'pengembangan diri':
        return ['self-improvement', 'personal development', 'motivation', 'self development', 'pengembangan diri']
            .contains(bookCatLower);
      case 'spiritualitas':
        return ['philosophy', 'spirituality', 'religion', 'mindfulness', 'filsafat', 'agama']
            .contains(bookCatLower);
      case 'parenting':
        return ['parenting', 'family', 'children', 'education', 'keluarga']
            .contains(bookCatLower);
      case 'biografi dan sejarah':
        return ['history', 'biography', 'memoir', 'historical', 'sejarah', 'biografi']
            .contains(bookCatLower);
      default:
        return false;
    }
  }

  BookSummary? getSummaryById(String id) {
    try {
      return _summaries.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<BookSummary?> getSummaryByIdAsync(String id) async {
    print('📖 getSummaryByIdAsync called with ID: $id');
    print('👤 Current user ID: ${_currentUser?.id}');
    
    // Always fetch fresh data from database to ensure keypoints are up-to-date
    print('🔍 Fetching fresh summary with keypoints from database...');
    try {
      final summary = await EchoreadService.getBookSummaryById(id, _currentUser?.id);
      if (summary != null) {
        print('✅ Successfully fetched summary from database: ${summary.title}');
        print('🔑 Loaded ${summary.keypoints.length} keypoints');
        print('📝 Summary has description: ${summary.description.isNotEmpty}');
        print('📋 WhatsInside count: ${summary.whatsInside.length}');
        print('🎓 YoullLearn count: ${summary.youllLearn.length}');
        print('👨‍💼 AboutAuthor: ${summary.aboutAuthor.isNotEmpty}');
        
        // Update local cache (remove old version if exists)
        _summaries.removeWhere((s) => s.id == id);
        _summaries.add(summary);
        notifyListeners();
        return summary;
      } else {
        print('❌ No summary found in database for ID: $id');
      }
    } catch (e, stackTrace) {
      print('❌ Exception in getSummaryByIdAsync: $e');
      print('📍 Stack trace: $stackTrace');
      // Re-throw the exception so the FutureBuilder can catch it
      rethrow;
    }
    
    // Only use local cache as fallback if database fetch completely fails
    final localSummary = getSummaryById(id);
    if (localSummary != null) {
      print('📱 Returning fallback local summary: ${localSummary.title}');
      return localSummary;
    }
    
    print('⚠️ No summary found locally or in database for ID: $id');
    return null;
  }

  // Search functionality
  List<BookSummary> searchSummaries(String query) {
    if (query.isEmpty) return _summaries;
    
    final lowerQuery = query.toLowerCase();
    return _summaries.where((summary) {
      return summary.title.toLowerCase().contains(lowerQuery) ||
             summary.author.toLowerCase().contains(lowerQuery) ||
             summary.category.toLowerCase().contains(lowerQuery);
    }).toList();
  }
}
