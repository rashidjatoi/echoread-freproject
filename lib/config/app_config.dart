class AppConfig {
  // Ganti dengan URL produk/subscription Google Play Anda.
  // Contoh format: https://play.google.com/store/account/subscriptions?sku=your_sku&package=com.your.app
  static const String playStoreSubscriptionUrl = 'https://play.google.com/store/account/subscriptions';

  // Development helper: force tampilkan onboarding saat aplikasi dijalankan.
  // Set ke false untuk perilaku normal (hanya tampil jika belum pernah dilihat).
  static const bool forceShowOnboardingForTesting = true;

  // Important: keep onboarding images consistent across devices and previews.
  // If false (default), onboarding images are fixed to bundled assets only
  // and cannot be overridden per-device using local storage.
  static const bool allowOnboardingLocalImageOverride = false;

  // Onboarding compare card images (120x120).
  // Use the exact filenames you uploaded in the Assets panel so
  // the images render consistently across Web/Android/iOS.
  // User-provided assets:
  //  - assets/images/membaca_tradisional.png
  //  - assets/images/dengan_echoread.png
  // Use exact paths as shown in the Assets panel (case‑sensitive on Web)
  static const String onboardingTraditionalImage = 'assets/images/membaca_tradisional.png';
  static const String onboardingEchoreadImage = 'assets/images/dengan_echoread.png';

  // Optional: customer review avatar image. Upload your image in Assets panel
  // as ROni.png in the Assets panel (or change the path here to match).
  // If the asset is not present, the UI will show a placeholder avatar.
  // Note: The ROni.png file currently lives under assets/images/, so we
  // reference that exact path here to avoid a 404 on Web/case‑sensitive FS.
  static const String reviewRoniAvatar = 'assets/images/ROni.png';

  // Affiliate links per book (by summary id)
  // How to use:
  // 1) Find the book id (e.g., open a book; ids are defined in DataService.getSampleSummaries)
  // 2) Add an entry here: '<id>': 'https://your-affiliate-link.example.com'
  // 3) The "Get the full book" button will open this link
  // Note: Leave empty or remove the entry if you don't want to show a link yet.
  static const Map<String, String> affiliateLinksByBookId = {
    // Examples:
    // '1': 'https://tokopedia.com/your-affiliate?book=thinking-fast-and-slow',
    // '2': 'https://shopee.co.id/your-affiliate?book=atomic-habits',
    // '3': 'https://gramedia.com/your-affiliate?book=7-habits',
  };

  // Canonical category set used across the entire app (UI + Admin)
  static const List<String> canonicalCategories = [
    'Uang dan Investasi',
    'Produktivitas',
    'Karir dan Bisnis',
    'Kesehatan Mental & Fisik',
    'Pengembangan Diri',
    'Spiritualitas',
    'Parenting',
    'Biografi dan Sejarah',
  ];

  // RevenueCat configuration
  // Provide your public SDK keys via dart-define when building or running:
  //   --dart-define=REVENUECAT_ANDROID_KEY=public_sdk_key_android
  //   --dart-define=REVENUECAT_IOS_KEY=public_sdk_key_ios
  // The values are resolved at runtime; leave empty in code.
  static const String revenuecatAndroidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
  static const String revenuecatiOSKey = String.fromEnvironment('REVENUECAT_IOS_KEY');

  // The entitlement identifier you configured in RevenueCat (e.g., "premium")
  static const String revenuecatEntitlementId = 'premium';
  // Offering identifier to load (keep 'default' unless you use multiple offerings)
  static const String revenuecatOfferingId = 'default';
}
