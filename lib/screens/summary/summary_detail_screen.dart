import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/providers/audio_provider.dart';
import 'package:echoread/models/book_summary.dart';
import '../audio/audio_player_screen.dart';
import 'keypoint_detail_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:echoread/config/app_config.dart';

class SummaryDetailScreen extends StatefulWidget {
  final String summaryId;

  const SummaryDetailScreen({
    super.key,
    required this.summaryId,
  });

  @override
  State<SummaryDetailScreen> createState() => _SummaryDetailScreenState();
}

class _SummaryDetailScreenState extends State<SummaryDetailScreen> {
  Future<BookSummary?>? _summaryFuture;
  
  @override
  void initState() {
    super.initState();
    _loadSummary();
  }
  
  void _loadSummary() {
    final appProvider = context.read<AppProvider>();
    _summaryFuture = appProvider.getSummaryByIdAsync(widget.summaryId);
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        return FutureBuilder<BookSummary?>(
          future: _summaryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Scaffold(
                appBar: AppBar(title: const Text('Loading...')),
                body: const Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              print('❌ FutureBuilder error: ${snapshot.error}');
              return Scaffold(
                appBar: AppBar(title: const Text('Error')),
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Error loading summary: ${snapshot.error}'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final summary = snapshot.data;
            if (summary == null) {
              return Scaffold(
                appBar: AppBar(title: const Text('Summary not found')),
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.book_outlined, size: 64),
                      const SizedBox(height: 16),
                      const Text('This summary could not be found.'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
                ),
              );
            }

            // Debug logging
            print('📚 Summary loaded: ${summary.title}');
            print('📝 KeyInsights count: ${summary.keyInsights.length}');
            print('🔑 Keypoints count: ${summary.keypoints.length}');
            print('📄 Description: ${summary.description.length > 0 ? 'Has description' : 'No description'}');
            print('🎯 What\'s inside count: ${summary.whatsInside.length}');
            print('🎓 You\'ll learn count: ${summary.youllLearn.length}');
            // Debug the actual content
            if (summary.whatsInside.isNotEmpty) {
              print('🔍 What\'s inside content: "${summary.whatsInside.first}"');
            }
            if (summary.youllLearn.isNotEmpty) {
              print('🔍 You\'ll learn content: "${summary.youllLearn.first}"');
            }

        try {
          return Scaffold(
          appBar: AppBar(
            title: Text(summary.title),
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                          // Book cover
                          Center(
                            child: Container(
                              width: 200,
                              height: 280,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: summary.coverImageUrl.isNotEmpty 
                                    ? Image.network(
                                        summary.coverImageUrlVersioned,
                                        fit: BoxFit.cover,
                                        loadingBuilder: (context, child, loadingProgress) {
                                          if (loadingProgress == null) return child;
                                          return Container(
                                            color: theme.colorScheme.primaryContainer,
                                            child: const Center(child: CircularProgressIndicator()),
                                          );
                                        },
                                        errorBuilder: (context, error, stackTrace) {
                                          print('🖼️ Image load error: $error');
                                          return Container(
                                            color: theme.colorScheme.primaryContainer,
                                            child: Icon(
                                              Icons.auto_stories,
                                              size: 80,
                                              color: theme.colorScheme.onPrimaryContainer,
                                            ),
                                          );
                                        },
                                      )
                                    : Container(
                                        color: theme.colorScheme.primaryContainer,
                                        child: Icon(
                                          Icons.auto_stories,
                                          size: 80,
                                          color: theme.colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          
                          const SizedBox(height: 24),
                          
                          // Book title and author
                          Text(
                            summary.title,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          
                          const SizedBox(height: 8),
                          
                          Text(
                            'by ${summary.author}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          
                          const SizedBox(height: 24),
                          
                          // Rating and reading time
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    summary.rating.toString(),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 16),
                              Row(
                                children: [
                                  Icon(
                                    Icons.schedule,
                                    color: theme.colorScheme.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${summary.readingTimeMinutes} min read',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 32),
                          
                          // What's inside section (if available)
                          if (summary.whatsInside.isNotEmpty) ...[
                            _SectionTitle(title: "What's inside:"),
                            const SizedBox(height: 12),
                            ...summary.whatsInside.map((text) => _PlainTextPoint(text: text)),
                            const SizedBox(height: 24),
                          ],
                          
                          // You'll learn section (if available)
                          if (summary.youllLearn.isNotEmpty) ...[
                            _SectionTitle(title: "You'll learn:"),
                            const SizedBox(height: 12),
                            ...summary.youllLearn.map((text) => _PlainTextPoint(text: text)),
                            const SizedBox(height: 24),
                          ],
                          
                          // Key points section (use keypoints first, then fall back to keyInsights)
                          if (summary.keypoints.isNotEmpty) ...[
                            _SectionTitle(title: "Key points:"),
                            const SizedBox(height: 12),
                            ...summary.keypoints.asMap().entries.map((entry) {
                              final index = entry.key;
                              final keypoint = entry.value;
                              
                              return _ClickableKeyPoint(
                                number: index + 1,
                                text: keypoint.title,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => KeypointDetailScreen(
                                        summaryId: widget.summaryId,
                                        keypointIndex: index,
                                      ),
                                    ),
                                  );
                                },
                              );
                            }),
                            const SizedBox(height: 24),
                          ] else if (summary.keyInsights.isNotEmpty) ...[
                            _SectionTitle(title: "Key points:"),
                            const SizedBox(height: 12),
                            ...summary.keyInsights.asMap().entries.map((entry) {
                              final index = entry.key;
                              final insight = entry.value;
                              
                              return _ClickableKeyPoint(
                                number: index + 1,
                                text: insight,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => KeypointDetailScreen(
                                        summaryId: widget.summaryId,
                                        keypointIndex: index,
                                      ),
                                    ),
                                  );
                                },
                              );
                            }),
                            const SizedBox(height: 24),
                          ],
                          
                          // About the author (only show if aboutAuthor is available)
                          if (summary.aboutAuthor.isNotEmpty) ...[
                            _SectionTitle(title: "About the Author: ${summary.author}"),
                            const SizedBox(height: 12),
                            Text(
                              summary.aboutAuthor,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.5,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                          
                          const SizedBox(height: 32),
                          
                          // Get the full book button
                          SizedBox(
                            width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _launchBookStore(summary),
                              icon: Icon(
                                Icons.shopping_cart_outlined,
                                color: theme.colorScheme.primary,
                              ),
                              label: Text(
                                'Dapetin buku lengkapnya',
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                side: BorderSide(
                                  color: theme.colorScheme.primary,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          
                          const SizedBox(height: 24),
                          
                          // Explore categories
                          _SectionTitle(title: "Explore categories:"),
                          const SizedBox(height: 12),
                          _CategoryChips(),
              ],
            ),
          ),
          
          // Fixed bottom overlay with Read and Listen buttons
          bottomNavigationBar: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // Navigate to first keypoint
                        if (summary.keypoints.isNotEmpty || summary.keyInsights.isNotEmpty) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => KeypointDetailScreen(
                                summaryId: widget.summaryId,
                                keypointIndex: 0,
                              ),
                            ),
                          );
                        }
                      },
                      icon: Icon(
                        Icons.article_outlined,
                        color: Colors.grey[600],
                      ),
                      label: Text(
                        'Baca',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        print('🎵 Listen button pressed for: ${summary.title}');
                        print('📁 Summary audioUrl: ${summary.audioUrl ?? 'NULL/EMPTY'}');
                        final audioProvider = context.read<AudioProvider>();
                        audioProvider.loadAudio(summary.id, summary.audioUrl ?? '');
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => AudioPlayerScreen(summary: summary),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.headphones,
                        color: Colors.white,
                      ),
                      label: Text(
                        'Dengerin',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        } catch (e, stackTrace) {
          print('❌ Error rendering summary detail screen: $e');
          print('📍 Stack trace: $stackTrace');
          return Scaffold(
            appBar: AppBar(title: const Text('Error')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error rendering UI: $e'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          );
        }
          },
        );
      },
    );
  }

  void _launchBookStore(BookSummary summary) async {
    try {
      // Prefer per-book field; fall back to AppConfig map for older data
      final fieldLink = summary.affiliateLink?.trim();
      final fallback = AppConfig.affiliateLinksByBookId[summary.id]?.trim();
      final link = (fieldLink != null && fieldLink.isNotEmpty) ? fieldLink : fallback;
      if (link == null || link.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Link belum tersedia untuk buku ini.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final uri = Uri.tryParse(link);
      if (uri == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Link tidak valid. Periksa link di admin edit buku.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final can = await canLaunchUrl(uri);
      if (!can) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka link pada perangkat ini.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka link: $e'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.onSurface,
      ),
    );
  }
}

class _PlainTextPoint extends StatelessWidget {
  final String text;

  const _PlainTextPoint({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Check if the text contains numbered points or looks like it should be formatted as a list
    bool hasNumberedPoints = text.contains(RegExp(r'\d+\.\s+'));
    bool hasNewlines = text.contains('\n');
    
    if (hasNumberedPoints || hasNewlines) {
      // Split the text into lines and format as a list
      List<String> lines = text.split('\n').where((line) => line.trim().isNotEmpty).toList();
      
      // If we only have one line but it contains numbered points, try to split by numbers
      if (lines.length == 1 && hasNumberedPoints) {
        String singleLine = lines[0];
        lines = [];
        
        // Split by numbered points (1. 2. 3. etc.)
        List<RegExpMatch> matches = RegExp(r'(\d+\.\s+)').allMatches(singleLine).toList();
        
        for (int i = 0; i < matches.length; i++) {
          int start = matches[i].start;
          int end = (i < matches.length - 1) ? matches[i + 1].start : singleLine.length;
          String point = singleLine.substring(start, end).trim();
          if (point.isNotEmpty) {
            lines.add(point);
          }
        }
      }
      
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines.map((line) {
          String cleanLine = line.trim();
          
          // Extract number if present
          RegExpMatch? numberMatch = RegExp(r'^(\d+)\.\s*').firstMatch(cleanLine);
          String pointText = cleanLine;
          int? pointNumber;
          
          if (numberMatch != null) {
            pointNumber = int.tryParse(numberMatch.group(1) ?? '');
            pointText = cleanLine.substring(numberMatch.end);
          } else {
            // Remove other bullet point markers
            pointText = pointText.replaceAll(RegExp(r'^[•●○◦▪▫■□‣⁃⦿⦾⁌⁍◈◇◆◯◉⦁\-\*\+]\s*'), '');
          }
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (pointNumber != null) ...[
                  Container(
                    width: 24,
                    height: 24,
                    margin: const EdgeInsets.only(right: 12, top: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        pointNumber.toString(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 12, top: 8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
                Expanded(
                  child: Text(
                    pointText,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      );
    } else {
      // Simple text without formatting
      String cleanText = text.trim();
      
      // Clean up basic formatting
      cleanText = cleanText.replaceAll(RegExp(r'\s+'), ' ');
      
      if (cleanText.isEmpty) {
        return const SizedBox.shrink();
      }
      
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          cleanText,
          style: theme.textTheme.bodyMedium?.copyWith(
            height: 1.6,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
      );
    }
  }
}

class _ClickableKeyPoint extends StatelessWidget {
  final int number;
  final String text;
  final VoidCallback onTap;

  const _ClickableKeyPoint({
    required this.number,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 24,
              height: 24,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  number.toString(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = [
      'Self-help',
      'Business',
      'Psychology',
      'Leadership',
    ];
    
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: categories.map((category) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.secondary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.category_outlined,
                size: 16,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: 6),
              Text(
                category,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}