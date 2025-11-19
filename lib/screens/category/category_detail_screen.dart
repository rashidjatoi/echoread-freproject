import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/providers/auth_provider.dart';
import 'package:echoread/widgets/summary_card.dart';
import 'package:echoread/screens/summary/summary_detail_screen.dart';
import 'package:echoread/models/book_summary.dart';
import 'package:echoread/utils/category_matcher.dart';

class CategoryDetailScreen extends StatefulWidget {
  final String categoryName;
  final String categoryIcon;
  final Color categoryColor;

  const CategoryDetailScreen({
    super.key,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
  });

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      
      // Load books if not already loaded
      if (appProvider.summaries.isEmpty) {
        appProvider.loadSummariesFromDatabase();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: theme.colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: widget.categoryColor,
              child: Icon(
                _getIconData(widget.categoryIcon),
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              widget.categoryName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
      body: Consumer2<AppProvider, AuthProvider>(
        builder: (context, appProvider, authProvider, child) {
          // Get all books from AppProvider
          final allBooks = appProvider.summaries;
          
          // Filter books by category
          final categoryBooks = allBooks
              .where((summary) => matchesCanonicalCategory(summary.category, widget.categoryName))
              .toList();
          


          if (categoryBooks.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: widget.categoryColor.withValues(alpha: 0.2),
                    child: Icon(
                      _getIconData(widget.categoryIcon),
                      color: widget.categoryColor,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Belum ada buku tersedia',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Buku-buku ${widget.categoryName} akan segera ditambahkan',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category header with stats
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        widget.categoryColor.withValues(alpha: 0.1),
                        widget.categoryColor.withValues(alpha: 0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: widget.categoryColor.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: widget.categoryColor,
                        child: Icon(
                          _getIconData(widget.categoryIcon),
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.categoryName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${categoryBooks.length} buku tersedia',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Books grid
                Text(
                  'Semua Buku ${widget.categoryName}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    // Slightly taller cards to avoid vertical overflow for long titles
                    childAspectRatio: 0.60,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: categoryBooks.length,
                  itemBuilder: (context, index) {
                    final book = categoryBooks[index];
                    return SummaryCard(
                      summary: book,
                      showBadges: false, // keep cards minimal in category listing
                      showCategoryChip: false, // ensure no chip under rating/duration
                       onTap: () async {
                          // Navigate using a direct route (consistent with other screens)
                          if (context.mounted) {
                            _navigateToSummary(context, book.id);
                          }
                        },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Category match moved to shared util (matchesCanonicalCategory)

  IconData _getIconData(String iconName) {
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

  void _navigateToSummary(BuildContext context, String summaryId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SummaryDetailScreen(summaryId: summaryId),
      ),
    );
  }
}