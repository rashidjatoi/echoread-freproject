import 'package:flutter/material.dart';

/// Utility to match a book's raw category (which may be English or custom)
/// to the app's canonical Indonesian categories used in onboarding and UI.
///
/// Keep this single source of truth in sync with:
/// - AppConfig.canonicalCategories
/// - Any admin/import pipelines that assign categories to books
bool matchesCanonicalCategory(String bookCategory, String targetCanonicalCategory) {
  final bookCatLower = bookCategory.toLowerCase().trim();
  final targetCatLower = targetCanonicalCategory.toLowerCase().trim();

  // Direct match
  if (bookCatLower == targetCatLower) return true;

  switch (targetCatLower) {
    case 'uang dan investasi':
      return bookCatLower == 'finance' ||
          bookCatLower == 'financial' ||
          bookCatLower == 'money' ||
          bookCatLower == 'investment' ||
          bookCatLower == 'investasi' ||
          bookCatLower == 'uang';
    case 'produktivitas':
      return bookCatLower == 'self-help' ||
          bookCatLower == 'productivity' ||
          bookCatLower == 'efficiency' ||
          bookCatLower == 'work' ||
          bookCatLower == 'time management' ||
          bookCatLower == 'produktifitas';
    case 'karir dan bisnis':
      return bookCatLower == 'business' ||
          bookCatLower == 'leadership' ||
          bookCatLower == 'strategy' ||
          bookCatLower == 'career' ||
          bookCatLower == 'management' ||
          bookCatLower == 'entrepreneurship' ||
          bookCatLower == 'bisnis' ||
          bookCatLower == 'karir';
    case 'kesehatan mental & fisik':
      return bookCatLower == 'psychology' ||
          bookCatLower == 'health' ||
          bookCatLower == 'wellness' ||
          bookCatLower == 'mental health' ||
          bookCatLower == 'fitness' ||
          bookCatLower == 'kesehatan' ||
          bookCatLower == 'psikologi';
    case 'pengembangan diri':
      return bookCatLower == 'self-improvement' ||
          bookCatLower == 'personal development' ||
          bookCatLower == 'motivation' ||
          bookCatLower == 'self development' ||
          bookCatLower == 'pengembangan diri';
    case 'spiritualitas':
      return bookCatLower == 'philosophy' ||
          bookCatLower == 'spirituality' ||
          bookCatLower == 'religion' ||
          bookCatLower == 'mindfulness' ||
          bookCatLower == 'filsafat' ||
          bookCatLower == 'agama';
    case 'parenting':
      return bookCatLower == 'parenting' ||
          bookCatLower == 'family' ||
          bookCatLower == 'children' ||
          bookCatLower == 'education' ||
          bookCatLower == 'keluarga';
    case 'biografi dan sejarah':
      return bookCatLower == 'history' ||
          bookCatLower == 'biography' ||
          bookCatLower == 'memoir' ||
          bookCatLower == 'historical' ||
          bookCatLower == 'sejarah' ||
          bookCatLower == 'biografi';
    default:
      return false;
  }
}
