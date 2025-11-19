import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:echoread/screens/auth/auth_screen.dart';
import 'package:echoread/screens/home/main_screen.dart';
import 'package:echoread/services/data_service.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/models/user.dart';
import 'package:echoread/config/app_config.dart';
import 'package:echoread/providers/billing_provider.dart';
import 'package:echoread/services/revenuecat_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isProgressing = false; // untuk halaman A (progress)
  // Hold selected topics from the "Apa yang ingin kamu pelajari" step
  List<String> _selectedTopics = const [];

  @override
  void initState() {
    super.initState();
    // Pastikan selalu mulai dari halaman pertama (index 0)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        _pageController.jumpToPage(0);
        setState(() => _currentPage = 0);
      } catch (_) {}
      // Debug log untuk verifikasi
      // ignore: avoid_print
      print('[Onboarding] init -> page=$_currentPage');
    });
  }

  Future<void> _markSeen() async {
    await DataService.instance.setOnboardingSeen(true);
  }

  Future<void> _goToAuth() async {
    await _markSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  // Start purchase using RevenueCat while keeping current paywall content unchanged
  Future<void> _startTrial(SubscriptionStatus selectedPlan) async {
    await _markSeen();
    final app = context.read<AppProvider>();
    final billing = context.read<BillingProvider>();
    if (!mounted) return;

    try {
      // In Dreamflow web preview or when RevenueCat isn't configured, skip real purchase
      // and avoid showing an error. This provides a clean preview experience.
      if (kIsWeb || !RevenueCatService.isAvailable) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pembelian hanya bisa diuji pada build Play Store. Di preview, tombol ini tidak menjalankan pembayaran.',
            ),
          ),
        );
      } else {
      // Attempt purchase of selected package; trials are configured in Play Console/RevenueCat
      final result = selectedPlan == SubscriptionStatus.yearly
          ? await billing.purchaseYearly(app)
          : await billing.purchaseMonthly(app);

      if (!mounted) return;
      if (result.cancelled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pembelian dibatalkan')),
        );
        return;
      }

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Langganan aktif. Nikmati akses premium!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal melakukan pembelian: ${result.message}')),
        );
      }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    }

    if (!mounted) return;
    // Persist selected topics to user profile if already available
    if (app.currentUser != null && _selectedTopics.isNotEmpty) {
      app.updateFavoriteCategories(_selectedTopics);
    }
    // Continue app flow as before: to Auth if no user yet, else to Main
    final hasUser = app.currentUser != null;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => hasUser ? const MainScreen() : const AuthScreen()),
    );
  }

  void _next() {
    if (_currentPage < 5) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const ClampingScrollPhysics(),
                onPageChanged: (i) {
                  setState(() => _currentPage = i);
                  // ignore: avoid_print
                  print('[Onboarding] onPageChanged -> page=$i');
                },
                children: [
                  _StepIntro(theme, onStart: () {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }),
                  _StepBooksPlan(onContinue: () {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }),
                  _StepCompareExact(onContinue: () {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }),
                  _StepTopicsExact(
                    onSelected: (topics) {
                      setState(() => _selectedTopics = topics);
                      // Make Home recommendations adapt immediately to user's choices
                      try {
                        // ignore: use_build_context_synchronously
                        context.read<AppProvider>().setTempFavoriteCategories(topics);
                      } catch (e) {
                        // ignore: avoid_print
                        print('[Onboarding] setTempFavoriteCategories error: $e');
                      }
                    },
                    onContinue: () {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    },
                  ),
                  _StepObjectiveExact(onContinue: () {
                    // Tampilkan progress "A" lalu auto ke halaman terakhir
                    setState(() => _isProgressing = true);
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => const _ProgressDialog(),
                    ).then((_) {});

                    Future<void>(() async {
                      // Simulasi 3 progress teks berurutan
                      await Future.delayed(const Duration(milliseconds: 900));
                       _ProgressBus.update('Menganalisis preferensi kamu…');
                      await Future.delayed(const Duration(milliseconds: 900));
                      _ProgressBus.update('Menyiapkan rekomendasi personal…');
                      await Future.delayed(const Duration(milliseconds: 900));
                       _ProgressBus.update('Memilih buku terbaik untuk kamu…');
                      await Future.delayed(const Duration(milliseconds: 700));
                      if (mounted) {
                        Navigator.of(context).pop(); // tutup dialog
                        setState(() => _isProgressing = false);
                        _pageController.animateToPage(
                          5,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }
                    });
                  }),
                  _StepSubscribeExact(
                    theme,
                    selectedTopics: _selectedTopics,
                    onStartTrial: (plan) => _startTrial(plan),
                  ),
                ],
              ),
            ),
            // Tombol global dihilangkan untuk menyerupai desain contoh (CTA per halaman)
          ],
        ),
      ),
    );
  }
}

/// Helper widget that tries multiple asset paths and displays the first found image.
class _AvatarAsset extends StatelessWidget {
  const _AvatarAsset({required this.candidates});

  final List<String> candidates;

  Future<String?> _resolveAsset(List<String> paths) async {
    for (final p in paths) {
      try {
        await rootBundle.load(p);
        return p;
      } catch (_) {
        // continue trying next candidate
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<String?>(
      future: _resolveAsset(candidates),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Container(color: theme.colorScheme.surfaceContainerHighest);
        }
        final path = snapshot.data;
        if (path == null) {
          return Container(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Icon(Icons.person, color: theme.colorScheme.onSurfaceVariant),
          );
        }
        return Image.asset(path, fit: BoxFit.cover);
      },
    );
  }
}

  // Step 1 – Hero layout (updated: tappable header image + smaller placeholder)
Widget _StepIntro(ThemeData theme, {required VoidCallback onStart}) {
  return LayoutBuilder(builder: (context, constraints) {
    final mq = MediaQuery.of(context);
    final isSmall = mq.size.height < 720 || mq.size.width < 360;
    final hPad = isSmall ? 18.0 : 24.0;
    final vPad = isSmall ? 16.0 : 24.0;
    final gap = isSmall ? 6.0 : 8.0;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 4),
        // Static header hero image from your Assets panel. Falls back to collage if missing.
        const _HeaderHeroImage(),
        SizedBox(height: isSmall ? 12 : 16),
        // Headline
        Text(
          '5 Alasan Pilih EchoRead dibanding Book Summary App lain :',
          textAlign: TextAlign.center,
          style: (isSmall ? theme.textTheme.titleLarge : theme.textTheme.headlineSmall)
                ?.copyWith(fontWeight: FontWeight.w900),
        ),
        SizedBox(height: isSmall ? 8 : 12),
        // Numbered reasons list
        Column(
          children: [
            _NumberedReasonTile(
              number: '1',
              text: 'Satu-satunya book summary app yang dibuat khusus untuk pengguna indonesia',
              boldSegments: const ['khusus untuk pengguna indonesia'],
              theme: theme,
            ),
            SizedBox(height: gap),
            _NumberedReasonTile(
              number: '2',
              text: 'Audiobook menggunakan bahasa indonesia sehingga lebih mudah dicerna sambil beraktivitas lainnya (commute, olahraga ringan dll)',
              boldSegments: const ['menggunakan bahasa indonesia'],
              theme: theme,
            ),
            SizedBox(height: gap),
            _NumberedReasonTile(
              number: '3',
              text: 'Punya koleksi buku bahasa indonesia populer yang tidak ada di book summary app luar negeri',
              boldSegments: const ['koleksi buku bahasa indonesia'],
              theme: theme,
            ),
            SizedBox(height: gap),
            _NumberedReasonTile(
              number: '4',
              text: 'Harga bulanan/tahunan paling kompetitif sejagat dengan koleksi buku terus ditambah tiap minggunya',
              boldSegments: const ['Harga bulanan/tahunan paling kompetitif'],
              theme: theme,
            ),
            SizedBox(height: gap),
            _NumberedReasonTile(
              number: '5',
              text: 'Punya waktu lebih banyak untuk praktek isi buku dibanding baca buku berbulan-bulan dengan pendekatan actionable insight',
              boldSegments: const ['waktu lebih banyak untuk praktek'],
              theme: theme,
            ),
          ],
        ),
        SizedBox(height: isSmall ? 12 : 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: onStart,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('Mulai Sekarang'),
            ),
          ),
        ),
        ],
      ),
    );
  });
}

// Header image picker widget (inline upload + preview)
class _HeaderImagePicker extends StatefulWidget {
  const _HeaderImagePicker();

  @override
  State<_HeaderImagePicker> createState() => _HeaderImagePickerState();
}

class _HeaderImagePickerState extends State<_HeaderImagePicker> {
  Uint8List? _bytes;
  static const String _prefsKey = 'onboard_header_image_b64';
  // When we change default visuals, bump this to invalidate old, device-local overrides
  static const String _prefsVersionKey = 'onboard_header_image_version';
  static const int _currentContentVersion = 2; // bump to clear old per-device images

  @override
  void initState() {
    super.initState();
    _loadPersisted();
  }

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Clear stale overrides when content version changes
      final savedVersion = prefs.getInt(_prefsVersionKey);
      if (savedVersion == null || savedVersion != _currentContentVersion) {
        await prefs.remove(_prefsKey);
        await prefs.setInt(_prefsVersionKey, _currentContentVersion);
      }
      final b64 = prefs.getString(_prefsKey);
      if (b64 != null && b64.isNotEmpty) {
        final decoded = base64Decode(b64);
        if (decoded.isNotEmpty && mounted) {
          setState(() => _bytes = decoded);
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('[Onboarding] loadPersisted error: $e');
    }
  }

  Future<void> _pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result == null) return;
      final file = result.files.single;
      // Basic size guard: limit ~2.5MB to keep SharedPreferences/localStorage stable
      final sizeBytes = file.size;
      if (sizeBytes > 2500000) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran gambar terlalu besar (>2.5MB). Kompres terlebih dahulu.')),
        );
        return;
      }
      if (file.bytes != null && file.bytes!.isNotEmpty) {
        final bytes = file.bytes!;
        // Persist as Base64 for cross-platform (Android/iOS/Web)
        try {
          final prefs = await SharedPreferences.getInstance();
          final b64 = base64Encode(bytes);
          final ok = await prefs.setString(_prefsKey, b64);
          await prefs.setInt(_prefsVersionKey, _currentContentVersion);
          if (!ok) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Gagal menyimpan gambar. Coba ulangi.')),
            );
          }
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menyimpan: $e')),
          );
        }
        if (!mounted) return;
        setState(() => _bytes = bytes);
      } else {
        // Fallback: show a message if bytes aren't available
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat gambar. Coba pilih file lain.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload gagal: $e')),
      );
    }
  }

  Future<void> _clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
      // Keep version so we don't immediately repopulate old cached content
      await prefs.setInt(_prefsVersionKey, _currentContentVersion);
      if (!mounted) return;
      setState(() => _bytes = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    final isSmall = mq.size.height < 720 || mq.size.width < 360;
    final targetHeight = math.min(mq.size.height * (isSmall ? 0.26 : 0.32), isSmall ? 220 : 280);

    Widget collageFallback() {
      // A simple 2x2 collage using bundled assets as a nice default
      final pics = const [
        'assets/images/Indonesian_youth_happy_listening_to_audiobook_with_smartphone__portrait__mobile_app_splash_green_1761181717742.jpg',
        'assets/images/Indonesian_student_stressed_big_pile_of_books_portrait_indoor_gray_1761182465510.jpg',
        'assets/images/Indonesian_youth_stressed_with_a_large_pile_of_books__portrait__mobile_app_splash_gray_1761181716620.jpg',
        'assets/images/Indonesian_student_happy_listening_to_audiobook_with_smartphone_headphones_portrait_indoor_same_model_blue_1761182467343.jpg',
      ];
      Widget tile(String asset) => Container(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Image.asset(
              asset,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => Center(
                child: Icon(Icons.image_not_supported_outlined, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
              ),
            ),
          );

      return Stack(
        fit: StackFit.expand,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: tile(pics[0])),
                    const SizedBox(height: 4),
                    Expanded(child: tile(pics[1])),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: tile(pics[2])),
                    const SizedBox(height: 4),
                    Expanded(child: tile(pics[3])),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: InkWell(
                onTap: _pick,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit, size: 16, color: theme.colorScheme.onSurface),
                      const SizedBox(width: 6),
                      Text('Ganti', style: theme.textTheme.labelMedium),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: targetHeight.toDouble(),
          width: double.infinity,
          child: collageFallback(),
        ),
      ),
    );
  }
}

// Header hero image widget. It tries to load assets/images/onboarding_1.png
// (uploaded from the Assets panel). If not found, it gracefully falls back
// to the existing 2x2 collage so the UI still looks good on all targets.
class _HeaderHeroImage extends StatelessWidget {
  const _HeaderHeroImage();

  static const String _heroPath = 'assets/images/onboarding_1.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    final isSmall = mq.size.height < 720 || mq.size.width < 360;
    final targetHeight = math.min(mq.size.height * (isSmall ? 0.26 : 0.32), isSmall ? 220 : 280);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: targetHeight.toDouble(),
        width: double.infinity,
        child: Image.asset(
          _heroPath,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) {
            // When the file is missing or path differs, show the existing collage
            return const _HeaderCollageStatic();
          },
        ),
      ),
    );
  }
}

// Pure static collage widget (no edit/clear, always uses bundled assets)
class _HeaderCollageStatic extends StatelessWidget {
  const _HeaderCollageStatic();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    final isSmall = mq.size.height < 720 || mq.size.width < 360;
    final targetHeight = math.min(mq.size.height * (isSmall ? 0.26 : 0.32), isSmall ? 220 : 280);

    Widget tile(String asset) => Container(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Center(
              child: Icon(Icons.image_not_supported_outlined, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
            ),
          ),
        );

    const pics = [
      'assets/images/Indonesian_youth_happy_listening_to_audiobook_with_smartphone__portrait__mobile_app_splash_green_1761181717742.jpg',
      'assets/images/Indonesian_student_stressed_big_pile_of_books_portrait_indoor_gray_1761182465510.jpg',
      'assets/images/Indonesian_youth_stressed_with_a_large_pile_of_books__portrait__mobile_app_splash_gray_1761181716620.jpg',
      'assets/images/Indonesian_student_happy_listening_to_audiobook_with_smartphone_headphones_portrait_indoor_same_model_blue_1761182467343.jpg',
    ];

    return SizedBox(
      height: targetHeight.toDouble(),
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Expanded(child: tile(pics[0])),
                const SizedBox(height: 4),
                Expanded(child: tile(pics[1])),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              children: [
                Expanded(child: tile(pics[2])),
                const SizedBox(height: 4),
                Expanded(child: tile(pics[3])),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Helper widget for numbered reason tiles
class _NumberedReasonTile extends StatelessWidget {
  final String number;
  final String text;
  final ThemeData theme;
  final List<String> boldSegments;
  const _NumberedReasonTile({
    required this.number,
    required this.text,
    required this.theme,
    this.boldSegments = const [],
  });

  List<TextSpan> _buildSpans(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isSmall = mq.size.height < 720 || mq.size.width < 360;
    final normalStyle = isSmall ? theme.textTheme.bodyMedium : theme.textTheme.bodyLarge;
    if (boldSegments.isEmpty) {
      return [TextSpan(text: text, style: normalStyle)];
    }

    final base = text;
    int index = 0;
    final spans = <TextSpan>[];
    // For reliable matching, work with original case; expect provided segments match case.
    while (index < base.length) {
      // Find the earliest next match among segments
      int? nextStart;
      String? matched;
      for (final seg in boldSegments) {
        final i = base.indexOf(seg, index);
        if (i >= 0 && (nextStart == null || i < nextStart)) {
          nextStart = i;
          matched = seg;
        }
      }
      if (nextStart == null || matched == null) {
        // No more matches
        spans.add(TextSpan(text: base.substring(index), style: normalStyle));
        break;
      }
      // Add normal text before match
      if (nextStart > index) {
        spans.add(TextSpan(text: base.substring(index, nextStart), style: normalStyle));
      }
      // Add bold match
      spans.add(
        TextSpan(
          text: matched,
          style: (isSmall ? theme.textTheme.bodyMedium : theme.textTheme.bodyLarge)?.copyWith(fontWeight: FontWeight.w800),
        ),
      );
      index = nextStart + matched.length;
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isSmall = mq.size.height < 720 || mq.size.width < 360;
    final bubble = isSmall ? 28.0 : 32.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: bubble,
          height: bubble,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RichText(
            text: TextSpan(children: _buildSpans(context)),
          ),
        ),
      ],
    );
  }
}

// Step 2 – Berapa banyak buku yang ingin dibaca (grid 4 pilihan)
class _StepBooksPlan extends StatefulWidget {
  final VoidCallback onContinue;
  const _StepBooksPlan({required this.onContinue});
  @override
  State<_StepBooksPlan> createState() => _StepBooksPlanState();
}

class _StepBooksPlanState extends State<_StepBooksPlan> {
  int? _selectedIndex;
  final _options = const [
    ('12 buku', '1 buku/bulan'),
    ('24 buku', '2 buku/bulan'),
    ('52 buku', '1 buku/minggu'),
    ('100+ buku', 'Unlimited'),
  ];
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Berapa banyak buku yang ingin kamu baca tahun ini?',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _options.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.3,
            ),
            itemBuilder: (context, i) {
              final (title, subtitle) = _options[i];
              final selected = _selectedIndex == i;
              return InkWell(
                onTap: () => setState(() => _selectedIndex = i),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant, width: selected ? 2 : 1),
                    color: selected ? theme.colorScheme.primary.withValues(alpha: 0.06) : null,
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(Icons.menu_book_rounded, color: theme.colorScheme.primary),
                      const SizedBox(height: 8),
                      Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.7))),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _selectedIndex == null ? null : widget.onContinue,
              child: const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Lanjutkan')),
            ),
          ),
        ],
      ),
    );
  }
}

// Step 3 – Comparison layout (match example page)
class _StepCompareExact extends StatelessWidget {
  final VoidCallback onContinue;
  const _StepCompareExact({required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Text(
            'Itu Mungkin! Dan Kami Akan Bantu kamu',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _CompareCardImage(
                  imageAsset: AppConfig.onboardingTraditionalImage,
                  title: 'Membaca Tradisional',
                  subtitle: '1 buku = 6–8 jam',
                  storageKey: 'onboard_compare_traditional_b64',
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'VS',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: _CompareCardImage(
                  imageAsset: AppConfig.onboardingEchoreadImage,
                  title: 'Dengan Echoread',
                  subtitle: '1 ringkasan = 10 menit',
                  highlight: true,
                  storageKey: 'onboard_compare_echoread_b64',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              'Banyak baca buku belum tentu merubah hidup\nBanyak praktek isi buku yang merubah hidup',
              style: theme.textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              children: [
                TextSpan(
                  text: '50+',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextSpan(
                  text: '\nringkasan buku tersedia dan terus bertambah tiap minggunya',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Section "5 alasan mengapa pilih Echoread" dihapus sesuai permintaan
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onContinue,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Lanjutkan'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SafeAssetImage extends StatelessWidget {
  final String asset;
  const _SafeAssetImage(this.asset);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (asset.isEmpty) {
      return Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(Icons.image_outlined, size: 64, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
        ),
      );
    }
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(Icons.image_not_supported_outlined, size: 64, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
        ),
      ),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _ReasonTile({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.85))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Step 4 – Topik yang ingin dipelajari (pilih 3–5)
class _StepTopicsExact extends StatefulWidget {
  final VoidCallback onContinue;
  final ValueChanged<List<String>> onSelected;
  const _StepTopicsExact({required this.onContinue, required this.onSelected});
  @override
  State<_StepTopicsExact> createState() => _StepTopicsExactState();
}

class _StepTopicsExactState extends State<_StepTopicsExact> {
  // Keep this list in sync with Home categories (see home_screen.dart _buildCategoriesSection)
  // These are the canonical categories used throughout the app and in CategoryDetailScreen mappings.
  final List<String> _topics = AppConfig.canonicalCategories;
  final Set<String> _selected = {};

  void _toggle(String t) {
    setState(() {
      if (_selected.contains(t)) {
        _selected.remove(t);
      } else {
        if (_selected.length < 5) _selected.add(t); // batasi maksimal 5
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = _selected.length;
    final valid = count >= 3 && count <= 5;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            Expanded(
              child: Text('Apa yang ingin kamu pelajari?',
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$count dipilih', style: theme.textTheme.labelMedium),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('Pilih 3-5 topik favorit kamu', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.8))),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _topics.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            // Make tiles taller so 2-line labels don't get cropped on small phones
            // Using mainAxisExtent overrides childAspectRatio
            mainAxisExtent: () {
              final mq = MediaQuery.of(context);
              final isSmall = mq.size.width < 380;
              final scale = mq.textScaleFactor;
              // Base tile height for one/two lines + paddings/icons
              double base = isSmall ? 76 : 68;
              // Slightly increase for larger accessibility text scale
              if (scale > 1.1) base += (scale - 1.1) * 18;
              return base;
            }(),
          ),
          itemBuilder: (context, i) {
            final t = _topics[i];
            final selected = _selected.contains(t);
            return InkWell(
              onTap: () => _toggle(t),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant, width: selected ? 2 : 1),
                  color: selected ? theme.colorScheme.primary.withValues(alpha: 0.06) : null,
                ),
                child: Row(
                  children: [
                    Icon(Icons.label_important_rounded, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t,
                        style: theme.textTheme.labelLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: valid
                ? () {
                    // Send selected topics up to the parent so it can be shown later
                    widget.onSelected(_selected.toList());
                    widget.onContinue();
                  }
                : null,
            child: const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Lanjutkan')),
          ),
        ),
      ]),
    );
  }
}

// Step 5 – Apa tujuan utama Anda (radio list)
class _StepObjectiveExact extends StatefulWidget {
  final VoidCallback onContinue;
  const _StepObjectiveExact({required this.onContinue});
  @override
  State<_StepObjectiveExact> createState() => _StepObjectiveExactState();
}

class _StepObjectiveExactState extends State<_StepObjectiveExact> {
  int? _selected;
  // Disesuaikan agar identik dengan daftar pada desain/screenshot pengguna
  final _items = const [
    'Karir yang Lebih Cemerlang',
    'Pelajari strategi untuk naik gaji dan bangun kekayaan.',
    'Mulai & Kembangkan Bisnis',
    'Menjadi versi terbaik diri dengan pengembangan diri',
    'Mengisi waktu di perjalanan pulang pergi kantor/sekolah',
    'Disukai lawan jenis karena punya wawasan luas',
  ];
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Apa tujuan utama kamu dengan Echoread?', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ...List.generate(_items.length, (i) {
          final selected = _selected == i;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => setState(() => _selected = i),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant, width: selected ? 2 : 1),
                ),
                child: Row(
                  children: [
                    Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: selected ? theme.colorScheme.primary : theme.colorScheme.onSurface),
                    const SizedBox(width: 12),
                    Expanded(child: Text(_items[i], style: theme.textTheme.bodyLarge)),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _selected == null ? null : widget.onContinue,
            child: const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Lanjutkan')),
          ),
        ),
      ]),
    );
  }
}

// Step 6 – Profil belajar siap + harga/CTA
class _StepSubscribeExact extends StatefulWidget {
  final ThemeData theme;
  final Future<void> Function(SubscriptionStatus plan) onStartTrial;
  final List<String> selectedTopics;
  const _StepSubscribeExact(
    this.theme, {
    required this.onStartTrial,
    required this.selectedTopics,
  });

  @override
  State<_StepSubscribeExact> createState() => _StepSubscribeExactState();
}

class _StepSubscribeExactState extends State<_StepSubscribeExact> {
  SubscriptionStatus? _selectedPlan;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Profil Belajar kamu Siap!', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Builder(builder: (context) {
          final fallback = const ['Karir dan Bisnis', 'Produktivitas', 'Uang dan Investasi'];
          final tags = (widget.selectedTopics.isNotEmpty) ? widget.selectedTopics : fallback;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tags.map((t) => _TagChip(t)).toList(),
          );
        }),
        const SizedBox(height: 8),
        Text('Estimasi waktu belajar: 10 menit/hari', style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        _SocialProofBlock(),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: theme.colorScheme.surfaceContainerHighest,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Akses Unlimited Dimulai', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            Text('(Gratis 3 Hari Premium)', style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
            const SizedBox(height: 8),
            _FeatureRow(icon: Icons.library_books, text: '50+ ringkasan buku premium dan terus bertambah tiap minggunya'),
            _FeatureRow(icon: Icons.headphones, text: 'Audio profesional'),
            _FeatureRow(icon: Icons.offline_pin, text: 'Akses offline'),
            _FeatureRow(icon: Icons.recommend, text: 'Rekomendasi personal'),
          ]),
        ),
        const SizedBox(height: 12),
        _PlanTile(
          title: 'Bulanan',
          price: 'Rp 29.000',
          period: '/bulan',
          highlight: false,
          selected: _selectedPlan == SubscriptionStatus.monthly,
          onTap: () => setState(() => _selectedPlan = SubscriptionStatus.monthly),
        ),
        const SizedBox(height: 12),
        _PlanTile(
          title: 'Tahunan',
          price: 'Rp 129.000',
          period: '/tahun',
          highlight: true,
           subtitle: 'Lebih hemat Rp 219.000',
          selected: _selectedPlan == SubscriptionStatus.yearly,
          onTap: () => setState(() => _selectedPlan = SubscriptionStatus.yearly),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () async {
              if (_selectedPlan == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Pilih paket Bulanan atau Tahunan terlebih dahulu.')),
                );
                return;
              }
              await widget.onStartTrial(_selectedPlan!);
            },
            child: const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Mulai Uji Coba Gratis 3 Hari')),
          ),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }
}

class _SocialProofBlock extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar (tries multiple asset paths; shows placeholder if none found)
            ClipOval(
              child: SizedBox(
                width: 44,
                height: 44,
                child: _AvatarAsset(
                  candidates: [
                    AppConfig.reviewRoniAvatar, // assets/images/ROni.png
                    'assets/ROni.png', // fallback if uploaded at assets root
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Roni', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Row(children: const [
                  Icon(Icons.star, color: Colors.amber, size: 18),
                  Icon(Icons.star, color: Colors.amber, size: 18),
                  Icon(Icons.star, color: Colors.amber, size: 18),
                  Icon(Icons.star, color: Colors.amber, size: 18),
                  Icon(Icons.star, color: Colors.amber, size: 18),
                ]),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Buat elo yang sukanya dibacain bukan baca sendiri yang bisa setahunan ga selesai-selesai juga baca buku. App ini OK banget, karena pake bahasa indo dan banyak buku-buku indonesia nya.. plus harganya itu ..worthed banget',
          style: theme.textTheme.bodySmall,
        ),
      ]),
    );
  }
}

class _SelectableChip extends StatefulWidget {
  final String label;
  const _SelectableChip({required this.label});
  @override
  State<_SelectableChip> createState() => _SelectableChipState();
}

class _SelectableChipState extends State<_SelectableChip> {
  bool _selected = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => setState(() => _selected = !_selected),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _selected ? theme.colorScheme.primary.withValues(alpha: 0.12) : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant),
        ),
        child: Text(widget.label, style: theme.textTheme.labelMedium?.copyWith(color: _selected ? theme.colorScheme.primary : null)),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon; final String title; final String subtitle;
  const _InfoCard({required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.bodySmall),
        ])),
      ]),
    );
  }
}

class _CompareCard extends StatelessWidget {
  final IconData icon; final String title; final String subtitle; final bool highlight;
  const _CompareCard({required this.icon, required this.title, required this.subtitle, this.highlight = false});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: highlight ? theme.colorScheme.primary : theme.colorScheme.outlineVariant, width: highlight ? 2 : 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: highlight ? theme.colorScheme.primary : theme.colorScheme.onSurface),
          const SizedBox(height: 8),
          Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// Variant of compare card using image or placeholder (for step 3)
class _CompareCardImage extends StatefulWidget {
  final String imageAsset;
  final String title;
  final String subtitle;
  final bool highlight;
  final String storageKey; // persist custom image override per card
  const _CompareCardImage({
    required this.imageAsset,
    required this.title,
    required this.subtitle,
    this.highlight = false,
    required this.storageKey,
  });

  @override
  State<_CompareCardImage> createState() => _CompareCardImageState();
}

class _CompareCardImageState extends State<_CompareCardImage> {
  Uint8List? _overrideBytes;
  static const String _versionKeySuffix = '_v';
  static const int _currentContentVersion = 2;

  @override
  void initState() {
    super.initState();
    _loadOverride();
  }

  Future<void> _loadOverride() async {
    try {
      if (!AppConfig.allowOnboardingLocalImageOverride) return; // ignore stored overrides for consistency
      final prefs = await SharedPreferences.getInstance();
      // Invalidate old per-device overrides when content version changes
      final vKey = '${widget.storageKey}$_versionKeySuffix';
      final savedVersion = prefs.getInt(vKey);
      if (savedVersion == null || savedVersion != _currentContentVersion) {
        await prefs.remove(widget.storageKey);
        await prefs.setInt(vKey, _currentContentVersion);
      }
      final b64 = prefs.getString(widget.storageKey);
      if (b64 != null && b64.isNotEmpty) {
        final decoded = base64Decode(b64);
        if (mounted && decoded.isNotEmpty) setState(() => _overrideBytes = decoded);
      }
    } catch (e) {
      // ignore
    }
  }

  Future<void> _pick() async {
    try {
      if (!AppConfig.allowOnboardingLocalImageOverride) return;
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result == null) return;
      final file = result.files.single;
      // guard size ~1.5MB (120x120 should be tiny), to keep storage light
      if (file.size > 1500000) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran gambar terlalu besar (>1.5MB). Kompres terlebih dahulu.')),
        );
        return;
      }
      if (file.bytes == null || file.bytes!.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat gambar. Coba pilih file lain.')),
        );
        return;
      }
      final bytes = file.bytes!;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(widget.storageKey, base64Encode(bytes));
      await prefs.setInt('${widget.storageKey}$_versionKeySuffix', _currentContentVersion);
      if (!mounted) return;
      setState(() => _overrideBytes = bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload gagal: $e')));
    }
  }

  Future<void> _clear() async {
    try {
      if (!AppConfig.allowOnboardingLocalImageOverride) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(widget.storageKey);
      await prefs.setInt('${widget.storageKey}$_versionKeySuffix', _currentContentVersion);
      if (!mounted) return;
      setState(() => _overrideBytes = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const double imageSize = 120; // fixed 120x120 per request

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.highlight ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
          width: widget.highlight ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                SizedBox(
                  height: imageSize,
                  width: imageSize,
                  child: _buildImageContent(theme),
                ),
                if (AppConfig.allowOnboardingLocalImageOverride)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: InkWell(
                      onTap: _pick,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.colorScheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit, size: 14, color: theme.colorScheme.onSurface),
                            const SizedBox(width: 4),
                            Text('Ganti', style: theme.textTheme.labelSmall),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (AppConfig.allowOnboardingLocalImageOverride && _overrideBytes != null)
                  Positioned(
                    left: 6,
                    top: 6,
                    child: InkWell(
                      onTap: _clear,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.colorScheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline, size: 14, color: theme.colorScheme.onSurface),
                            const SizedBox(width: 4),
                            Text('Hapus', style: theme.textTheme.labelSmall),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(widget.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(widget.subtitle, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildImageContent(ThemeData theme) {
    // custom override takes precedence only when overrides are allowed
    if (AppConfig.allowOnboardingLocalImageOverride && _overrideBytes != null) {
      return Image.memory(_overrideBytes!, fit: BoxFit.cover);
    }
    // fallback to bundled asset
    if (widget.imageAsset.isEmpty) {
      return Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_photo_alternate_outlined,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 8),
              Text(
                'Ketuk ikon pensil untuk upload',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Image.asset(
      widget.imageAsset,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 48,
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ketuk ikon pensil untuk upload',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon; final String text;
  const _FeatureRow({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ]),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  const _TagChip(this.label);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
    );
  }
}

// Progress "A" dialog controller
class _ProgressBus {
  static final ValueNotifier<String> message = ValueNotifier<String>('Menyiapkan…');
  static void update(String m) => message.value = m;
}

class _ProgressDialog extends StatelessWidget {
  const _ProgressDialog();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(children: [
          const SizedBox(width: 4),
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: _ProgressBus.message,
              builder: (context, value, _) => Text(value, style: theme.textTheme.bodyMedium),
            ),
          )
        ]),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  final String title;
  final String price;
  final String period;
  final String? subtitle;
  final bool highlight;
  final VoidCallback onTap;
  final bool selected;

  const _PlanTile({
    required this.title,
    required this.price,
    required this.period,
    this.subtitle,
    required this.highlight,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : (highlight ? theme.colorScheme.primary : theme.colorScheme.outline),
            width: selected ? 2.5 : (highlight ? 2 : 1),
          ),
        ),
        child: Row(
          children: [
            Icon(
              highlight ? Icons.local_fire_department : Icons.calendar_today,
              color: selected ? theme.colorScheme.primary : (highlight ? theme.colorScheme.primary : theme.colorScheme.onSurface),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Use Wrap to avoid horizontal overflow on narrow devices.
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (selected)
                        Icon(Icons.check_circle, size: 16, color: theme.colorScheme.primary),
                      if (subtitle != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            subtitle!,
                            // Prevent badge text from overflowing by allowing it to wrap if needed
                            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimary),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        price,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(period, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios, size: 18, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
          ],
        ),
      ),
    );
  }
}