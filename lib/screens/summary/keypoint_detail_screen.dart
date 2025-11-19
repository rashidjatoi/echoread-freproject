import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/providers/audio_provider.dart';
import '../audio/audio_player_screen.dart';

class KeypointDetailScreen extends StatefulWidget {
  final String summaryId;
  final int keypointIndex;

  const KeypointDetailScreen({
    super.key,
    required this.summaryId,
    required this.keypointIndex,
  });

  @override
  State<KeypointDetailScreen> createState() => _KeypointDetailScreenState();
}

class _KeypointDetailScreenState extends State<KeypointDetailScreen> {
  double _fontSize = 16.0;

  void _showKeypointsList(BuildContext context, summary) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _KeypointsListSheet(
        summary: summary,
        currentIndex: widget.keypointIndex,
        onKeypointSelected: (index) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => KeypointDetailScreen(
                summaryId: widget.summaryId,
                keypointIndex: index,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final summary = appProvider.getSummaryById(widget.summaryId);
        
        if (summary == null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
              title: const Text('Key Point not found'),
            ),
            body: const Center(
              child: Text('This key point could not be found.'),
            ),
          );
        }

        // Use keypoints if available, otherwise use keyInsights
        final keypoints = summary.keypoints.isNotEmpty ? summary.keypoints : null;
        final keyInsights = summary.keyInsights;
        
        // Debug logging
        print('🔍 KeypointDetailScreen Debug:');
        print('   Book: ${summary.title}');
        print('   Keypoints count: ${keypoints?.length ?? 0}');
        print('   KeyInsights count: ${keyInsights.length}');
        print('   Using keypoints: ${keypoints != null}');
        if (keypoints != null) {
          for (int i = 0; i < keypoints.length; i++) {
            print('   Keypoint $i: ${keypoints[i].title} (order: ${keypoints[i].orderIndex})');
          }
        }
        
        // Check bounds
        final totalCount = keypoints?.length ?? keyInsights.length;
        if (widget.keypointIndex >= totalCount) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
              title: const Text('Key Point not found'),
            ),
            body: const Center(
              child: Text('This key point could not be found.'),
            ),
          );
        }

        // Get the current keypoint data
        final keypointTitle = keypoints?[widget.keypointIndex].title ?? keyInsights[widget.keypointIndex];
        final keypointContent = keypoints?[widget.keypointIndex].content ?? _generateKeypointContent(keypointTitle);

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
            title: Text(
              summary.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              IconButton(
                onPressed: () => _showKeypointsList(context, summary),
                icon: const Icon(Icons.list),
                tooltip: 'All Key Points',
              ),
              IconButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (context) => _FontSizeSheet(
                      fontSize: _fontSize,
                      onChanged: (value) {
                        setState(() {
                          _fontSize = value;
                        });
                      },
                    ),
                  );
                },
                icon: const Icon(Icons.text_fields),
                tooltip: 'Font Size',
              ),
            ],
            backgroundColor: theme.scaffoldBackgroundColor,
            elevation: 0,
          ),
          body: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main keypoint title
                    Text(
                      keypointTitle,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    
                    const SizedBox(height: 32),
                    
                    // Detailed content
                    Text(
                      keypointContent,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: _fontSize,
                        height: 1.6,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Fixed bottom buttons
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border(
                      top: BorderSide(
                        color: theme.colorScheme.outline.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: Icon(
                            Icons.list,
                            color: theme.colorScheme.primary,
                          ),
                          label: Text(
                            'Read',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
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
                            color: theme.colorScheme.onPrimary,
                          ),
                          label: Text(
                            'Listen',
                            style: TextStyle(
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _generateKeypointContent(String title) {
    return '''In today's business world, an essential requirement for success is understanding and applying core principles like this one. Practicing it daily such that it becomes a habit can empower you to succeed.

From this understanding, you move to being more aware of the things around you, such as the happenings at the office, how your career is moving, and the state of your family life.

This could be your superpower if you invest your time in cultivating it. And gladly, the ultimate goal of this summary is to help you do just that.

In the following pages, you'll be learning the secrets of successful people. Indeed, there is so much under the subject of success, so much that many of them are just basically related tactics which you can use to define and shape your path towards success.''';
  }
}

class _KeypointsListSheet extends StatelessWidget {
  final dynamic summary;
  final int currentIndex;
  final Function(int) onKeypointSelected;

  const _KeypointsListSheet({
    required this.summary,
    required this.currentIndex,
    required this.onKeypointSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keypoints = summary.keypoints.isNotEmpty ? summary.keypoints : null;
    final keyInsights = summary.keyInsights;
    final totalCount = keypoints?.length ?? keyInsights.length;
    
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.outline.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Key points',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${currentIndex + 1} of $totalCount',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          
          // Keypoints list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: totalCount,
              itemBuilder: (context, index) {
                final title = keypoints?[index].title ?? keyInsights[index];
                final isCurrentIndex = index == currentIndex;
                
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    if (index != currentIndex) {
                      onKeypointSelected(index);
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isCurrentIndex 
                          ? theme.colorScheme.primary.withValues(alpha: 0.1)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isCurrentIndex 
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline.withValues(alpha: 0.2),
                        width: isCurrentIndex ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isCurrentIndex 
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              (index + 1).toString(),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: isCurrentIndex 
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: isCurrentIndex ? FontWeight.w600 : FontWeight.normal,
                              color: isCurrentIndex 
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurface.withValues(alpha: 0.8),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isCurrentIndex)
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: theme.colorScheme.outline.withValues(alpha: 0.5),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FontSizeSheet extends StatelessWidget {
  final double fontSize;
  final ValueChanged<double> onChanged;

  const _FontSizeSheet({
    required this.fontSize,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.outline.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          Text(
            'Font Size',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'A',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              Expanded(
                child: Slider(
                  value: fontSize,
                  min: 12,
                  max: 24,
                  divisions: 6,
                  onChanged: onChanged,
                ),
              ),
              Text(
                'A',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Preview text at ${fontSize.round()}sp',
            style: TextStyle(
              fontSize: fontSize,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}