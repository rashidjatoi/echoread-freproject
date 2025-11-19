import 'package:flutter/material.dart';
import 'package:echoread/models/achievement.dart';
import 'package:echoread/supabase/echoread_service.dart';
import 'package:echoread/providers/auth_provider.dart';

class AchievementsProvider extends ChangeNotifier {
  List<Achievement> _allAchievements = [];
  List<Achievement> _userAchievements = [];
  bool _isLoading = false;
  String? _error;

  List<Achievement> get allAchievements => _allAchievements;
  List<Achievement> get userAchievements => _userAchievements;
  List<Achievement> get lockedAchievements => _allAchievements
      .where((achievement) => !_userAchievements.any((unlocked) => unlocked.id == achievement.id))
      .toList();
  
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get totalUnlocked => _userAchievements.length;
  int get totalAchievements => _allAchievements.length;

  /// Load all achievements
  Future<void> loadAllAchievements() async {
    try {
      _setLoading(true);
      _clearError();

      _allAchievements = await EchoreadService.getAchievements();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Load user's unlocked achievements
  Future<void> loadUserAchievements(AuthProvider authProvider) async {
    if (!authProvider.isAuthenticated) return;

    try {
      _setLoading(true);
      _clearError();

      final userId = authProvider.supabaseUser!.id;
      _userAchievements = await EchoreadService.getUserAchievements(userId);
      
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Check and unlock achievements based on user progress
  Future<List<Achievement>> checkAndUnlockAchievements({
    required AuthProvider authProvider,
    required int summariesRead,
    required int currentStreak,
    bool? firstAudio,
    int? categoriesExplored,
  }) async {
    if (!authProvider.isAuthenticated || _allAchievements.isEmpty) {
      return [];
    }

    final userId = authProvider.supabaseUser!.id;
    final List<Achievement> newlyUnlocked = [];

    try {
      for (final achievement in _allAchievements) {
        // Skip if already unlocked
        if (_userAchievements.any((unlocked) => unlocked.id == achievement.id)) {
          continue;
        }

        bool shouldUnlock = false;

        switch (achievement.type) {
          case AchievementType.summariesRead:
            shouldUnlock = summariesRead >= achievement.targetValue;
            break;
          case AchievementType.streak:
            shouldUnlock = currentStreak >= achievement.targetValue;
            break;
          case AchievementType.firstAudio:
            shouldUnlock = firstAudio == true;
            break;
          case AchievementType.categoryExplorer:
            shouldUnlock = (categoriesExplored ?? 0) >= achievement.targetValue;
            break;
          case AchievementType.earlyBird:
            // Check if current time is early morning (6-9 AM)
            final now = DateTime.now();
            shouldUnlock = now.hour >= 6 && now.hour < 9;
            break;
          case AchievementType.nightOwl:
            // Check if current time is late night (10 PM - 2 AM)
            final now = DateTime.now();
            shouldUnlock = now.hour >= 22 || now.hour < 2;
            break;
        }

        if (shouldUnlock) {
          await EchoreadService.unlockAchievement(userId, achievement.id);
          final unlockedAchievement = achievement.copyWith(
            isUnlocked: true,
            unlockedAt: DateTime.now(),
          );
          _userAchievements.add(unlockedAchievement);
          newlyUnlocked.add(unlockedAchievement);
        }
      }

      if (newlyUnlocked.isNotEmpty) {
        notifyListeners();
      }

      return newlyUnlocked;
    } catch (e) {
      debugPrint('Error checking achievements: $e');
      return [];
    }
  }

  /// Get achievement progress percentage for a specific achievement
  double getAchievementProgress(Achievement achievement, {
    required int summariesRead,
    required int currentStreak,
    int? categoriesExplored,
  }) {
    if (achievement.isUnlocked) return 1.0;

    switch (achievement.type) {
      case AchievementType.summariesRead:
        return (summariesRead / achievement.targetValue).clamp(0.0, 1.0);
      case AchievementType.streak:
        return (currentStreak / achievement.targetValue).clamp(0.0, 1.0);
      case AchievementType.categoryExplorer:
        return ((categoriesExplored ?? 0) / achievement.targetValue).clamp(0.0, 1.0);
      case AchievementType.firstAudio:
      case AchievementType.earlyBird:
      case AchievementType.nightOwl:
        return 0.0; // These are binary achievements
    }
  }

  /// Get the next achievement to unlock for motivation
  Achievement? getNextAchievement({
    required int summariesRead,
    required int currentStreak,
    int? categoriesExplored,
  }) {
    final lockedSummariesAchievements = lockedAchievements
        .where((a) => a.type == AchievementType.summariesRead)
        .toList()
      ..sort((a, b) => a.targetValue.compareTo(b.targetValue));

    final lockedStreakAchievements = lockedAchievements
        .where((a) => a.type == AchievementType.streak)
        .toList()
      ..sort((a, b) => a.targetValue.compareTo(b.targetValue));

    // Find the next summaries achievement
    final nextSummariesAchievement = lockedSummariesAchievements.firstWhere(
      (a) => a.targetValue > summariesRead,
      orElse: () => lockedSummariesAchievements.isNotEmpty ? lockedSummariesAchievements.first : throw StateError('No achievement found'),
    );

    // Find the next streak achievement
    final nextStreakAchievement = lockedStreakAchievements.firstWhere(
      (a) => a.targetValue > currentStreak,
      orElse: () => lockedStreakAchievements.isNotEmpty ? lockedStreakAchievements.first : throw StateError('No achievement found'),
    );

    // Return the achievement that's closest to being unlocked
    if (lockedSummariesAchievements.isNotEmpty && lockedStreakAchievements.isNotEmpty) {
      final summariesProgress = summariesRead / nextSummariesAchievement.targetValue;
      final streakProgress = currentStreak / nextStreakAchievement.targetValue;
      
      return summariesProgress > streakProgress ? nextSummariesAchievement : nextStreakAchievement;
    } else if (lockedSummariesAchievements.isNotEmpty) {
      return nextSummariesAchievement;
    } else if (lockedStreakAchievements.isNotEmpty) {
      return nextStreakAchievement;
    }

    return null;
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