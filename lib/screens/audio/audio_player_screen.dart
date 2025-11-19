import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/audio_provider.dart';
import '../../models/book_summary.dart';

class AudioPlayerScreen extends StatefulWidget {
  final BookSummary summary;

  const AudioPlayerScreen({
    super.key,
    required this.summary,
  });

  @override
  State<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends State<AudioPlayerScreen> {
  bool _isKeypointView = false;
  int _currentKeypointIndex = 0;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Auto-load audio when screen opens
      final audioProvider = context.read<AudioProvider>();
      audioProvider.loadAudio(widget.summary.id, widget.summary.audioUrl ?? '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Consumer<AudioProvider>(
          builder: (context, audioProvider, child) {
            return Column(
              children: [
                // Top section with close button and content
                Expanded(
                  flex: 6,
                  child: Stack(
                    children: [
                      // Close button
                      Positioned(
                        top: 8,
                        left: 16,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 28,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(alpha: 0.3),
                            padding: const EdgeInsets.all(8),
                          ),
                        ),
                      ),
                      
                      // Content based on view mode
                      Positioned.fill(
                        child: _isKeypointView ? _buildKeypointView() : _buildAudioPlayerView(),
                      ),
                    ],
                  ),
                ),
                
                // Bottom controls section
                Expanded(
                  flex: 4,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      children: [
                        if (!_isKeypointView) ...[
                          // Progress bar with time
                          Column(
                            children: [
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 4,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 8,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 16,
                                  ),
                                  activeTrackColor: theme.colorScheme.primary,
                                  inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
                                  thumbColor: theme.colorScheme.primary,
                                  overlayColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                                ),
                                child: Slider(
                                  value: audioProvider.progress.clamp(0.0, 1.0),
                                  onChanged: (value) {
                                    final position = Duration(
                                      milliseconds: (value * audioProvider.duration.inMilliseconds).round(),
                                    );
                                    audioProvider.seekTo(position);
                                  },
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      audioProvider.formattedPosition,
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      audioProvider.formattedDuration,
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Control buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              // Previous/Skip backward
                              _ControlButton(
                                icon: Icons.skip_previous,
                                size: 36,
                                onPressed: () {
                                  audioProvider.skipBackward(duration: const Duration(seconds: 30));
                                },
                              ),
                              
                              // Skip backward 15 seconds
                              _ControlButton(
                                icon: Icons.replay_5,
                                size: 32,
                                onPressed: () {
                                  audioProvider.skipBackward(duration: const Duration(seconds: 15));
                                },
                              ),
                              
                              // Play/Pause
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                                ),
                                child: IconButton(
                                  onPressed: () {
                                    if (audioProvider.isPlaying) {
                                      audioProvider.pause();
                                    } else {
                                      audioProvider.play();
                                    }
                                  },
                                  icon: audioProvider.isLoading
                                      ? const SizedBox(
                                          width: 32,
                                          height: 32,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 3,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : Icon(
                                          audioProvider.isPlaying 
                                              ? Icons.pause 
                                              : Icons.play_arrow,
                                          size: 48,
                                          color: Colors.white,
                                        ),
                                  padding: const EdgeInsets.all(16),
                                ),
                              ),
                              
                              // Skip forward 15 seconds
                              _ControlButton(
                                icon: Icons.forward_10,
                                size: 32,
                                onPressed: () {
                                  audioProvider.skipForward(duration: const Duration(seconds: 15));
                                },
                              ),
                              
                              // Next/Skip forward
                              _ControlButton(
                                icon: Icons.skip_next,
                                size: 36,
                                onPressed: () {
                                  audioProvider.skipForward(duration: const Duration(seconds: 30));
                                },
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Speed control and audio status
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  _showSpeedOptions(context, audioProvider);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[800],
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.grey[600]!,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${audioProvider.playbackSpeed}x',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.keyboard_arrow_down,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              if (audioProvider.isPlaying)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.orange[600],
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.volume_up,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Playing',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                        
                        // Add appropriate spacing
                        if (_isKeypointView)
                          const SizedBox(height: 8)
                        else  
                          const SizedBox(height: 20),
                        
                        // Bottom action buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Back to Summary button
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.grey[800],
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                },
                                icon: const Icon(
                                  Icons.menu,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                padding: const EdgeInsets.all(12),
                              ),
                            ),
                            
                            // Headphones button
                            Container(
                              decoration: BoxDecoration(
                                color: !_isKeypointView ? theme.colorScheme.primary : Colors.grey[800],
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _isKeypointView = false;
                                  });
                                },
                                icon: const Icon(
                                  Icons.headphones,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                padding: const EdgeInsets.all(12),
                              ),
                            ),
                          ],
                        ),
                        
                        // Add bottom safe area padding
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAudioPlayerView() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 50, 40, 20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(
            maxWidth: 280,
            maxHeight: 380,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 2/3,
              child: Image.network(
                widget.summary.coverImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.book,
                          size: 64,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            widget.summary.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypointView() {
    final theme = Theme.of(context);
    
    if (widget.summary.keypoints.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No keypoints available for this book.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // Ensure current index is within bounds
    if (_currentKeypointIndex >= widget.summary.keypoints.length) {
      _currentKeypointIndex = 0;
    }

    final currentKeypoint = widget.summary.keypoints[_currentKeypointIndex];
    final totalKeypoints = widget.summary.keypoints.length;

    return Consumer<AudioProvider>(
      builder: (context, audioProvider, child) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
          child: Column(
            children: [
              // Book cover (smaller in keypoint view)
              Container(
                width: 180,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    widget.summary.coverImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[800],
                        child: const Icon(
                          Icons.book,
                          size: 48,
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Keypoint indicator
              Text(
                'KEY POINT ${_currentKeypointIndex + 1} OF $totalKeypoints',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.2,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Keypoint content
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      currentKeypoint.summary,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        height: 1.6,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Audio progress bar (in keypoint view)
              Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 8,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 16,
                      ),
                      activeTrackColor: theme.colorScheme.primary,
                      inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
                      thumbColor: theme.colorScheme.primary,
                      overlayColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                    ),
                    child: Slider(
                      value: audioProvider.progress.clamp(0.0, 1.0),
                      onChanged: (value) {
                        final position = Duration(
                          milliseconds: (value * audioProvider.duration.inMilliseconds).round(),
                        );
                        audioProvider.seekTo(position);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          audioProvider.formattedPosition,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          audioProvider.formattedDuration,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Speed control in keypoint view
              GestureDetector(
                onTap: () {
                  _showSpeedOptions(context, audioProvider);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.grey[600]!,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '${audioProvider.playbackSpeed}x speed',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Audio control buttons (matching your reference image)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Skip backward
                  _ControlButton(
                    icon: Icons.skip_previous,
                    size: 30,
                    onPressed: () {
                      audioProvider.skipBackward(duration: const Duration(seconds: 30));
                    },
                  ),
                  
                  // Skip backward 5 seconds  
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: IconButton(
                      onPressed: () {
                        audioProvider.skipBackward(duration: const Duration(seconds: 5));
                      },
                      icon: const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.refresh,
                            size: 24,
                            color: Colors.white,
                          ),
                          Positioned(
                            child: Text(
                              '5',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(8),
                    ),
                  ),
                  
                  // Play/Pause
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () {
                        if (audioProvider.isPlaying) {
                          audioProvider.pause();
                        } else {
                          audioProvider.play();
                        }
                      },
                      icon: audioProvider.isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                              ),
                            )
                          : Icon(
                              audioProvider.isPlaying 
                                  ? Icons.pause 
                                  : Icons.play_arrow,
                              size: 32,
                              color: Colors.black,
                            ),
                      padding: const EdgeInsets.all(12),
                    ),
                  ),
                  
                  // Skip forward 10 seconds
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: IconButton(
                      onPressed: () {
                        audioProvider.skipForward(duration: const Duration(seconds: 10));
                      },
                      icon: const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.forward_30,
                            size: 24,
                            color: Colors.white,
                          ),
                          Positioned(
                            child: Text(
                              '10',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(8),
                    ),
                  ),
                  
                  // Skip forward
                  _ControlButton(
                    icon: Icons.skip_next,
                    size: 30,
                    onPressed: () {
                      audioProvider.skipForward(duration: const Duration(seconds: 30));
                    },
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _showSpeedOptions(BuildContext context, AudioProvider audioProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Playback Speed',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                children: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((speed) {
                  final isSelected = audioProvider.playbackSpeed == speed;
                  return FilterChip(
                    label: Text('${speed}x'),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        audioProvider.setPlaybackSpeed(speed);
                        Navigator.pop(context);
                      }
                    },
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                    backgroundColor: Colors.grey[800],
                    labelStyle: TextStyle(
                      color: isSelected ? Theme.of(context).colorScheme.primary : Colors.white,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    side: BorderSide(
                      color: isSelected 
                          ? Theme.of(context).colorScheme.primary 
                          : Colors.grey[600]!,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback? onPressed;

  const _ControlButton({
    required this.icon,
    required this.size,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(
        icon,
        size: size,
        color: Colors.white,
      ),
      padding: const EdgeInsets.all(12),
    );
  }
}