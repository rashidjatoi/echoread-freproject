import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/audio_provider.dart';

class AudioPlayerWidget extends StatelessWidget {
  final String summaryId;

  const AudioPlayerWidget({
    super.key,
    required this.summaryId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Consumer<AudioProvider>(
      builder: (context, audioProvider, child) {
        // Always initialize audio for this summary if not already loaded
        if (!audioProvider.isCurrentSummary(summaryId)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            audioProvider.loadAudio(summaryId, 'https://bawyrihyfrfowpqagrrw.supabase.co/storage/v1/object/public/audiobooks/64bc6b8e-3e5f-4ed2-9d15-f49303dcd1c8.mp3');
          });
        }
        
        final isCurrentSummary = audioProvider.isCurrentSummary(summaryId);
        
        // Show loading state only if we're truly loading and not ready
        if (!isCurrentSummary || (audioProvider.isLoading && audioProvider.duration.inMilliseconds == 0)) {
          return _LoadingState(theme: theme);
        }
        
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Progress bar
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
                    ),
                    child: Slider(
                      value: audioProvider.progress.clamp(0.0, 1.0),
                      onChanged: audioProvider.duration.inMilliseconds > 0 ? (value) {
                        final position = Duration(
                          milliseconds: (value * audioProvider.duration.inMilliseconds).round(),
                        );
                        audioProvider.seekTo(position);
                      } : null,
                      activeColor: theme.colorScheme.primary,
                      inactiveColor: theme.colorScheme.outline.withValues(alpha: 0.3),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        audioProvider.formattedPosition,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                      Text(
                        audioProvider.formattedDuration,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Control buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Skip backward
                  IconButton(
                    onPressed: audioProvider.duration.inMilliseconds > 0 ? () {
                      print('⏮️ Skip backward button pressed');
                      audioProvider.skipBackward();
                    } : null,
                    icon: const Icon(Icons.replay_10),
                    iconSize: 32,
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondaryContainer,
                      foregroundColor: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  
                  // Play/Pause
                  IconButton(
                    onPressed: audioProvider.duration.inMilliseconds > 0 ? () {
                      print('🎯 Play/Pause button pressed - isPlaying: ${audioProvider.isPlaying}, isLoading: ${audioProvider.isLoading}');
                      if (audioProvider.isPlaying) {
                        print('⏸️ Calling pause');
                        audioProvider.pause();
                      } else {
                        print('▶️ Calling play');
                        audioProvider.play();
                      }
                    } : null,
                    icon: (audioProvider.isLoading && audioProvider.duration.inMilliseconds == 0)
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                theme.colorScheme.onPrimary,
                              ),
                            ),
                          )
                        : Icon(
                            audioProvider.isPlaying 
                                ? Icons.pause 
                                : Icons.play_arrow,
                          ),
                    iconSize: 48,
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                  
                  // Skip forward
                  IconButton(
                    onPressed: audioProvider.duration.inMilliseconds > 0 ? () {
                      print('⏭️ Skip forward button pressed');
                      audioProvider.skipForward();
                    } : null,
                    icon: const Icon(Icons.forward_10),
                    iconSize: 32,
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondaryContainer,
                      foregroundColor: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Playback speed
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.speed,
                    size: 20,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Speed:',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Wrap(
                    spacing: 4,
                    children: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((speed) {
                      final isSelected = audioProvider.playbackSpeed == speed;
                      final isEnabled = audioProvider.duration.inMilliseconds > 0;
                      return GestureDetector(
                        onTap: isEnabled ? () {
                          print('🏃 Speed tap: $speed (current: ${audioProvider.playbackSpeed})');
                          audioProvider.setPlaybackSpeed(speed);
                        } : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected 
                                ? theme.colorScheme.primary 
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected 
                                  ? theme.colorScheme.primary 
                                  : theme.colorScheme.outline,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '${speed}x',
                            style: TextStyle(
                              color: !isEnabled 
                                  ? theme.colorScheme.onSurface.withValues(alpha: 0.4)
                                  : isSelected 
                                      ? theme.colorScheme.onPrimary 
                                      : theme.colorScheme.onSurface,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              
              // Error message
              if (audioProvider.error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 16,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          audioProvider.error!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: audioProvider.clearError,
                        icon: const Icon(Icons.close),
                        iconSize: 16,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LoadingState extends StatelessWidget {
  final ThemeData theme;

  const _LoadingState({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Progress bar placeholder
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          const SizedBox(height: 8),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '0:00',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              Text(
                '0:00',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Control buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                onPressed: null,
                icon: const Icon(Icons.replay_10),
                iconSize: 32,
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondaryContainer.withValues(alpha: 0.5),
                  foregroundColor: theme.colorScheme.onSecondaryContainer.withValues(alpha: 0.5),
                ),
              ),
              
              // Loading button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.colorScheme.onPrimary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
              
              IconButton(
                onPressed: null,
                icon: const Icon(Icons.forward_10),
                iconSize: 32,
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondaryContainer.withValues(alpha: 0.5),
                  foregroundColor: theme.colorScheme.onSecondaryContainer.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Text(
            'Loading audio...',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}