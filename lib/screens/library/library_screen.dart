import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/widgets/summary_card.dart';
import 'package:echoread/screens/summary/summary_detail_screen.dart';
import 'package:echoread/screens/search/search_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Library',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const SearchScreen(),
                ),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'All Books'),
            Tab(text: 'Bookmarked'),
            Tab(text: 'Downloaded'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _AllBooksTab(),
          _BookmarkedTab(),
          _DownloadedTab(),
        ],
      ),
    );
  }
}

class _AllBooksTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return Column(
          children: [
            // Category filter
            _CategoryFilter(),
            
            // Books grid
            Expanded(
              child: provider.filteredSummaries.isEmpty
                  ? _EmptyState(
                      icon: Icons.library_books_outlined,
                      title: 'No books found',
                      message: 'Try adjusting your filters or search criteria.',
                    )
                  : _BooksGrid(summaries: provider.filteredSummaries),
            ),
          ],
        );
      },
    );
  }
}

class _BookmarkedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final bookmarked = provider.bookmarkedSummaries;
        
        if (bookmarked.isEmpty) {
          return _EmptyState(
            icon: Icons.bookmark_outline,
            title: 'No bookmarks yet',
            message: 'Bookmark summaries you want to read later.',
          );
        }
        
        return _BooksGrid(summaries: bookmarked);
      },
    );
  }
}

class _DownloadedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final downloaded = provider.downloadedSummaries;
        
        if (downloaded.isEmpty) {
          return _EmptyState(
            icon: Icons.cloud_download_outlined,
            title: 'No downloads yet',
            message: 'Download summaries to read offline.',
          );
        }
        
        return _BooksGrid(summaries: downloaded);
      },
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Categories',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: provider.categories.length,
                  itemBuilder: (context, index) {
                    final category = provider.categories[index];
                    final isSelected = provider.selectedCategory == category;
                    
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          provider.setSelectedCategory(category);
                        },
                        selectedColor: theme.colorScheme.primaryContainer,
                        backgroundColor: theme.colorScheme.surface,
                        side: BorderSide(
                          color: isSelected 
                              ? theme.colorScheme.primary 
                              : theme.colorScheme.outline,
                        ),
                        labelStyle: TextStyle(
                          color: isSelected 
                              ? theme.colorScheme.onPrimaryContainer 
                              : theme.colorScheme.onSurface,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BooksGrid extends StatelessWidget {
  final List summaries;

  const _BooksGrid({required this.summaries});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        padding: const EdgeInsets.only(bottom: 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          // Make cards a bit taller to prevent bottom overflow on dense content
          childAspectRatio: 0.60,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: summaries.length,
        itemBuilder: (context, index) {
          final summary = summaries[index];
          return SummaryCard(
            summary: summary,
            onTap: () => _navigateToSummary(context, summary.id),
          );
        },
      ),
    );
  }

  void _navigateToSummary(BuildContext context, String summaryId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SummaryDetailScreen(summaryId: summaryId),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}