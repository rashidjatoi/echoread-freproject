import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/models/book_summary.dart';
import 'package:echoread/providers/app_provider.dart';

class SummaryCard extends StatelessWidget {
  final BookSummary summary;
  final VoidCallback onTap;
  final bool showDetails;
  // Whether to show the category chip under rating/time.
  // Hidden by default to avoid overflow in tight grid layouts.
  final bool showCategoryChip;
  // Whether to show top-right badges like PRO / Bestseller.
  // Some screens (e.g., category listing) may prefer a cleaner card.
  final bool showBadges;
  // Whether to show the meta row (rating and reading time) under author.
  // Enabled by default; can be disabled for tight spaces like recommendations.
  final bool showMetaRow;

  const SummaryCard({
    super.key,
    required this.summary,
    required this.onTap,
    this.showDetails = true,
    this.showCategoryChip = false,
    this.showBadges = true,
    this.showMetaRow = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  color: theme.colorScheme.primaryContainer,
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: Stack(
                    children: [
                      // Cover image
                      Image.network(
                        summary.coverImageUrlVersioned,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: double.infinity,
                            height: double.infinity,
                            color: theme.colorScheme.primaryContainer,
                            child: Icon(
                              Icons.auto_stories,
                              color: theme.colorScheme.onPrimaryContainer,
                              size: 56,
                            ),
                          );
                        },
                      ),
                      
                      // Badges (PRO, Bestseller ID, Bestseller Amazon)
                      if (showBadges)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (summary.isPremium)
                                _BadgeChip(
                                  label: 'PRO',
                                  backgroundColor: Colors.amber,
                                  textColor: Colors.black,
                                ),
                              if (summary.isBestSellerIndonesia)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: _BadgeChip(
                                    label: 'Bestseller Indonesia',
                                    backgroundColor: Colors.blue,
                                    textColor: Colors.white,
                                  ),
                                ),
                              if (summary.isBestSellerAmazon)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: _BadgeChip(
                                    label: 'Bestseller Amazon',
                                    backgroundColor: Colors.deepPurple,
                                    textColor: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      
                      // Bookmark button
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Consumer<AppProvider>(
                          builder: (context, provider, child) {
                            final isBookmarked = provider.isBookmarked(summary.id);
                            return IconButton(
                              onPressed: () => provider.toggleBookmark(summary.id),
                              icon: Icon(
                                isBookmarked 
                                    ? Icons.bookmark 
                                    : Icons.bookmark_outline,
                                color: isBookmarked 
                                    ? theme.colorScheme.primary 
                                    : Colors.white,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black.withValues(alpha: 0.3),
                                padding: const EdgeInsets.all(4),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            if (showDetails)
              // Content
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        summary.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      
                      const SizedBox(height: 4),
                      
                      // Author
                      Text(
                        summary.author,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      
                      const Spacer(),
                      
                      // Rating and reading time
                      if (showMetaRow)
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              size: 14,
                              color: Colors.amber,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              summary.rating.toString(),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.schedule,
                              size: 14,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${summary.readingTimeMinutes}m',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      
                      if (showCategoryChip) ...[
                        const SizedBox(height: 8),
                        
                        // Category chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            summary.category,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _BadgeChip({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
      ),
    );
  }
}
