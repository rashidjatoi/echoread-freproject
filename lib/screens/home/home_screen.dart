import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/widgets/quote_card.dart';
import 'package:echoread/widgets/summary_card.dart';
import 'package:echoread/widgets/progress_card.dart';
import 'package:echoread/screens/summary/summary_detail_screen.dart';
import 'package:echoread/screens/search/search_screen.dart';
import 'package:echoread/screens/category/category_detail_screen.dart';
import 'package:echoread/supabase/echoread_service.dart';
import 'package:echoread/models/book_summary.dart';
import 'package:echoread/config/app_config.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            // Refresh newest books and provider-backed sections
            final app = Provider.of<AppProvider>(context, listen: false);
            await Future.wait([
              app.refreshSummaries(),
              app.refreshQuotes(),
            ]);
            setState(() {});
          },
          child: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                snap: true,
                backgroundColor: theme.colorScheme.surface,
                elevation: 0,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        final user = provider.currentUser;
                        final greeting = _getGreeting();
                        
                        return Text(
                          '$greeting${user != null ? ', ${user.displayName}' : ''}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                          ),
                        );
                      },
                    ),
                    Text(
                      'Siap belajar sesuatu yang baru?',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.search_outlined),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const SearchScreen(),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Notifications akan tersedia segera'),
                        ),
                      );
                    },
                  ),
                ],
              ),
              
              // Content
              SliverPadding(
                padding: const EdgeInsets.all(16.0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Daily Quote
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        // If no quotes, trigger refresh
                        if (provider.quotes.isEmpty && !provider.isLoading) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            provider.refreshQuotes();
                          });
                        }
                        return QuoteCard(quotes: provider.quotes);
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Progress Card
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        final user = provider.currentUser;
                        if (user == null) return const SizedBox.shrink();
                        return ProgressCard(user: user);
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Buku Terlaris di Indonesia Section
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        final indonesianBestSellers = provider.summaries
                            .where((s) => s.isBestSellerIndonesia)
                            .take(10)
                            .toList();
                        
                        return _buildRankedBookSection(
                          context,
                          title: 'Buku Terlaris di Indonesia',
                          books: indonesianBestSellers,
                          theme: theme,
                          showRecentlyAdded: false,
                        );
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Buku Terlaris Amazon Section (live from DB)
                    FutureBuilder<List<BookSummary>>(
                      future: EchoreadService.getAmazonBestsellers(limit: 10),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Center(
                            child: CircularProgressIndicator(
                              color: theme.colorScheme.primary,
                            ),
                          );
                        }
                        final amazonBestSellers = snapshot.data ?? [];
                        return _buildRankedBookSection(
                          context,
                          title: 'Buku Terlaris Amazon',
                          books: amazonBestSellers,
                          theme: theme,
                          showRecentlyAdded: false,
                        );
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Buku Terbaru Section
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        return FutureBuilder<List<dynamic>>(
                          future: _getNewestBooks(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return Center(
                                child: CircularProgressIndicator(
                                  color: theme.colorScheme.primary,
                                ),
                              );
                            }
                            
                            final newBooks = snapshot.data ?? [];
                            
                            return _buildRankedBookSection(
                              context,
                              title: 'Buku Terbaru',
                              books: newBooks,
                              theme: theme,
                              showRecentlyAdded: true,
                            );
                          },
                        );
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Continue Reading Section
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        final bookmarked = provider.bookmarkedSummaries;
                        if (bookmarked.isEmpty) return const SizedBox.shrink();
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Continue Reading',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 200,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: bookmarked.take(5).length,
                                itemBuilder: (context, index) {
                                  final summary = bookmarked[index];
                                  return Container(
                                    width: 160,
                                    margin: EdgeInsets.only(
                                      right: index < bookmarked.length - 1 ? 16 : 0,
                                    ),
                                    child: SummaryCard(
                                      summary: summary,
                                      onTap: () => _navigateToSummary(context, summary.id),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        );
                      },
                    ),
                    
                    // Direkomendasikan buat Kamu (Recommended for You)
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        final recommended = provider.recommendedSummaries;
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Text(
                                  'Direkomendasikan buat Kamu',
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              // Increased height to prevent text overflow in cards
                              // and remove the yellow/black overflow warning banner.
                              height: 240,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: recommended.length,
                                itemBuilder: (context, index) {
                                  final summary = recommended[index];
                                  return Container(
                                    width: 160,
                                    margin: EdgeInsets.only(
                                      right: index < recommended.length - 1 ? 16 : 0,
                                    ),
                                    child: SummaryCard(
                                      summary: summary,
                                      onTap: () => _navigateToSummary(context, summary.id),
                                      showMetaRow: false,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Categories Section
                    _buildCategoriesSection(context, theme),
                    
                    const SizedBox(height: 24),
                    
                    // Popular This Week
                    Consumer<AppProvider>(
                      builder: (context, provider, child) {
                        final popular = provider.summaries
                            .where((s) => s.rating > 4.5)
                            .take(3)
                            .toList();
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Popular This Week',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ...popular.map((summary) => Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    summary.coverImageUrlVersioned,
                                    width: 50,
                                    height: 70,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        width: 50,
                                        height: 70,
                                        color: theme.colorScheme.primaryContainer,
                                        child: Icon(
                                          Icons.book,
                                          color: theme.colorScheme.onPrimaryContainer,
                                          size: 36,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                title: Text(
                                  summary.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      summary.author,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.star,
                                          size: 16,
                                          color: Colors.amber,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          summary.rating.toString(),
                                          style: theme.textTheme.bodySmall,
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(
                                          Icons.schedule,
                                          size: 16,
                                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${summary.readingTimeMinutes}min',
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: Icon(
                                  Icons.arrow_forward_ios,
                                  size: 16,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                                ),
                                onTap: () => _navigateToSummary(context, summary.id),
                              ),
                            )),
                          ],
                        );
                      },
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  Future<List<BookSummary>> _getNewestBooks() async {
    try {
      final books = await EchoreadService.getNewestBooks(limit: 10);
      print('Fetched ${books.length} newest books');
      for (var book in books) {
        print('Book: ${book.title}, ID: ${book.id}');
      }
      return books;
    } catch (e) {
      print('Error fetching newest books: $e');
      return [];
    }
  }

  Widget _buildRankedBookSection(
    BuildContext context, {
    required String title,
    required List books,
    required ThemeData theme,
    bool showRecentlyAdded = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: books.length,
            itemBuilder: (context, index) {
              final summary = books[index];
              final rank = index + 1;
              
              return Container(
                width: 140,
                margin: EdgeInsets.only(
                  right: index < books.length - 1 ? 12 : 0,
                ),
                child: GestureDetector(
                  onTap: () => _navigateToSummary(context, summary.id),
                  child: Stack(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                summary.coverImageUrlVersioned,
                                width: 140,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 140,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.book,
                                      size: 56,
                                      color: theme.colorScheme.onPrimaryContainer,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            summary.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            summary.author,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      // Ranking number overlay
                      Positioned(
                        top: -5,
                        left: -8,
                        child: Container(
                          width: 30,
                          height: 40,
                          child: Stack(
                            children: [
                              // Large rank number background
                              Text(
                                rank.toString(),
                                style: TextStyle(
                                  fontSize: 60,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black.withValues(alpha: 0.8),
                                  height: 0.8,
                                ),
                              ),
                              // White outline
                              Text(
                                rank.toString(),
                                style: TextStyle(
                                  fontSize: 60,
                                  fontWeight: FontWeight.w900,
                                  foreground: Paint()
                                    ..style = PaintingStyle.stroke
                                    ..strokeWidth = 2
                                    ..color = Colors.white,
                                  height: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Recently Added badge for rank 1-3 (only if showRecentlyAdded is true)
                      if (showRecentlyAdded && rank <= 3)
                        Positioned(
                          bottom: 70,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Recently Added',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesSection(BuildContext context, ThemeData theme) {
    final categories = AppConfig.canonicalCategories.map((name) {
      final iconName = () {
        switch (name) {
          case 'Uang dan Investasi':
            return 'attach_money';
          case 'Produktivitas':
            return 'trending_up';
          case 'Karir dan Bisnis':
            return 'business_center';
          case 'Kesehatan Mental & Fisik':
            return 'favorite';
          case 'Pengembangan Diri':
            return 'self_improvement';
          case 'Spiritualitas':
            return 'spa';
          case 'Parenting':
            return 'family_restroom';
          case 'Biografi dan Sejarah':
            return 'history_edu';
          default:
            return 'category';
        }
      }();
      final color = () {
        switch (name) {
          case 'Uang dan Investasi':
            return Colors.green.shade600;
          case 'Produktivitas':
            return Colors.blue.shade600;
          case 'Karir dan Bisnis':
            return Colors.indigo.shade600;
          case 'Kesehatan Mental & Fisik':
            return Colors.red.shade600;
          case 'Pengembangan Diri':
            return Colors.purple.shade600;
          case 'Spiritualitas':
            return Colors.orange.shade600;
          case 'Parenting':
            return Colors.pink.shade600;
          case 'Biografi dan Sejarah':
            return Colors.teal.shade600;
          default:
            return Colors.grey.shade600;
        }
      }();
      return {
        'name': name,
        'icon': iconName,
        'color': color,
      };
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.0,
          ),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final category = categories[index];
            return GestureDetector(
              onTap: () => _navigateToCategory(
                context,
                category['name'] as String,
                category['icon'] as String,
                category['color'] as Color,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: category['color'] as Color,
                    child: Icon(
                      _getCategoryIcon(category['icon'] as String),
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    category['name'] as String,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  IconData _getCategoryIcon(String iconName) {
    switch (iconName) {
      case 'attach_money':
        return Icons.attach_money;
      case 'trending_up':
        return Icons.trending_up;
      case 'business_center':
        return Icons.business_center;
      case 'favorite':
        return Icons.favorite;
      case 'self_improvement':
        return Icons.self_improvement;
      case 'spa':
        return Icons.spa;
      case 'family_restroom':
        return Icons.family_restroom;
      case 'history_edu':
        return Icons.history_edu;
      default:
        return Icons.category;
    }
  }

  void _navigateToCategory(BuildContext context, String categoryName, String categoryIcon, Color categoryColor) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CategoryDetailScreen(
          categoryName: categoryName,
          categoryIcon: categoryIcon,
          categoryColor: categoryColor,
        ),
      ),
    );
  }

  void _navigateToSummary(BuildContext context, String summaryId) {
    print('Navigating to summary with ID: $summaryId');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SummaryDetailScreen(summaryId: summaryId),
      ),
    );
  }
}