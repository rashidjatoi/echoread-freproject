import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/screens/auth/onboarding_screen.dart';
import 'package:echoread/screens/home/main_screen.dart';
import 'package:echoread/services/data_service.dart';
import 'package:echoread/screens/auth/auth_screen.dart';
import 'package:echoread/config/app_config.dart';
import 'package:echoread/providers/billing_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  bool _didPrecache = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _initializeApp();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      // Faster splash animation for snappier feel
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      // Quicker fade-in, front-loaded easing
      curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
    ));

    _scaleAnimation = Tween<double>(
      // Subtle scale instead of large bounce to avoid sluggish feel
      begin: 0.92,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 1.0, curve: Curves.easeOutBack),
    ));

    _animationController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pre-cache the splash logo so it appears instantly
    if (!_didPrecache) {
      _didPrecache = true;
      precacheImage(const AssetImage('assets/images/Icon_echoread.png'), context)
          .catchError((_) {
        // Ignore pre-cache errors; errorBuilder in Image will handle fallback
      });
    }
  }

  Future<void> _initializeApp() async {
    final appProvider = context.read<AppProvider>();
    // Start init in parallel with animation; don't add extra delay
    await appProvider.initializeApp();

    // Initialize RevenueCat after core app init so we can sync subscription
    try {
      final billing = context.read<BillingProvider>();
      await billing.init(appProvider);
    } catch (e) {
      // ignore billing init errors so splash proceeds
      // ignore: avoid_print
      print('[Splash] Billing init error: $e');
    }

    if (mounted) {
      _navigateToNextScreen();
    }
  }

  Future<void> _navigateToNextScreen() async {
    final appProvider = context.read<AppProvider>();
    bool hasSeenOnboarding = await DataService.instance.getOnboardingSeen();

    // Jika dipaksa untuk testing, reset flag agar onboarding muncul
    if (AppConfig.forceShowOnboardingForTesting) {
      await DataService.instance.setOnboardingSeen(false);
      hasSeenOnboarding = false;
    }
    // Debug log
    // ignore: avoid_print
    print('[Splash] hasSeenOnboarding=$hasSeenOnboarding, isUserLoggedIn=' + appProvider.isUserLoggedIn.toString());
    
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) {
          if (!hasSeenOnboarding) {
            // ignore: avoid_print
            print('[Splash] Navigating -> OnboardingScreen');
            return const OnboardingScreen();
          }
          // ignore: avoid_print
          print('[Splash] Navigating -> ' + (appProvider.isUserLoggedIn ? 'MainScreen' : 'AuthScreen'));
          return appProvider.isUserLoggedIn
              ? const MainScreen()
              : const AuthScreen();
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.primary,
      body: Center(
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // App Logo (uses uploaded asset: assets/images/Icon_echoread.png)
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onPrimary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Image.asset(
                          'assets/images/Icon_echoread.png',
                          fit: BoxFit.contain,
                          // Fallback to icon if asset missing or fails to decode
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.auto_stories_rounded,
                            size: 60,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // App Name
                    Text(
                      'Echoread',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Tagline
                    Text(
                      'Baca lebih cerdas bukan lebih lama',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onPrimary.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    
                    const SizedBox(height: 48),
                    
                    // Loading indicator
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        if (provider.error != null) {
                          return Column(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.onPrimary,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Failed to load',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                            ],
                          );
                        }
                        
                        return SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.onPrimary,
                            ),
                            strokeWidth: 3,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}