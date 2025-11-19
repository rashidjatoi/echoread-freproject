import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:echoread/models/achievement.dart';
import 'package:echoread/supabase/echoread_service.dart';
import 'package:echoread/services/file_upload_service.dart';

class QuoteEditScreen extends StatefulWidget {
  final Quote? existing;
  const QuoteEditScreen({super.key, this.existing});

  @override
  State<QuoteEditScreen> createState() => _QuoteEditScreenState();
}

class _QuoteEditScreenState extends State<QuoteEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _textController = TextEditingController();
  final _authorController = TextEditingController();
  final _bookTitleController = TextEditingController();
  bool _saving = false;
  
  // Image handling
  File? _selectedImageFile;
  Uint8List? _selectedImageBytes;
  String _currentImageUrl = '';
  String _imageError = '';

  void _removeImage() {
    setState(() {
      _selectedImageFile = null;
      _selectedImageBytes = null;
      _currentImageUrl = '';
      _imageError = '';
    });
  }

  @override
  void initState() {
    super.initState();
    final q = widget.existing;
    if (q != null) {
      _textController.text = q.text;
      _authorController.text = q.author;
      _bookTitleController.text = q.bookTitle ?? '';
      _currentImageUrl = q.imageUrl ?? '';
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _authorController.dispose();
    _bookTitleController.dispose();
    super.dispose();
  }

  Future<void> _selectImage() async {
    try {
      setState(() => _imageError = '');
      
      // Use FilePicker for better cross-platform support
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: kIsWeb, // Get bytes on web, file path on mobile
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        
        // Check file size (5MB limit)
        if (file.size > 5 * 1024 * 1024) {
          setState(() => _imageError = 'Image size must be less than 5MB');
          return;
        }

        setState(() {
          if (kIsWeb) {
            _selectedImageBytes = file.bytes;
            _selectedImageFile = null;
          } else {
            _selectedImageFile = file.path != null ? File(file.path!) : null;
            _selectedImageBytes = null;
          }
          _currentImageUrl = ''; // Clear existing URL
          _imageError = '';
        });
      }
    } catch (e) {
      print('File picker error: $e');
      setState(() => _imageError = 'Failed to select image. Please try again.');
      
      // Show dialog with more details for debugging
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Image Selection Error'),
            content: Text('Error: ${e.toString()}\n\nPlease try selecting a different image or check file permissions.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }



  bool get _hasImage => _selectedImageFile != null || 
                       _selectedImageBytes != null || 
                       _currentImageUrl.isNotEmpty;

  Widget _buildImagePreview() {
    if (_selectedImageFile != null) {
      return Image.file(
        _selectedImageFile!,
        height: 150,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else if (_selectedImageBytes != null) {
      return Image.memory(
        _selectedImageBytes!,
        height: 150,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else if (_currentImageUrl.isNotEmpty) {
      return Image.network(
        _currentImageUrl,
        height: 150,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 150,
            color: Colors.grey[300],
            child: const Center(
              child: Text('Failed to load image'),
            ),
          );
        },
      );
    } else {
      return Container(
        height: 150,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          border: Border.all(color: Colors.grey[400]!, width: 2, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_outlined,
              size: 48,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 8),
            Text(
              'No image selected',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _saveQuote() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      String? imageUrl = _currentImageUrl.isEmpty ? null : _currentImageUrl;
      
      // Upload new image if selected
      if (_selectedImageFile != null || _selectedImageBytes != null) {
        try {
          final quoteId = widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
          
          if (kIsWeb && _selectedImageBytes != null) {
            final extension = 'jpg'; // Default extension for web uploads
            imageUrl = await FileUploadService.uploadQuoteImageBytes(_selectedImageBytes!, quoteId, extension);
          } else if (_selectedImageFile != null) {
            imageUrl = await FileUploadService.uploadQuoteImage(_selectedImageFile!, quoteId);
          }
        } catch (e) {
          print('Image upload failed: $e');
          // Continue with quote creation even if image upload fails
          imageUrl = null;
        }
      }

      if (widget.existing == null) {
        await EchoreadService.createQuote(
          text: _textController.text.trim(),
          author: _authorController.text.trim(),
          bookTitle: _bookTitleController.text.trim().isEmpty ? null : _bookTitleController.text.trim(),
          imageUrl: imageUrl,
        );
      } else {
        await EchoreadService.updateQuote(
          id: widget.existing!.id,
          text: _textController.text.trim(),
          author: _authorController.text.trim(),
          bookTitle: _bookTitleController.text.trim().isEmpty ? null : _bookTitleController.text.trim(),
          imageUrl: imageUrl,
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save quote: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Quote' : 'Add Quote'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _saveQuote,
            child: _saving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // File size guidance card
              Card(
                color: theme.primaryColor.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: theme.primaryColor),
                          const SizedBox(width: 8),
                          Text(
                            'Image Guidelines',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '• Recommended size: 800x600px (4:3 ratio)\n• Maximum file size: 5MB\n• Supported formats: JPG, PNG, WebP\n• Image is optional - quotes can display without images',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Image selection section
              Text(
                'Quote Image (Optional)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              // Image preview
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _imageError.isNotEmpty ? Colors.red : Colors.grey[300]!,
                    width: _imageError.isNotEmpty ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImagePreview(),
                ),
              ),
              
              if (_imageError.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _imageError,
                  style: TextStyle(
                    color: Colors.red[700],
                    fontSize: 12,
                  ),
                ),
              ],
              
              const SizedBox(height: 12),
              
              // Image action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : _selectImage,
                      icon: const Icon(Icons.photo_library),
                      label: Text(_hasImage ? 'Change Image' : 'Select Image'),
                    ),
                  ),
                  if (_hasImage) ...[
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _removeImage,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red[700],
                        side: BorderSide(color: Colors.red[300]!),
                      ),
                    ),
                  ],
                ],
              ),
              
              const SizedBox(height: 24),

              // Quote text field
              TextFormField(
                controller: _textController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Quote Text *',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                  helperText: 'Enter the inspirational quote text',
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter the quote text' : null,
              ),
              const SizedBox(height: 16),

              // Author field
              TextFormField(
                controller: _authorController,
                decoration: const InputDecoration(
                  labelText: 'Author *',
                  border: OutlineInputBorder(),
                  helperText: 'Name of the quote author',
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter the author' : null,
              ),
              const SizedBox(height: 16),

              // Book title field (optional)
              TextFormField(
                controller: _bookTitleController,
                decoration: const InputDecoration(
                  labelText: 'Book Title (Optional)',
                  border: OutlineInputBorder(),
                  helperText: 'Source book title if applicable',
                ),
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _saveQuote,
                  icon: _saving 
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save),
                  label: Text(
                    _saving 
                      ? 'Saving...' 
                      : (isEdit ? 'Update Quote' : 'Create Quote'),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}