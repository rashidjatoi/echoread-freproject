import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:echoread/models/book_summary.dart';
import 'package:echoread/models/keypoint.dart';
import 'package:echoread/services/book_content_service.dart';
import 'package:echoread/services/file_upload_service.dart';
import 'package:echoread/providers/auth_provider.dart';
import 'package:echoread/screens/admin/admin_login_screen.dart';
import 'package:echoread/supabase/supabase_config.dart';
import 'package:echoread/supabase/echoread_service.dart';
import '../../app_theme_helper.dart';
import 'package:echoread/config/app_config.dart';

class BookUploadScreen extends StatefulWidget {
  final BookSummary? existingBook;

  const BookUploadScreen({super.key, this.existingBook});

  @override
  State<BookUploadScreen> createState() => _BookUploadScreenState();
}

// Custom formatter for preserving line breaks and formatting from clipboard
class _PreserveFormatTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // If this is a paste operation (significant text change), handle formatting
    if (newValue.text.length > oldValue.text.length + 1) {
      return _handlePastedText(oldValue, newValue);
    }

    // For regular typing, minimal formatting
    return newValue;
  }

  TextEditingValue _handlePastedText(
      TextEditingValue oldValue, TextEditingValue newValue) {
    // Preserve paragraph spacing from Microsoft Word paste operations
    String cleanText = newValue.text
        // Normalize different line break formats
        .replaceAll(RegExp(r'\r\n'), '\n') // Windows line breaks
        .replaceAll(RegExp(r'\r'), '\n') // Mac line breaks

        // Convert tabs to spaces but preserve formatting
        .replaceAll(RegExp(r'\t'),
            '    ') // Replace tabs with 4 spaces for better alignment

        // Preserve Word paragraph spacing - key improvement
        // Word often uses single newlines that should become double newlines for paragraphs
        .replaceAll(RegExp(r'([.!?])\n(?![•\-\d])'),
            r'$1' '\n\n') // Add double newline after sentences
        .replaceAll(
            RegExp(r'([a-zA-Z])\n([A-Z])'),
            r'$1'
            '\n\n'
            r'$2') // Add spacing between paragraphs starting with capitals

        // Preserve intentional paragraph breaks and normalize multiple breaks
        .replaceAll(RegExp(r'\n[ \t]*\n'),
            '\n\n') // Ensure clean double newlines for paragraphs
        .replaceAll(RegExp(r'\n{4,}'),
            '\n\n\n') // Allow max 3 newlines for section breaks

        // Handle bullet points and lists better
        .replaceAll(RegExp(r'\n([•\-\*]\s)'),
            '\n\n' r'$1') // Add spacing before bullet points
        .replaceAll(RegExp(r'\n(\d+\.\s)'),
            '\n\n' r'$1') // Add spacing before numbered lists

        // Clean up each line while preserving intentional spacing
        .split('\n')
        .map((line) {
          // Only trim trailing spaces, keep leading spaces for indentation
          return line.replaceAll(RegExp(r'[ \t]+$'), '');
        })
        .join('\n')

        // Final cleanup - remove only excessive leading/trailing newlines
        .replaceAll(RegExp(r'^\n{2,}'), '\n') // Max 1 leading newline
        .replaceAll(RegExp(r'\n{2,}$'), '\n'); // Max 1 trailing newline

    return TextEditingValue(
      text: cleanText,
      selection: TextSelection.collapsed(offset: cleanText.length),
    );
  }
}

// Custom TextFormField that handles Word paste operations better
class _WordPasteTextFormField extends StatelessWidget {
  final TextEditingController? controller;
  final String? initialValue;
  final InputDecoration decoration;
  final int? maxLines;
  final int? minLines;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final ScrollController? scrollController;

  const _WordPasteTextFormField({
    this.controller,
    this.initialValue,
    required this.decoration,
    this.maxLines,
    this.minLines,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.done,
    this.validator,
    this.onChanged,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      decoration: decoration.copyWith(
        helperMaxLines: 2,
        counterText: '', // Remove character counter for cleaner look
      ),
      maxLines: maxLines,
      minLines: minLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      enableInteractiveSelection: true,
      textCapitalization: TextCapitalization.sentences,
      scrollController: scrollController,
      validator: validator,
      onChanged: onChanged,
      textAlignVertical: TextAlignVertical
          .top, // Align text to top for better multiline experience
      inputFormatters: [_PreserveFormatTextInputFormatter()],
      contextMenuBuilder: (context, editableTextState) {
        return AdaptiveTextSelectionToolbar.buttonItems(
          anchors: editableTextState.contextMenuAnchors,
          buttonItems: [
            ...editableTextState.contextMenuButtonItems,
            ContextMenuButtonItem(
              label: 'Paste & Format',
              onPressed: () async {
                final data = await Clipboard.getData('text/plain');
                if (data?.text != null) {
                  final currentValue = editableTextState.textEditingValue;
                  final newText = _formatPastedText(data!.text!);

                  final newValue = TextEditingValue(
                    text: currentValue.text.replaceRange(
                      currentValue.selection.start,
                      currentValue.selection.end,
                      newText,
                    ),
                    selection: TextSelection.collapsed(
                      offset: currentValue.selection.start + newText.length,
                    ),
                  );

                  editableTextState.userUpdateTextEditingValue(
                      newValue, SelectionChangedCause.keyboard);
                }
                ContextMenuController.removeAny();
              },
            ),
          ],
        );
      },
    );
  }

  String _formatPastedText(String text) {
    return text
        // Normalize different line break formats
        .replaceAll(RegExp(r'\r\n'), '\n')
        .replaceAll(RegExp(r'\r'), '\n')

        // Convert tabs to spaces
        .replaceAll(RegExp(r'\t'), '    ')

        // Preserve Word paragraph spacing
        .replaceAll(RegExp(r'([.!?])\n(?![•\-\d])'), r'$1' '\n\n')
        .replaceAll(RegExp(r'([a-zA-Z])\n([A-Z])'), r'$1' '\n\n' r'$2')

        // Normalize paragraph breaks
        .replaceAll(RegExp(r'\n[ \t]*\n'), '\n\n')
        .replaceAll(RegExp(r'\n{4,}'), '\n\n\n')

        // Handle lists better
        .replaceAll(RegExp(r'\n([•\-\*]\s)'), '\n\n' r'$1')
        .replaceAll(RegExp(r'\n(\d+\.\s)'), '\n\n' r'$1')

        // Clean up lines while preserving indentation
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'[ \t]+$'), ''))
        .join('\n')

        // Final cleanup
        .replaceAll(RegExp(r'^\n{2,}'), '\n')
        .replaceAll(RegExp(r'\n{2,}$'), '\n');
  }
}

class _BookUploadScreenState extends State<BookUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _aboutAuthorController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _readingTimeController = TextEditingController();
  final _audioDurationController = TextEditingController();
  final _ratingController = TextEditingController();
  final _affiliateLinkController = TextEditingController();

  // Category dropdown
  String? _selectedCategory;
  final List<String> _categories = AppConfig.canonicalCategories;

  List<String> _whatsInside = [''];
  List<String> _youllLearn = [''];
  List<Keypoint> _keypoints = [];

  File? _coverImageFile;
  File? _audioFile;
  PlatformFile? _coverImageBytes;
  PlatformFile? _audioBytes;
  
  // Keypoint image selections (by keypoint id)
  final Map<String, File> _kpImageFiles = {};
  final Map<String, PlatformFile> _kpImageBytes = {};

  // Display info for selected files
  String? _coverImageName;
  int? _coverImageSizeBytes;
  String? _audioName;
  int? _audioSizeBytes;

  bool _isUploading = false;
  bool _isPremium = false;
  bool _isBestSellerIndonesia = false;
  bool _isBestSellerAmazon = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingBook != null) {
      _populateExistingData();
    }
  }

  // Map any incoming category string to our canonical category list
  // Handles differences in casing, punctuation (e.g., '&' vs 'dan'),
  // and extra whitespace. Returns null if no close match is found.
  String? _toCanonicalCategory(String? raw) {
    if (raw == null) return null;
    String norm(String s) => s
        .trim()
        .toLowerCase()
        .replaceAll('&', 'dan')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    final target = norm(raw);
    for (final c in _categories) {
      if (norm(c) == target) return c; // exact normalized match
    }
    return null;
  }

  void _populateExistingData() async {
    final book = widget.existingBook!;
    _titleController.text = book.title;
    _authorController.text = book.author;
    _aboutAuthorController.text = book.aboutAuthor;
    // Normalize category to avoid Dropdown assertion when value isn't in items
    _selectedCategory = _toCanonicalCategory(book.category) ??
        (_categories.contains(book.category) ? book.category : null);
    _descriptionController.text = book.description;
    _readingTimeController.text = book.readingTimeMinutes.toString();
    _audioDurationController.text = book.audioDurationMinutes.toString();
    _ratingController.text = book.rating?.toString() ?? '4.5';
    _affiliateLinkController.text = book.affiliateLink ?? '';
    _whatsInside = List.from(book.whatsInside);
    _youllLearn = List.from(book.youllLearn);
    _isPremium = book.isPremium;
    _isBestSellerIndonesia = book.isBestSellerIndonesia;
    _isBestSellerAmazon = book.isBestSellerAmazon;

    // Load keypoints from database - they're stored separately
    try {
      print('🔑 Loading keypoints for existing book: ${book.id}');
      final keypoints = await BookContentService.getKeypoints(book.id);
      // Ensure keypoints are sorted by orderIndex
      keypoints.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
      
      setState(() {
        _keypoints = keypoints;
      });
      print('✅ Loaded ${keypoints.length} keypoints for editing');
      print('📋 Keypoints loaded in order:');
      for (int i = 0; i < keypoints.length; i++) {
        print('   $i: ${keypoints[i].title} (orderIndex: ${keypoints[i].orderIndex})');
      }
    } catch (e) {
      print('❌ Failed to load keypoints: $e');
      // Initialize with empty keypoints if loading fails
      setState(() {
        _keypoints = [];
      });
    }
  }

  Future<void> _pickCoverImage() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        // Ensure bytes are populated on web; path is not available on web
        withData: kIsWeb,
        allowedExtensions:
            null, // Allow all image types, validation happens later
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        print(
            '📋 Selected cover image: ${file.name}, Size: ${file.size} bytes');

        // Basic validation
        if (file.size == 0) {
          _showErrorSnackBar('Selected image file is empty');
          return;
        }

        if (file.size > 5 * 1024 * 1024) {
          // 5MB limit
          _showErrorSnackBar('Image file is too large. Maximum size is 5MB');
          return;
        }

        final extension = file.extension?.toLowerCase() ?? '';
        if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
          _showErrorSnackBar(
              'Please select a valid image file (JPG, PNG, or WebP)');
          return;
        }

        setState(() {
          if (!kIsWeb && file.path != null) {
            _coverImageFile = File(file.path!);
          } else {
            _coverImageBytes = file;
          }
          _coverImageName = file.name;
          _coverImageSizeBytes = file.size;
        });

        _showSuccessSnackBar(
            'Cover image selected: ${file.name} • ${_formatBytes(file.size)}');
      }
    } catch (e) {
      print('❌ Failed to pick cover image: $e');
      _showErrorSnackBar('Failed to select cover image: $e');
    }
  }

  Future<void> _pickAudioFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
        // Ensure bytes are populated on web; path is not available on web
        withData: kIsWeb,
        allowedExtensions:
            null, // Allow all audio types, validation happens later
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        print(
            '🎵 Selected audio file: ${file.name}, Size: ${(file.size / (1024 * 1024)).toStringAsFixed(2)} MB');

        // Basic validation
        if (file.size == 0) {
          _showErrorSnackBar('Selected audio file is empty');
          return;
        }

        if (file.size > 500 * 1024 * 1024) {
          // 500MB limit
          _showErrorSnackBar('Audio file is too large. Maximum size is 500MB');
          return;
        }

        final extension = file.extension?.toLowerCase() ?? '';
        if (!['mp3', 'wav', 'm4a', 'aac'].contains(extension)) {
          _showErrorSnackBar(
              'Please select a valid audio file (MP3, WAV, M4A, or AAC)');
          return;
        }

        setState(() {
          if (!kIsWeb && file.path != null) {
            _audioFile = File(file.path!);
          } else {
            _audioBytes = file;
          }
          _audioName = file.name;
          _audioSizeBytes = file.size;
        });

        _showSuccessSnackBar(
            'Audio file selected: ${file.name} • ${_formatBytes(file.size)}');
      }
    } catch (e) {
      print('❌ Failed to pick audio file: $e');
      _showErrorSnackBar('Failed to select audio file: $e');
    }
  }

  Future<void> _pickKeypointImage(int index) async {
    try {
      final kp = _keypoints[index];
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: kIsWeb,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;

        if (file.size == 0) {
          _showErrorSnackBar('Selected image file is empty');
          return;
        }

        if (file.size > 5 * 1024 * 1024) {
          _showErrorSnackBar('Image file is too large. Maximum size is 5MB');
          return;
        }

        final ext = (file.extension ?? '').toLowerCase();
        if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
          _showErrorSnackBar('Please select a valid image file (JPG, PNG, or WebP)');
          return;
        }

        setState(() {
          if (!kIsWeb && file.path != null) {
            _kpImageFiles[kp.id] = File(file.path!);
            _kpImageBytes.remove(kp.id);
          } else {
            _kpImageBytes[kp.id] = file;
            _kpImageFiles.remove(kp.id);
          }
        });

        _showSuccessSnackBar('Key point image selected: ${file.name} • ${_formatBytes(file.size)}');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to select key point image: $e');
    }
  }

  void _removeKeypointImage(int index) {
    final kpId = _keypoints[index].id;
    setState(() {
      _kpImageFiles.remove(kpId);
      _kpImageBytes.remove(kpId);
      _keypoints[index] = Keypoint(
        id: _keypoints[index].id,
        title: _keypoints[index].title,
        content: _keypoints[index].content,
        summary: _keypoints[index].summary,
        examples: _keypoints[index].examples,
        imageUrl: null,
        readingTimeMinutes: _keypoints[index].readingTimeMinutes,
        orderIndex: _keypoints[index].orderIndex,
      );
    });
  }

  void _addWhatsInsideItem() {
    setState(() {
      _whatsInside.add('');
    });
  }

  void _removeWhatsInsideItem(int index) {
    setState(() {
      _whatsInside.removeAt(index);
    });
  }

  void _addYoullLearnItem() {
    setState(() {
      _youllLearn.add('');
    });
  }

  void _removeYoullLearnItem(int index) {
    setState(() {
      _youllLearn.removeAt(index);
    });
  }

  void _addKeypoint() {
    setState(() {
      _keypoints.add(Keypoint(
        id: Uuid().v4(), // Remove const to ensure fresh UUID generation
        title: '',
        content: '',
        summary: '',
        examples: const [],
        imageUrl: null,
        readingTimeMinutes: 2,
        orderIndex: _keypoints.length,
      ));
    });
  }

  void _removeKeypoint(int index) {
    setState(() {
      _keypoints.removeAt(index);
      // Update order indices
      for (int i = 0; i < _keypoints.length; i++) {
        _keypoints[i] = Keypoint(
          id: _keypoints[i].id,
          title: _keypoints[i].title,
          content: _keypoints[i].content,
          summary: _keypoints[i].summary,
          examples: _keypoints[i].examples,
          imageUrl: _keypoints[i].imageUrl,
          readingTimeMinutes: _keypoints[i].readingTimeMinutes,
          orderIndex: i,
        );
      }
    });
  }

  Future<void> _saveBook() async {
    if (!_formKey.currentState!.validate()) return;

    // Check current authentication
    final currentUser = SupabaseConfig.auth.currentUser;
    if (currentUser == null) {
      _showErrorSnackBar('Authentication error. Please log in again.');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
      );
      return;
    }

    // Additional validation
    if (_selectedCategory == null) {
      _showErrorSnackBar('Please select a category');
      return;
    }

    if (_whatsInside.every((item) => item.trim().isEmpty)) {
      _showErrorSnackBar('Please add at least one item to "What\'s Inside"');
      return;
    }

    if (_youllLearn.every((item) => item.trim().isEmpty)) {
      _showErrorSnackBar('Please add at least one item to "You\'ll Learn"');
      return;
    }

    if (_keypoints.isEmpty) {
      _showErrorSnackBar('Please add at least one key point');
      return;
    }

    // Validate keypoints content
    for (int i = 0; i < _keypoints.length; i++) {
      final keypoint = _keypoints[i];
      if (keypoint.title.trim().isEmpty) {
        _showErrorSnackBar('Key Point ${i + 1}: Title is required');
        return;
      }
      if (keypoint.content.trim().isEmpty) {
        _showErrorSnackBar('Key Point ${i + 1}: Content is required');
        return;
      }
      // Summary is now optional - no validation needed
    }

    setState(() {
      _isUploading = true;
    });

    try {
      String bookId = widget.existingBook?.id ?? Uuid().v4(); // Remove const to ensure fresh UUID generation
      String? coverImageUrl = widget.existingBook?.coverImageUrl;
      String? audioUrl = widget.existingBook?.audioUrl;

      // Upload cover image if selected
      if (_coverImageFile != null || _coverImageBytes != null) {
        print('📋 Uploading cover image...');
        if (!kIsWeb && _coverImageFile != null) {
          print('📱 Mobile upload: ${_coverImageFile!.path}');
          // Additional validation for mobile files
          if (!_coverImageFile!.existsSync()) {
            throw Exception(
                'Selected cover image file no longer exists. Please select again.');
          }
          if (_coverImageFile!.lengthSync() == 0) {
            throw Exception(
                'Selected cover image file is empty. Please select a valid image file.');
          }
          coverImageUrl = await FileUploadService.uploadCoverImage(
              _coverImageFile!, bookId);
        } else if (kIsWeb && _coverImageBytes != null) {
          print('🌐 Web upload: ${_coverImageBytes!.name}');
          if (_coverImageBytes!.bytes == null ||
              _coverImageBytes!.bytes!.isEmpty) {
            throw Exception(
                'Selected cover image file is corrupted or empty. Please select a valid image file.');
          }
          if (_coverImageBytes!.size == 0) {
            throw Exception(
                'Selected cover image file is empty. Please select a valid image file.');
          }
          coverImageUrl = await FileUploadService.uploadCoverImageBytes(
            _coverImageBytes!.bytes!,
            bookId,
            _coverImageBytes!.extension ?? 'jpg',
          );
        }
        print('✅ Cover image uploaded successfully');
      } else if (widget.existingBook == null) {
        print('⚠️ No cover image selected for new book');
        // For new books, cover image is required
        throw Exception('Please select a cover image for the book');
      }

      // Upload audio file if selected
      if (_audioFile != null || _audioBytes != null) {
        print('🎵 Uploading audio file...');
        if (!kIsWeb && _audioFile != null) {
          print('📱 Mobile upload: ${_audioFile!.path}');
          // Additional validation for mobile files
          if (!_audioFile!.existsSync()) {
            throw Exception(
                'Selected audio file no longer exists. Please select again.');
          }
          if (_audioFile!.lengthSync() == 0) {
            throw Exception(
                'Selected audio file is empty. Please select a valid audio file.');
          }
          audioUrl =
              await FileUploadService.uploadAudiobook(_audioFile!, bookId);
        } else if (kIsWeb && _audioBytes != null) {
          print('🌐 Web upload: ${_audioBytes!.name}');
          if (_audioBytes!.bytes == null || _audioBytes!.bytes!.isEmpty) {
            throw Exception(
                'Selected audio file is corrupted or empty. Please select a valid audio file.');
          }
          if (_audioBytes!.size == 0) {
            throw Exception(
                'Selected audio file is empty. Please select a valid audio file.');
          }
          audioUrl = await FileUploadService.uploadAudiobookBytes(
            _audioBytes!.bytes!,
            bookId,
            _audioBytes!.extension ?? 'mp3',
          );
        }
        print('✅ Audio file uploaded successfully');
      }

      // Create book summary object
      final bookSummary = BookSummary(
        id: bookId,
        title: _titleController.text,
        author: _authorController.text,
        aboutAuthor: _aboutAuthorController.text,
        category: _selectedCategory ?? '',
        coverImageUrl: coverImageUrl ?? '',
        textContent: _descriptionController.text,
        audioUrl: audioUrl,
        audioDurationMinutes: int.tryParse(_audioDurationController.text) ?? 0,
        readingTimeMinutes: int.tryParse(_readingTimeController.text) ?? 10,
        rating: double.tryParse(_ratingController.text) ?? 4.5,
        whatsInside:
            _whatsInside.where((item) => item.trim().isNotEmpty).toList(),
        youllLearn:
            _youllLearn.where((item) => item.trim().isNotEmpty).toList(),
        keypoints: [], // Keypoints stored separately
        description: _descriptionController.text,
        publishedDate: DateTime.now(),
        isPremium: _isPremium,
        isBestSellerIndonesia: _isBestSellerIndonesia,
        isBestSellerAmazon: _isBestSellerAmazon,
        affiliateLink: _affiliateLinkController.text.trim().isEmpty
            ? null
            : _affiliateLinkController.text.trim(),
      );

      // Ensure fresh UUIDs for keypoints right before saving and set correct order indices
      print('📋 Current keypoints before saving:');
      for (int i = 0; i < _keypoints.length; i++) {
        print('   $i: ${_keypoints[i].title} (current orderIndex: ${_keypoints[i].orderIndex})');
      }

      final keypointsWithFreshIds = _keypoints.asMap().entries.map((entry) {
        final index = entry.key;
        final kp = entry.value;
        return Keypoint(
          id: widget.existingBook == null ? Uuid().v4() : kp.id, // Fresh UUID for new books, keep existing for updates
          title: kp.title,
          content: kp.content,
          summary: kp.summary,
          examples: kp.examples,
          imageUrl: kp.imageUrl,
          readingTimeMinutes: kp.readingTimeMinutes,
          orderIndex: index, // Set order index based on current position in the list
        );
      }).toList();

      print('📋 Keypoints with updated orderIndex before saving:');
      for (int i = 0; i < keypointsWithFreshIds.length; i++) {
        print('   $i: ${keypointsWithFreshIds[i].title} (new orderIndex: ${keypointsWithFreshIds[i].orderIndex})');
      }

      // Upload keypoint images if any were selected locally
      for (int i = 0; i < keypointsWithFreshIds.length; i++) {
        final originalKp = _keypoints[i];
        final freshKp = keypointsWithFreshIds[i];
        final hasLocalFile = _kpImageFiles.containsKey(originalKp.id);
        final hasLocalBytes = _kpImageBytes.containsKey(originalKp.id);
        if (hasLocalFile || hasLocalBytes) {
          try {
            print('🖼️ Uploading image for keypoint ${i + 1}');
            String imageUrl;
            if (!kIsWeb && hasLocalFile) {
              imageUrl = await FileUploadService.uploadKeypointImage(
                _kpImageFiles[originalKp.id]!,
                bookId,
                freshKp.id,
              );
            } else {
              final pf = _kpImageBytes[originalKp.id]!;
              imageUrl = await FileUploadService.uploadKeypointImageBytes(
                pf.bytes!,
                bookId,
                freshKp.id,
                pf.extension ?? 'jpg',
              );
            }
            keypointsWithFreshIds[i] = Keypoint(
              id: freshKp.id,
              title: freshKp.title,
              content: freshKp.content,
              summary: freshKp.summary,
              examples: freshKp.examples,
              imageUrl: imageUrl,
              readingTimeMinutes: freshKp.readingTimeMinutes,
              orderIndex: freshKp.orderIndex,
            );
          } catch (e) {
            print('⚠️ Failed to upload keypoint image: $e');
            // Continue saving without image
          }
        }
      }

      // Save or update book
      if (widget.existingBook == null) {
        await BookContentService.createBookSummary(bookSummary);
        if (keypointsWithFreshIds.isNotEmpty) {
          await BookContentService.createKeypoints(bookId, keypointsWithFreshIds);
        }
      } else {
        await BookContentService.updateBookSummary(bookSummary);
        if (keypointsWithFreshIds.isNotEmpty) {
          await BookContentService.updateKeypoints(bookId, keypointsWithFreshIds);
        }
      }

      _showSuccessSnackBar(
          'Book ${widget.existingBook == null ? 'created' : 'updated'} successfully!');
      Navigator.of(context).pop(true);
    } catch (e, stackTrace) {
      print('❌ Save book error: $e');
      print('📍 Stack trace: $stackTrace');

      String errorMessage = 'Failed to save book';
      String fullError = e.toString().toLowerCase();

      // Check for storage-related errors first
      if (fullError.contains('storageexception') ||
          fullError.contains('storage')) {
        if (fullError.contains('bucket not found')) {
          errorMessage =
              'Storage buckets not configured.\n\nPlease create these buckets in your Supabase dashboard:\n• book-covers (public)\n• audiobooks (public)\n\nThen set up appropriate upload policies.';
        } else if (fullError.contains('file too large') ||
            fullError.contains('too large') ||
            fullError.contains('size')) {
          errorMessage =
              'File size too large. Please check file size limits:\n• Cover images: Max 5MB\n• Audio files: Max 500MB';
        } else if (fullError.contains('format') ||
            fullError.contains('extension')) {
          errorMessage =
              'Invalid file format. Please use:\n• Images: JPG, PNG, WebP\n• Audio: MP3, WAV, M4A, AAC';
        } else if (fullError.contains('access') ||
            fullError.contains('permission')) {
          errorMessage =
              'Storage access denied. Please check:\n1. Buckets are public\n2. Upload policies are configured\n3. Authentication is working';
        } else {
          errorMessage =
              'File upload failed. Check file format and size.\n\nError details: $e';
        }
      }
      // File-specific validations
      else if (fullError.contains('corrupted') || fullError.contains('empty')) {
        errorMessage =
            'Selected file appears to be corrupted or empty. Please select a different file.';
      } else if (fullError.contains('cover image must be') ||
          fullError.contains('audio file must be')) {
        errorMessage = e
            .toString()
            .replaceAll('Exception: ', '')
            .replaceAll('Failed to upload cover image: ', '')
            .replaceAll('Failed to upload audiobook: ', '');
      } else if (fullError.contains('select a cover image')) {
        errorMessage =
            'Cover image is required for new books. Please select an image file.';
      } else if (fullError.contains('does not exist')) {
        errorMessage =
            'Selected file no longer exists. Please select the file again.';
      }
      // Network/connection errors
      else if (fullError.contains('network') ||
          fullError.contains('connection') ||
          fullError.contains('timeout')) {
        errorMessage =
            'Network error. Please check your internet connection and try again.';
      }
      // Database errors
      else if (fullError.contains('constraint') ||
          fullError.contains('duplicate') ||
          fullError.contains('unique')) {
        errorMessage =
            'Book with this title already exists. Please use a different title.';
      }
      // Authentication errors
      else if (fullError.contains('unauthorized') ||
          fullError.contains('jwt') ||
          fullError.contains('expired') ||
          fullError.contains('invalid token')) {
        errorMessage = 'Authentication error. Please log in again.';
      }
      // Generic fallback
      else {
        errorMessage =
            'Failed to save book.\n\nTechnical details: ${e.toString()}';
      }

      _showErrorSnackBar(errorMessage);
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTheme.primaryColor),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _testDatabase() async {
    try {
      final result = await EchoreadService.testDatabaseSchema();
      
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Database Schema Test'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Status: ${result['status']}'),
                  SizedBox(height: 8),
                  Text('Message: ${result['message']}'),
                  if (result['missing_columns'] != null && result['missing_columns'].isNotEmpty) ...[
                    SizedBox(height: 16),
                    Text('Missing Columns:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                    ...result['missing_columns'].map<Widget>((col) => Text('• $col')).toList(),
                  ],
                  if (result['sql_fix'] != null) ...[
                    SizedBox(height: 16),
                    Text('SQL Fix:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: SelectableText(
                        result['sql_fix'],
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      _showErrorSnackBar('Database test failed: $e');
    }
  }

  Future<void> _testStorage() async {
    try {
      // Check authentication first
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (!authProvider.isAuthenticated) {
        _showErrorSnackBar('Please log in first to test storage access.');
        return;
      }

      final result = await FileUploadService.testStorageConfiguration();

      // Show detailed result in dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Storage Configuration Test'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Supabase URL: ${result['supabase_url']}'),
                  const SizedBox(height: 8),
                  Text('Authenticated: ${result['authenticated']}'),
                  const SizedBox(height: 8),
                  Text('User ID: ${result['user_id'] ?? 'None'}'),
                  const SizedBox(height: 16),

                  const Text('Buckets:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),

                  // book-covers bucket
                  Text('📁 book-covers:'),
                  Text(
                      '  Accessible: ${result['buckets']['book-covers']['accessible']}'),
                  if (result['buckets']['book-covers']['accessible'])
                    Text(
                        '  Files: ${result['buckets']['book-covers']['file_count']}')
                  else
                    Text(
                        '  Error: ${result['buckets']['book-covers']['error']}'),
                  const SizedBox(height: 8),

                  // audiobooks bucket
                  Text('📁 audiobooks:'),
                  Text(
                      '  Accessible: ${result['buckets']['audiobooks']['accessible']}'),
                  if (result['buckets']['audiobooks']['accessible'])
                    Text(
                        '  Files: ${result['buckets']['audiobooks']['file_count']}')
                  else
                    Text(
                        '  Error: ${result['buckets']['audiobooks']['error']}'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      _showErrorSnackBar('Test failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.existingBook == null ? 'Upload New Book' : 'Edit Book'),
        actions: [
          // Test storage button
          TextButton(
            onPressed: _testStorage,
            child: Text('STORAGE', style: TextStyle(color: Colors.orange)),
          ),
          // Test database schema button  
          TextButton(
            onPressed: _testDatabase,
            child: Text('DB', style: TextStyle(color: Colors.blue)),
          ),
          if (_isUploading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _saveBook,
              child:
                  Text('SAVE', style: TextStyle(color: AppTheme.primaryColor)),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildBasicInfo(),
            const SizedBox(height: 24),
            _buildFileUploads(),
            const SizedBox(height: 24),
            _buildWhatsInside(),
            const SizedBox(height: 24),
            _buildYoullLearn(),
            const SizedBox(height: 24),
            _buildKeypoints(),
            const SizedBox(height: 24),
            _buildSettings(),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Basic Information',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Book Title *',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Book title is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _authorController,
              decoration: const InputDecoration(
                labelText: 'Author *',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Author is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 200, minHeight: 100),
              child: _WordPasteTextFormField(
                controller: _aboutAuthorController,
                decoration: const InputDecoration(
                  labelText: 'About Author *',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                  helperText:
                      'Brief author biography. Copy-paste from Word supported.',
                ),
                maxLines: null,
                minLines: 4,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'About author is required';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              // Only set value if it exists in items to prevent assertion
              value: (_selectedCategory != null &&
                      _categories.contains(_selectedCategory))
                  ? _selectedCategory
                  : null,
              decoration: const InputDecoration(
                labelText: 'Category *',
                border: OutlineInputBorder(),
              ),
              items: _categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select a category';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 400, minHeight: 200),
              child: _WordPasteTextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Book Description *',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                  helperText:
                      'Detailed book description. Copy-paste from Word fully supported.',
                ),
                maxLines: null,
                minLines: 8,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                scrollController: ScrollController(),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Book description is required';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _readingTimeController,
                    decoration: const InputDecoration(
                      labelText: 'Reading Time (minutes) *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Reading time is required';
                      }
                      final intValue = int.tryParse(value);
                      if (intValue == null || intValue <= 0) {
                        return 'Enter valid reading time';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _audioDurationController,
                    decoration: const InputDecoration(
                      labelText: 'Audio Duration (minutes)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value != null && value.trim().isNotEmpty) {
                        final intValue = int.tryParse(value);
                        if (intValue == null || intValue <= 0) {
                          return 'Enter valid duration';
                        }
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ratingController,
              decoration: const InputDecoration(
                labelText: 'Rating (1.0 - 5.0)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value != null && value.trim().isNotEmpty) {
                  final doubleValue = double.tryParse(value);
                  if (doubleValue == null ||
                      doubleValue < 1.0 ||
                      doubleValue > 5.0) {
                    return 'Enter rating between 1.0 and 5.0';
                  }
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileUploads() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File Uploads', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),

            // Cover image preview / placeholder (tappable)
            _buildCoverImagePicker(),
            const SizedBox(height: 16),

            // File size recommendations
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'File Requirements',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Cover Image: 800x1200px (2:3 ratio), Max 5MB, JPG/PNG/WebP',
                    style: TextStyle(fontSize: 12, color: Colors.blue.shade800),
                  ),
                  const SizedBox(height: 4),
                   Text(
                    '• Key Point Image: 1200x800px (3:2 ratio), Max 5MB, JPG/PNG/WebP',
                    style: TextStyle(fontSize: 12, color: Colors.blue.shade800),
                   ),
                   const SizedBox(height: 4),
                  Text(
                    '• Audio File: Max 500MB, MP3/WAV/M4A/AAC, 64-128 kbps recommended',
                    style: TextStyle(fontSize: 12, color: Colors.blue.shade800),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickCoverImage,
                    icon: Icon(
                      Icons.image,
                      size: 22,
                      color: _coverImageFile != null || _coverImageBytes != null
                          ? Colors.green
                          : null,
                    ),
                    label: Text(
                        _coverImageFile != null || _coverImageBytes != null
                            ? 'Cover Image Selected'
                            : 'Select Cover Image'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      minimumSize: const Size(0, 56),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      foregroundColor:
                          _coverImageFile != null || _coverImageBytes != null
                              ? Colors.green
                              : null,
                      side: BorderSide(
                        color:
                            _coverImageFile != null || _coverImageBytes != null
                                ? Colors.green
                                : Colors.grey,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickAudioFile,
                    icon: Icon(
                      Icons.audiotrack,
                      size: 22,
                      color: _audioFile != null || _audioBytes != null
                          ? Colors.green
                          : null,
                    ),
                    label: Text(_audioFile != null || _audioBytes != null
                        ? 'Audio File Selected'
                        : 'Select Audio File'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      minimumSize: const Size(0, 56),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      foregroundColor: _audioFile != null || _audioBytes != null
                          ? Colors.green
                          : null,
                      side: BorderSide(
                        color: _audioFile != null || _audioBytes != null
                            ? Colors.green
                            : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Selected file details
            const SizedBox(height: 12),
            if (_coverImageName != null && _coverImageSizeBytes != null)
              Row(
                children: [
                  const Icon(Icons.image, size: 16, color: Colors.green),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Cover: $_coverImageName (${_formatBytes(_coverImageSizeBytes!)})',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            if (_audioName != null && _audioSizeBytes != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.audiotrack, size: 16, color: Colors.green),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Audio: $_audioName (${_formatBytes(_audioSizeBytes!)})',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Builds a modern, tappable cover image box with live preview
  Widget _buildCoverImagePicker() {
    final theme = Theme.of(context);
    final hasLocalSelection = _coverImageFile != null || _coverImageBytes != null;
    final existingUrl = widget.existingBook?.coverImageUrl ?? '';
    final hasExisting = !hasLocalSelection && existingUrl.isNotEmpty;

    Widget content;
    if (_coverImageFile != null) {
      content = Image.file(
        _coverImageFile!,
        fit: BoxFit.cover,
        width: double.infinity,
      );
    } else if (_coverImageBytes != null && _coverImageBytes!.bytes != null) {
      content = Image.memory(
        _coverImageBytes!.bytes!,
        fit: BoxFit.cover,
        width: double.infinity,
      );
    } else if (hasExisting) {
      content = Image.network(
        existingUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stack) {
          return _buildCoverPlaceholder(theme, errorText: 'Failed to load cover');
        },
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: theme.colorScheme.primaryContainer,
            child: const Center(child: CircularProgressIndicator()),
          );
        },
      );
    } else {
      content = _buildCoverPlaceholder(theme);
    }

    return GestureDetector(
      onTap: _pickCoverImage,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 160, maxHeight: 280),
          decoration: BoxDecoration(
            border: Border.all(
              color: hasLocalSelection || hasExisting
                  ? theme.colorScheme.primary.withValues(alpha: 0.3)
                  : theme.colorScheme.outline.withValues(alpha: 0.3),
            ),
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              content,
              Positioned(
                right: 12,
                top: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.upload, size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          hasLocalSelection || hasExisting ? 'Change cover' : 'Upload cover',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverPlaceholder(ThemeData theme, {String? errorText}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
            theme.colorScheme.secondaryContainer.withValues(alpha: 0.25),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, size: 48, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
            const SizedBox(height: 8),
            Text(
              errorText ?? 'Tap to upload cover image',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '800x1200 • JPG/PNG/WebP • Max 5MB',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWhatsInside() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('What\'s Inside',
                    style: Theme.of(context).textTheme.titleLarge),
                IconButton(
                  onPressed: _addWhatsInsideItem,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(_whatsInside.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        constraints:
                            const BoxConstraints(maxHeight: 150, minHeight: 60),
                        child: _WordPasteTextFormField(
                          initialValue: _whatsInside[index],
                          decoration: InputDecoration(
                            labelText: 'Item ${index + 1}',
                            border: const OutlineInputBorder(),
                            alignLabelWithHint: true,
                            helperText:
                                'Copy-paste from Word supported. Paragraphs preserved.',
                            helperMaxLines: 2,
                          ),
                          maxLines: null,
                          minLines: 3,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          onChanged: (value) =>
                              _whatsInside[index] = value ?? '',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _whatsInside.length > 1
                          ? () => _removeWhatsInsideItem(index)
                          : null,
                      icon: const Icon(Icons.delete),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildYoullLearn() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('You\'ll Learn',
                    style: Theme.of(context).textTheme.titleLarge),
                IconButton(
                  onPressed: _addYoullLearnItem,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(_youllLearn.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        constraints:
                            const BoxConstraints(maxHeight: 150, minHeight: 60),
                        child: _WordPasteTextFormField(
                          initialValue: _youllLearn[index],
                          decoration: InputDecoration(
                            labelText: 'Learning ${index + 1}',
                            border: const OutlineInputBorder(),
                            alignLabelWithHint: true,
                            helperText:
                                'Copy-paste from Word supported. Paragraphs preserved.',
                            helperMaxLines: 2,
                          ),
                          maxLines: null,
                          minLines: 3,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          onChanged: (value) =>
                              _youllLearn[index] = value ?? '',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _youllLearn.length > 1
                          ? () => _removeYoullLearnItem(index)
                          : null,
                      icon: const Icon(Icons.delete),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypoints() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Key Points',
                    style: Theme.of(context).textTheme.titleLarge),
                IconButton(
                  onPressed: _addKeypoint,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(_keypoints.length, (index) {
              return _buildKeypointCard(index);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypointCard(int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Key Point ${index + 1}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  onPressed: () => _removeKeypoint(index),
                  icon: const Icon(Icons.delete, color: Colors.red),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildKeypointImagePicker(index),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _keypoints[index].title,
              decoration: const InputDecoration(
                labelText: 'Title *',
                border: OutlineInputBorder(),
              ),
              enableInteractiveSelection: true,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
              onChanged: (value) {
                _keypoints[index] = Keypoint(
                  id: _keypoints[index].id,
                  title: value ?? '',
                  content: _keypoints[index].content,
                  summary: _keypoints[index].summary,
                  examples: _keypoints[index].examples,
                  imageUrl: _keypoints[index].imageUrl,
                  readingTimeMinutes: _keypoints[index].readingTimeMinutes,
                  orderIndex: _keypoints[index].orderIndex,
                );
              },
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 150, minHeight: 60),
              child: _WordPasteTextFormField(
                initialValue: _keypoints[index].summary,
                decoration: const InputDecoration(
                  labelText: 'Summary *',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                  helperText: 'Brief summary of this keypoint.',
                  helperMaxLines: 2,
                ),
                maxLines: null,
                minLines: 3,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                scrollController: ScrollController(),
                validator: null, // Make summary optional
                onChanged: (value) {
                  _keypoints[index] = Keypoint(
                    id: _keypoints[index].id,
                    title: _keypoints[index].title,
                    content: _keypoints[index].content,
                    summary: value ?? '',
                    examples: _keypoints[index].examples,
                    imageUrl: _keypoints[index].imageUrl,
                    readingTimeMinutes: _keypoints[index].readingTimeMinutes,
                    orderIndex: _keypoints[index].orderIndex,
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 400, minHeight: 200),
              child: _WordPasteTextFormField(
                initialValue: _keypoints[index].content,
                decoration: const InputDecoration(
                  labelText: 'Detailed Content *',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                  helperText:
                      'Copy-paste from Word fully supported. Paragraphs automatically preserved.',
                  helperMaxLines: 2,
                ),
                maxLines: null,
                minLines: 10,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                scrollController: ScrollController(),
                validator: null, // Make summary optional
                onChanged: (value) {
                  _keypoints[index] = Keypoint(
                    id: _keypoints[index].id,
                    title: _keypoints[index].title,
                    content: value ?? '',
                    summary: _keypoints[index].summary,
                    examples: _keypoints[index].examples,
                    imageUrl: _keypoints[index].imageUrl,
                    readingTimeMinutes: _keypoints[index].readingTimeMinutes,
                    orderIndex: _keypoints[index].orderIndex,
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypointImagePicker(int index) {
    final theme = Theme.of(context);
    final kp = _keypoints[index];
    final localFile = _kpImageFiles[kp.id];
    final localBytes = _kpImageBytes[kp.id];
    final hasLocal = localFile != null || localBytes != null;
    final hasExisting = !hasLocal && (kp.imageUrl != null && kp.imageUrl!.isNotEmpty);

    Widget content;
    if (localFile != null) {
      content = Image.file(localFile, fit: BoxFit.cover, width: double.infinity);
    } else if (localBytes != null && localBytes.bytes != null) {
      content = Image.memory(localBytes.bytes!, fit: BoxFit.cover, width: double.infinity);
    } else if (hasExisting) {
      content = Image.network(
        kp.imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) => _buildKpPlaceholder(theme, errorText: 'Failed to load image'),
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : Container(color: theme.colorScheme.primaryContainer, child: const Center(child: CircularProgressIndicator())),
      );
    } else {
      content = _buildKpPlaceholder(theme);
    }

    return GestureDetector(
      onTap: () => _pickKeypointImage(index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 120, maxHeight: 220),
          decoration: BoxDecoration(
            border: Border.all(
              color: (hasLocal || hasExisting)
                  ? theme.colorScheme.primary.withValues(alpha: 0.3)
                  : theme.colorScheme.outline.withValues(alpha: 0.3),
            ),
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              content,
              Positioned(
                right: 10,
                top: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.15)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.photo, size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          hasLocal || hasExisting ? 'Change image' : 'Add image',
                          style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (hasLocal || hasExisting)
                Positioned(
                  left: 10,
                  top: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                    ),
                    child: InkWell(
                      onTap: () => _removeKeypointImage(index),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline, size: 16, color: Colors.red),
                            SizedBox(width: 6),
                            Text('Remove', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpPlaceholder(ThemeData theme, {String? errorText}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
            theme.colorScheme.secondaryContainer.withValues(alpha: 0.2),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, size: 42, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
            const SizedBox(height: 6),
            Text(
              errorText ?? 'Tap to add key point image',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '1200x800 • JPG/PNG/WebP • Max 5MB',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _aboutAuthorController.dispose();
    _descriptionController.dispose();
    _readingTimeController.dispose();
    _audioDurationController.dispose();
    _ratingController.dispose();
    _affiliateLinkController.dispose();
    super.dispose();
  }

  // Format file size in a human friendly way
  String _formatBytes(int bytes, [int decimals = 2]) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    final i = (bytes == 0) ? 0 : (log(bytes) / log(1024)).floor();
    final size = bytes / pow(1024, i);
    return '${size.toStringAsFixed(decimals)} ${suffixes[i]}';
  }

  Widget _buildSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settings', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Premium Content'),
              value: _isPremium,
              onChanged: (value) {
                setState(() {
                  _isPremium = value;
                });
              },
            ),
            const Divider(height: 24),
            Text('Bestseller Badges', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Buku Terlaris di Indonesia'),
              subtitle: const Text('Tampilkan di daftar bestseller Indonesia'),
              value: _isBestSellerIndonesia,
              onChanged: (value) {
                setState(() {
                  _isBestSellerIndonesia = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Buku Terlaris Amazon'),
              subtitle: const Text('Tampilkan di daftar bestseller Amazon'),
              value: _isBestSellerAmazon,
              onChanged: (value) {
                setState(() {
                  _isBestSellerAmazon = value;
                });
              },
            ),
            const Divider(height: 24),
            Text('Links', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _affiliateLinkController,
              decoration: const InputDecoration(
                labelText: 'Affiliate Link (optional)',
                hintText: 'https://tokopedia.com/your-affiliate?book=... ',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return null; // optional
                final v = value.trim();
                final uri = Uri.tryParse(v);
                final valid = uri != null && (uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https')) && uri.host.isNotEmpty;
                if (!valid) return 'Masukkan URL yang valid (http/https)';
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}
