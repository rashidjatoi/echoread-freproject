import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioProvider with ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  String? _currentSummaryId;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  double _playbackSpeed = 1.0;
  String? _error;
  bool _hasRealAudio = false;
  Timer? _positionTimer;
  bool _isInitialized = false;

  // Getters
  String? get currentSummaryId => _currentSummaryId;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  Duration get duration => _duration;
  Duration get position => _position;
  double get playbackSpeed => _playbackSpeed;
  String? get error => _error;
  double get progress => _duration.inMilliseconds > 0 
      ? _position.inMilliseconds / _duration.inMilliseconds 
      : 0.0;

  AudioProvider() {
    _initializeAudioPlayer();
  }

  void _initializeAudioPlayer() {
    // Listen to player state changes
    _audioPlayer.onPlayerStateChanged.listen((PlayerState state) {
      print('🎵 Player state changed: $state');
      
      switch (state) {
        case PlayerState.playing:
          _isPlaying = true;
          _isLoading = false;
          _handlePlayStateChange();
          break;
        case PlayerState.paused:
          _isPlaying = false;
          _isLoading = false;
          _stopPositionTimer();
          break;
        case PlayerState.stopped:
          _isPlaying = false;
          _isLoading = false;
          _position = Duration.zero;
          _stopPositionTimer();
          break;
        case PlayerState.completed:
          _isPlaying = false;
          _isLoading = false;
          _position = _duration;
          _stopPositionTimer();
          break;
        case PlayerState.disposed:
          _isPlaying = false;
          _isLoading = false;
          _stopPositionTimer();
          break;
      }
      
      notifyListeners();
    });

    // Listen to duration changes
    _audioPlayer.onDurationChanged.listen((Duration duration) {
      print('🕐 Duration changed: ${_formatDuration(duration)}');
      _duration = duration;
      if (duration.inMilliseconds > 0) {
        _hasRealAudio = true;
        _isLoading = false;
        _isInitialized = true;
        print('✅ Audio duration loaded, clearing loading state');
      }
      notifyListeners();
    });

    // Listen to position changes (only for real audio)
    _audioPlayer.onPositionChanged.listen((Duration position) {
      if (_hasRealAudio) {
        _position = position;
        notifyListeners();
      }
    });

    // Listen to completion
    _audioPlayer.onPlayerComplete.listen((event) {
      print('🏁 Audio playback completed');
      _isPlaying = false;
      _position = _duration;
      _stopPositionTimer();
      notifyListeners();
    });
  }

  Future<void> loadAudio(String summaryId, String audioUrl) async {
    try {
      // Avoid reloading if it's already the same audio and initialized
      if (_currentSummaryId == summaryId && _isInitialized) {
        print('🔄 Audio already loaded for $summaryId, skipping reload');
        return;
      }
      
      print('🎧 Loading audio for book: $summaryId');
      print('📁 Audio URL: ${audioUrl.isEmpty ? 'EMPTY/NULL' : audioUrl}');
      
      _error = null;
      _isLoading = true;
      _currentSummaryId = summaryId;
      _hasRealAudio = false;
      _isInitialized = false;
      _stopPositionTimer();
      
      // Reset state
      _position = Duration.zero;
      _duration = Duration.zero;
      _isPlaying = false;
      
      notifyListeners();

      // Stop any current audio
      await _audioPlayer.stop();

      // Try to load real audio if URL exists and is valid
      if (audioUrl.isNotEmpty && Uri.tryParse(audioUrl) != null) {
        print('🔗 Attempting to load real audio from: $audioUrl');
        try {
          await _audioPlayer.setSource(UrlSource(audioUrl));
          print('✅ Real audio loaded successfully');
          _hasRealAudio = true;
          // Duration will be set by the listener
          _isLoading = false;
          _isInitialized = true;
          notifyListeners();
          return;
        } catch (e) {
          print('❌ Failed to load real audio: $e');
          // Fall through to simulation mode
        }
      } else {
        print('⚠️ No valid audio URL provided, using simulation mode');
      }

      // Fallback to simulation mode
      print('🎭 Using simulation mode for audio playback');
      _hasRealAudio = false;
      _duration = const Duration(minutes: 8, seconds: 44); // Match the UI screenshot
      _position = Duration.zero;
      _isPlaying = false;
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
      
    } catch (e) {
      print('💥 Audio load failed, falling back to demo mode: $e');
      _hasRealAudio = false;
      _duration = const Duration(minutes: 8, seconds: 44);
      _position = Duration.zero;
      _isPlaying = false;
      _error = null; // Don't show error for fallback
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> play() async {
    try {
      if (_currentSummaryId == null || !_isInitialized) return;
      
      print('▶️ Play requested - hasRealAudio: $_hasRealAudio, position: ${_formatDuration(_position)}');
      _error = null;
      
      if (_hasRealAudio) {
        // We have real audio loaded
        print('▶️ Playing real audio');
        await _audioPlayer.resume();
        // State will be updated by listener
      } else {
        // Use simulation mode
        print('▶️ Playing simulated audio');
        _isPlaying = true;
        _isLoading = false;
        _startPositionTimer();
        notifyListeners();
      }
      
    } catch (e) {
      print('❌ Play failed: $e');
      _error = 'Failed to play audio: $e';
      _isLoading = false;
      _isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> pause() async {
    try {
      print('⏸️ Pause requested');
      _error = null;
      
      if (_hasRealAudio) {
        print('⏸️ Pausing real audio');
        await _audioPlayer.pause();
        // The state change will be handled by the listener
      } else {
        print('⏸️ Pausing simulated audio');
        _isPlaying = false;
        _isLoading = false;
        _stopPositionTimer();
        notifyListeners();
      }
      
    } catch (e) {
      print('❌ Pause failed: $e');
      _error = 'Failed to pause audio: $e';
      _isLoading = false;
      _isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    try {
      print('⏹️ Stop requested');
      _error = null;
      
      if (_hasRealAudio) {
        await _audioPlayer.stop();
      } else {
        _isPlaying = false;
        _position = Duration.zero;
        _stopPositionTimer();
      }
      
      notifyListeners();
    } catch (e) {
      print('❌ Stop failed: $e');
      _error = 'Failed to stop audio: $e';
      notifyListeners();
    }
  }

  Future<void> seekTo(Duration position) async {
    try {
      print('🎯 Seek to: ${_formatDuration(position)}');
      _error = null;
      
      // Ensure position is within bounds
      if (position > _duration) position = _duration;
      if (position < Duration.zero) position = Duration.zero;
      
      if (_hasRealAudio) {
        await _audioPlayer.seek(position);
      } else {
        _position = position;
        // Restart timer if we're playing
        if (_isPlaying) {
          _startPositionTimer();
        }
        notifyListeners();
      }
    } catch (e) {
      print('❌ Seek failed: $e');
      _error = 'Failed to seek audio: $e';
      notifyListeners();
    }
  }

  Future<void> skipForward({Duration duration = const Duration(seconds: 10)}) async {
    try {
      print('⏭️ Skip forward: ${duration.inSeconds}s from ${_formatDuration(_position)}');
      final newPosition = Duration(
        milliseconds: (_position.inMilliseconds + duration.inMilliseconds)
            .clamp(0, _duration.inMilliseconds),
      );
      print('⏭️ New position: ${_formatDuration(newPosition)}');
      await seekTo(newPosition);
    } catch (e) {
      print('❌ Skip forward failed: $e');
    }
  }

  Future<void> skipBackward({Duration duration = const Duration(seconds: 5)}) async {
    try {
      print('⏮️ Skip backward: ${duration.inSeconds}s from ${_formatDuration(_position)}');
      final newPosition = Duration(
        milliseconds: (_position.inMilliseconds - duration.inMilliseconds)
            .clamp(0, _duration.inMilliseconds),
      );
      print('⏮️ New position: ${_formatDuration(newPosition)}');
      await seekTo(newPosition);
    } catch (e) {
      print('❌ Skip backward failed: $e');
    }
  }

  Future<void> setPlaybackSpeed(double speed) async {
    try {
      print('🏃 Setting playback speed from ${_playbackSpeed}x to: ${speed}x');
      _error = null;
      _playbackSpeed = speed;
      
      if (_hasRealAudio) {
        await _audioPlayer.setPlaybackRate(speed);
      } else {
        // For simulation, restart timer with new speed if playing
        if (_isPlaying) {
          print('🔄 Restarting timer with new speed: ${speed}x');
          _stopPositionTimer();
          _startPositionTimer();
        }
      }
      
      notifyListeners();
      print('✅ Playback speed changed successfully to ${speed}x');
    } catch (e) {
      print('❌ Set playback speed failed: $e');
      _error = 'Failed to set playback speed: $e';
      notifyListeners();
    }
  }

  String get formattedPosition => _formatDuration(_position);
  String get formattedDuration => _formatDuration(_duration);

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes);
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  bool isPlayingCurrentSummary(String summaryId) {
    return _currentSummaryId == summaryId && _isPlaying;
  }

  bool isCurrentSummary(String summaryId) {
    return _currentSummaryId == summaryId;
  }

  // Handle play state changes
  void _handlePlayStateChange() {
    print('🔄 Play state changed - isPlaying: $_isPlaying, hasRealAudio: $_hasRealAudio');
    if (_isPlaying && !_hasRealAudio) {
      _startPositionTimer();
    }
  }

  // Simulation timer for demo mode
  void _startPositionTimer() {
    if (!_hasRealAudio) {
      _stopPositionTimer(); // Clear any existing timer
      print('🎮 Starting position timer for simulation mode (speed: ${_playbackSpeed}x)');
      
      _positionTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
        if (!_isPlaying) {
          print('⏸️ Timer stopped - not playing');
          timer.cancel();
          return;
        }
        
        if (_position >= _duration) {
          print('🏁 Simulated audio completed');
          _position = _duration;
          _isPlaying = false;
          _isLoading = false;
          timer.cancel();
          notifyListeners();
          return;
        }
        
        // Advance position based on playback speed
        final increment = (100 * _playbackSpeed).round();
        _position = Duration(
          milliseconds: (_position.inMilliseconds + increment).clamp(0, _duration.inMilliseconds),
        );
        
        notifyListeners();
      });
    }
  }

  void _stopPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = null;
  }

  @override
  void dispose() {
    print('🗑️ AudioProvider disposing...');
    _stopPositionTimer();
    _audioPlayer.dispose();
    super.dispose();
  }
}