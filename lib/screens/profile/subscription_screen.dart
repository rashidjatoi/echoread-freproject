import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/models/user.dart';
import 'package:echoread/screens/home/main_screen.dart';
import 'package:echoread/providers/billing_provider.dart';
import 'package:echoread/services/revenuecat_service.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  SubscriptionStatus? _selectedPlan; // User must pick Bulanan/Tahunan first

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Berlangganan'),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _onStartFreeTrial(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Mulai Uji Coba Gratis 3 Hari'),
          ),
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          final user = provider.currentUser;
          
          if (user == null) {
            return const Center(
              child: Text('Silakan masuk untuk melihat status langganan.'),
            );
          }
          
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Current status
                _CurrentStatusCard(user: user),
                
                const SizedBox(height: 24),
                
                // Available plans
                Text(
                  'Paket Tersedia',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: 16),
                
                _PlanCard(
                  title: 'Premium Bulanan',
                  price: 'Rp 19.000',
                  period: 'per bulan',
                  features: [
                    'Akses ke semua ringkasan',
                    'Audio profesional',
                    'Unduhan untuk offline',
                    'Rekomendasi pintar',
                  ],
                  isRecommended: false,
                  selected: _selectedPlan == SubscriptionStatus.monthly,
                  onTap: () {
                    setState(() {
                      _selectedPlan = SubscriptionStatus.monthly;
                    });
                  },
                ),
                
                const SizedBox(height: 12),
                
                _PlanCard(
                  title: 'Premium Tahunan',
                  price: 'Rp 99.000',
                  period: 'per tahun',
                  originalPrice: null,
                  savings: null,
                  features: [
                    'Akses ke semua ringkasan',
                    'Audio profesional',
                    'Unduhan untuk offline',
                    'Rekomendasi pintar',
                    'Fitur baru lebih cepat',
                  ],
                  isRecommended: true,
                  selected: _selectedPlan == SubscriptionStatus.yearly,
                  onTap: () {
                    setState(() {
                      _selectedPlan = SubscriptionStatus.yearly;
                    });
                  },
                ),
                
                const SizedBox(height: 24),
                
                // FAQ Section
                Text(
                  'Pertanyaan yang Sering Diajukan',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: 16),
                
                _FAQItem(
                  question: 'Apakah bisa batal kapan saja?',
                  answer: 'Bisa. Anda dapat membatalkan kapan pun, akses tetap aktif hingga akhir periode berjalan.',
                ),
                _FAQItem(
                  question: 'Bagaimana dengan ringkasan yang diunduh?',
                  answer: 'Ringkasan yang sudah diunduh tetap bisa diakses meskipun langganan berakhir.',
                ),
                _FAQItem(
                  question: 'Apakah ada pengembalian dana?',
                  answer: 'Silakan kelola pembayaran melalui Google Play sesuai kebijakan yang berlaku.',
                ),
                
                const SizedBox(height: 24),
                
                // Terms
                Text(
                  'Dengan berlangganan, Anda setuju pada Ketentuan Layanan dan Kebijakan Privasi kami.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _onStartFreeTrial(BuildContext context) {
    final app = context.read<AppProvider>();
    if (_selectedPlan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih paket Bulanan atau Tahunan terlebih dahulu.')),
      );
      return;
    }

    final billing = context.read<BillingProvider>();
    Future(() async {
      // Prevent attempting purchases in web/preview or when billing is disabled.
      if (kIsWeb || !RevenueCatService.isAvailable) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pembelian hanya bisa diuji pada build Play Store. Di preview, pembayaran dinonaktifkan.'),
        ));
        return;
      }
      final res = _selectedPlan == SubscriptionStatus.yearly
          ? await billing.purchaseYearly(app)
          : await billing.purchaseMonthly(app);
      if (!mounted) return;
      if (res.cancelled) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pembelian dibatalkan')));
        return;
      }
      if (!res.success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal melakukan pembelian: ${res.message}')));
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Langganan aktif. Nikmati akses premium!')));
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MainScreen()));
    });
  }
}

class _CurrentStatusCard extends StatelessWidget {
  final user;

  const _CurrentStatusCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer,
            theme.colorScheme.secondaryContainer,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getStatusIcon(user.subscriptionStatus),
                color: theme.colorScheme.onPrimaryContainer,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Current Plan',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          Text(
            _getStatusText(user.subscriptionStatus),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          
          if (user.subscriptionStatus == SubscriptionStatus.trial) ...[
            const SizedBox(height: 8),
            Text(
              _getTrialText(user),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
              ),
            ),
          ],
          
          const SizedBox(height: 16),
          
          if (user.subscriptionStatus == SubscriptionStatus.trial) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Scroll to plans section
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Upgrade Now'),
              ),
            ),
          ] else if (user.subscriptionStatus != SubscriptionStatus.free) ...[
            OutlinedButton(
              onPressed: () => _manageBilling(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Manage Billing',
                style: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _getStatusIcon(SubscriptionStatus status) {
    switch (status) {
      case SubscriptionStatus.trial:
        return Icons.access_time;
      case SubscriptionStatus.monthly:
      case SubscriptionStatus.yearly:
        return Icons.star;
      case SubscriptionStatus.free:
        return Icons.lock_outline;
    }
  }

  String _getStatusText(SubscriptionStatus status) {
    switch (status) {
      case SubscriptionStatus.trial:
        return 'Free Trial';
      case SubscriptionStatus.monthly:
        return 'Monthly Premium';
      case SubscriptionStatus.yearly:
        return 'Yearly Premium';
      case SubscriptionStatus.free:
        return 'Free Plan';
    }
  }

  String _getTrialText(user) {
    if (user.trialEndDate == null) return 'Enjoy your free trial!';
    
    final daysLeft = user.trialEndDate!.difference(DateTime.now()).inDays;
    if (daysLeft <= 0) {
      return 'Your trial has expired. Upgrade to continue enjoying premium features.';
    } else if (daysLeft == 1) {
      return 'Your trial expires tomorrow. Upgrade now to keep your premium access.';
    } else {
      return 'Your trial expires in $daysLeft days. Upgrade anytime to keep your premium access.';
    }
  }

  void _manageBilling(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Billing management will be available soon'),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String price;
  final String period;
  final String? originalPrice;
  final String? savings;
  final List<String> features;
  final bool isRecommended;
  final VoidCallback onTap;
  final bool selected;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.period,
    this.originalPrice,
    this.savings,
    required this.features,
    required this.isRecommended,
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
        decoration: BoxDecoration(
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : (isRecommended
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline),
            width: selected ? 2.5 : (isRecommended ? 2 : 1),
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
        children: [
          if (isRecommended)
            Positioned(
              top: 0,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(12),
                  ),
                ),
                child: Text(
                  'RECOMMENDED',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          
            Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: 8),
                
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      price,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      period,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                      const Spacer(),
                      if (selected)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Dipilih',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                  ],
                ),
                
                if (originalPrice != null && savings != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        originalPrice!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          savings!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                
                const SizedBox(height: 16),
                
                // Features
                ...features.map((feature) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 20,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feature,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                )),
                
                const SizedBox(height: 20),
                
                // Select plan button (no redirect)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.colorScheme.primary),
                      foregroundColor: theme.colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(selected ? 'Paket Dipilih' : 'Pilih Paket'),
                  ),
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _FAQItem extends StatefulWidget {
  final String question;
  final String answer;

  const _FAQItem({
    required this.question,
    required this.answer,
  });

  @override
  State<_FAQItem> createState() => _FAQItemState();
}

class _FAQItemState extends State<_FAQItem> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        title: Text(
          widget.question,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              widget.answer,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
        onExpansionChanged: (expanded) {
          setState(() {
            _isExpanded = expanded;
          });
        },
      ),
    );
  }
}