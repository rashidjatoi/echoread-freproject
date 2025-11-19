import 'dart:io';
import 'dart:typed_data';
import 'package:echoread/supabase/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FileUploadService {
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB
  static const int maxAudioSize = 500 * 1024 * 1024; // 500MB

  static String _imageMimeFromExt(String ext) {
    switch (ext.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  static String _audioMimeFromExt(String ext) {
    switch (ext.toLowerCase()) {
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'm4a':
        return 'audio/mp4';
      case 'aac':
        return 'audio/aac';
      default:
        return 'application/octet-stream';
    }
  }

  /// Ensure storage buckets exist and are accessible
  static Future<void> _ensureBucketExists() async {
    try {
      // Validate and refresh session first
      final currentUser = SupabaseConfig.auth.currentUser;
      if (currentUser == null) {
        throw Exception('Authentication error. Please log in again.');
      }
      
      // Check authentication first
      final user = SupabaseConfig.auth.currentUser;
      if (user == null) {
        throw Exception('Authentication required. Please log in again.');
      }
      
      // Try to list files in buckets (this tests both existence and permissions)
      await SupabaseConfig.client.storage.from('book-covers').list();
      await SupabaseConfig.client.storage.from('audiobooks').list();
      await SupabaseConfig.client.storage.from('quote-images').list();
      await SupabaseConfig.client.storage.from('keypoint-images').list();
      print('✅ Storage buckets verified and accessible');
    } catch (e) {
      print('❌ Storage bucket error: $e');
      
      // Check for auth-related errors
      if (e.toString().contains('JWT') || e.toString().contains('unauthorized') || e.toString().contains('auth') || e.toString().contains('expired')) {
        throw Exception('Authentication error. Please log in again.');
      }
      
      // Provide detailed troubleshooting info
      throw Exception(
        'Storage bucket access failed. Error: $e\n\n'
        'SOLUTION: Run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
        '-- Allow public uploads to book-covers bucket\n'
        'INSERT INTO storage.buckets (id, name, public) VALUES (\'book-covers\', \'book-covers\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n\n'
        'CREATE POLICY "Give users access to book-covers" ON storage.objects FOR ALL USING (bucket_id = \'book-covers\');\n\n'
        '-- Allow public uploads to audiobooks bucket\n'
        'INSERT INTO storage.buckets (id, name, public) VALUES (\'audiobooks\', \'audiobooks\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n\n'
        'CREATE POLICY "Give users access to audiobooks" ON storage.objects FOR ALL USING (bucket_id = \'audiobooks\');\n\n'
        '-- Allow public uploads to quote-images bucket\n'
        'INSERT INTO storage.buckets (id, name, public) VALUES (\'quote-images\', \'quote-images\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n\n'
        'CREATE POLICY "Give users access to quote-images" ON storage.objects FOR ALL USING (bucket_id = \'quote-images\');\n\n'
        '-- Allow public uploads to keypoint-images bucket\n'
        'INSERT INTO storage.buckets (id, name, public) VALUES (\'keypoint-images\', \'keypoint-images\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n\n'
        'CREATE POLICY "Give users access to keypoint-images" ON storage.objects FOR ALL USING (bucket_id = \'keypoint-images\');'
      );
    }
  }

  /// Validate image file
  static bool _validateImageFile(File file) {
    try {
      if (!file.existsSync()) {
        throw Exception('Selected image file does not exist');
      }
      
      final fileSize = file.lengthSync();
      final fileExt = file.path.split('.').last.toLowerCase();
      
      print('📋 Image validation - File: ${file.path}');
      print('📋 Image validation - Size: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB');
      print('📋 Image validation - Extension: $fileExt');
      
      if (fileSize == 0) {
        throw Exception('Selected image file is empty or corrupted');
      }
      
      if (fileSize > maxImageSize) {
        throw Exception('Cover image must be less than ${(maxImageSize / (1024 * 1024)).toStringAsFixed(0)}MB. Current size: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)}MB');
      }
      
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(fileExt)) {
        throw Exception('Cover image must be JPG, PNG, or WebP format. Found: $fileExt');
      }
      
      return true;
    } catch (e) {
      print('❌ Image validation error: $e');
      rethrow;
    }
  }

  /// Upload cover image for a book
  static Future<String> uploadCoverImage(File imageFile, String bookId) async {
    try {
      print('🚀 Starting image upload for book: $bookId');
      
      _validateImageFile(imageFile);
      await _ensureBucketExists();
      
      print('📁 Reading image file bytes...');
      final bytes = await imageFile.readAsBytes();
      final fileExt = imageFile.path.split('.').last.toLowerCase();
      final fileName = '$bookId.$fileExt';
      
      print('📤 Uploading image: $fileName (${bytes.length} bytes)');

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage
            .from('book-covers')
            .remove([fileName]);
        print('🗑️ Removed existing file: $fileName');
      } catch (e) {
        print('ℹ️ No existing file to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('book-covers')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _imageMimeFromExt(fileExt),
            ),
          );
      
      print('✅ Upload successful: $uploadResult');

      var imageUrl = SupabaseConfig.client.storage
          .from('book-covers')
          .getPublicUrl(fileName);

      // Add a cache-busting query param so updated covers appear immediately
      final ts = DateTime.now().millisecondsSinceEpoch;
      if (imageUrl.contains('?')) {
        imageUrl = '$imageUrl&v=$ts';
      } else {
        imageUrl = '$imageUrl?v=$ts';
      }

      print('🌐 Generated public URL (cache-busted): $imageUrl');
      return imageUrl;
    } catch (e) {
      print('❌ Image upload failed: $e');
      
      // Handle specific RLS policy errors
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'book-covers\', \'book-covers\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow book-covers access" ON storage.objects FOR ALL USING (bucket_id = \'book-covers\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      
      throw Exception('Failed to upload cover image: $e');
    }
  }

  /// Upload cover image from bytes (web compatibility)
  static Future<String> uploadCoverImageBytes(Uint8List bytes, String bookId, String extension) async {
    try {
      print('🚀 Starting image upload (bytes) for book: $bookId');
      print('📋 Image size: ${(bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB');
      print('📋 Image extension: $extension');
      
      if (bytes.isEmpty) {
        throw Exception('Selected image file is empty or corrupted');
      }
      
      if (bytes.length > maxImageSize) {
        throw Exception('Cover image must be less than ${(maxImageSize / (1024 * 1024)).toStringAsFixed(0)}MB. Current size: ${(bytes.length / (1024 * 1024)).toStringAsFixed(2)}MB');
      }
      
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension.toLowerCase())) {
        throw Exception('Cover image must be JPG, PNG, or WebP format. Found: $extension');
      }

      await _ensureBucketExists();
      final fileName = '$bookId.${extension.toLowerCase()}';
      
      print('📤 Uploading image: $fileName');

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage
            .from('book-covers')
            .remove([fileName]);
        print('🗑️ Removed existing file: $fileName');
      } catch (e) {
        print('ℹ️ No existing file to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('book-covers')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _imageMimeFromExt(extension),
            ),
          );
          
      print('✅ Upload successful: $uploadResult');

      var imageUrl = SupabaseConfig.client.storage
          .from('book-covers')
          .getPublicUrl(fileName);

      // Add a cache-busting query param so updated covers appear immediately
      final ts = DateTime.now().millisecondsSinceEpoch;
      if (imageUrl.contains('?')) {
        imageUrl = '$imageUrl&v=$ts';
      } else {
        imageUrl = '$imageUrl?v=$ts';
      }

      print('🌐 Generated public URL (cache-busted): $imageUrl');
      return imageUrl;
    } catch (e) {
      print('❌ Image upload (bytes) failed: $e');
      
      // Handle specific RLS policy errors
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'book-covers\', \'book-covers\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow book-covers access" ON storage.objects FOR ALL USING (bucket_id = \'book-covers\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      
      throw Exception('Failed to upload cover image: $e');
    }
  }

  /// Validate audio file
  static bool _validateAudioFile(File file) {
    try {
      if (!file.existsSync()) {
        throw Exception('Selected audio file does not exist');
      }
      
      final fileSize = file.lengthSync();
      final fileExt = file.path.split('.').last.toLowerCase();
      
      print('🎵 Audio validation - File: ${file.path}');
      print('🎵 Audio validation - Size: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB');
      print('🎵 Audio validation - Extension: $fileExt');
      
      if (fileSize == 0) {
        throw Exception('Selected audio file is empty or corrupted');
      }
      
      if (fileSize > maxAudioSize) {
        throw Exception('Audio file must be less than ${(maxAudioSize / (1024 * 1024)).toStringAsFixed(0)}MB. Current size: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)}MB');
      }
      
      if (!['mp3', 'wav', 'm4a', 'aac'].contains(fileExt)) {
        throw Exception('Audio file must be MP3, WAV, M4A, or AAC format. Found: $fileExt');
      }
      
      return true;
    } catch (e) {
      print('❌ Audio validation error: $e');
      rethrow;
    }
  }

  /// Upload audiobook file
  static Future<String> uploadAudiobook(File audioFile, String bookId) async {
    try {
      print('🚀 Starting audio upload for book: $bookId');
      
      _validateAudioFile(audioFile);
      await _ensureBucketExists();
      
      print('📁 Reading audio file bytes...');
      final bytes = await audioFile.readAsBytes();
      final fileExt = audioFile.path.split('.').last.toLowerCase();
      final fileName = '$bookId.$fileExt';
      
      print('📤 Uploading audio: $fileName (${(bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB)');

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage
            .from('audiobooks')
            .remove([fileName]);
        print('🗑️ Removed existing file: $fileName');
      } catch (e) {
        print('ℹ️ No existing file to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('audiobooks')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _audioMimeFromExt(fileExt),
            ),
          );
          
      print('✅ Upload successful: $uploadResult');

      final audioUrl = SupabaseConfig.client.storage
          .from('audiobooks')
          .getPublicUrl(fileName);

      print('🌐 Generated public URL: $audioUrl');
      return audioUrl;
    } catch (e) {
      print('❌ Audio upload failed: $e');
      
      // Handle specific RLS policy errors
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'audiobooks\', \'audiobooks\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow audiobooks access" ON storage.objects FOR ALL USING (bucket_id = \'audiobooks\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      
      throw Exception('Failed to upload audiobook: $e');
    }
  }

  /// Upload audiobook from bytes (web compatibility)
  static Future<String> uploadAudiobookBytes(Uint8List bytes, String bookId, String extension) async {
    try {
      print('🚀 Starting audio upload (bytes) for book: $bookId');
      print('📋 Audio size: ${(bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB');
      print('📋 Audio extension: $extension');
      
      if (bytes.isEmpty) {
        throw Exception('Selected audio file is empty or corrupted');
      }
      
      if (bytes.length > maxAudioSize) {
        throw Exception('Audio file must be less than ${(maxAudioSize / (1024 * 1024)).toStringAsFixed(0)}MB. Current size: ${(bytes.length / (1024 * 1024)).toStringAsFixed(2)}MB');
      }
      
      if (!['mp3', 'wav', 'm4a', 'aac'].contains(extension.toLowerCase())) {
        throw Exception('Audio file must be MP3, WAV, M4A, or AAC format. Found: $extension');
      }

      await _ensureBucketExists();
      final fileName = '$bookId.${extension.toLowerCase()}';
      
      print('📤 Uploading audio: $fileName');

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage
            .from('audiobooks')
            .remove([fileName]);
        print('🗑️ Removed existing file: $fileName');
      } catch (e) {
        print('ℹ️ No existing file to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('audiobooks')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _audioMimeFromExt(extension),
            ),
          );
          
      print('✅ Upload successful: $uploadResult');

      final audioUrl = SupabaseConfig.client.storage
          .from('audiobooks')
          .getPublicUrl(fileName);

      print('🌐 Generated public URL: $audioUrl');
      return audioUrl;
    } catch (e) {
      print('❌ Audio upload (bytes) failed: $e');
      
      // Handle specific RLS policy errors
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'audiobooks\', \'audiobooks\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow audiobooks access" ON storage.objects FOR ALL USING (bucket_id = \'audiobooks\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      
      throw Exception('Failed to upload audiobook: $e');
    }
  }

  /// Delete file from storage
  static Future<void> deleteFile(String filePath, String bucketName) async {
    try {
      await SupabaseConfig.client.storage
          .from(bucketName)
          .remove([filePath]);
    } catch (e) {
      throw Exception('Failed to delete file: $e');
    }
  }

  /// Upload quote image for a quote
  static Future<String> uploadQuoteImage(File imageFile, String quoteId) async {
    try {
      print('🚀 Starting quote image upload for quote: $quoteId');
      
      _validateImageFile(imageFile);
      await _ensureBucketExists();
      
      print('📁 Reading image file bytes...');
      final bytes = await imageFile.readAsBytes();
      final fileExt = imageFile.path.split('.').last.toLowerCase();
      final fileName = '$quoteId.$fileExt';
      
      print('📤 Uploading quote image: $fileName (${bytes.length} bytes)');

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage
            .from('quote-images')
            .remove([fileName]);
        print('🗑️ Removed existing file: $fileName');
      } catch (e) {
        print('ℹ️ No existing file to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('quote-images')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _imageMimeFromExt(fileExt),
            ),
          );
      
      print('✅ Upload successful: $uploadResult');

      final imageUrl = SupabaseConfig.client.storage
          .from('quote-images')
          .getPublicUrl(fileName);

      print('🌐 Generated public URL: $imageUrl');
      return imageUrl;
    } catch (e) {
      print('❌ Quote image upload failed: $e');
      
      // Handle specific RLS policy errors
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'quote-images\', \'quote-images\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow quote-images access" ON storage.objects FOR ALL USING (bucket_id = \'quote-images\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      
      throw Exception('Failed to upload quote image: $e');
    }
  }

  /// Upload quote image from bytes (web compatibility)
  static Future<String> uploadQuoteImageBytes(Uint8List bytes, String quoteId, String extension) async {
    try {
      print('🚀 Starting quote image upload (bytes) for quote: $quoteId');
      print('📋 Image size: ${(bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB');
      print('📋 Image extension: $extension');
      
      if (bytes.isEmpty) {
        throw Exception('Selected image file is empty or corrupted');
      }
      
      if (bytes.length > maxImageSize) {
        throw Exception('Quote image must be less than ${(maxImageSize / (1024 * 1024)).toStringAsFixed(0)}MB. Current size: ${(bytes.length / (1024 * 1024)).toStringAsFixed(2)}MB');
      }
      
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension.toLowerCase())) {
        throw Exception('Quote image must be JPG, PNG, or WebP format. Found: $extension');
      }

      await _ensureBucketExists();
      final fileName = '$quoteId.${extension.toLowerCase()}';
      
      print('📤 Uploading quote image: $fileName');

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage
            .from('quote-images')
            .remove([fileName]);
        print('🗑️ Removed existing file: $fileName');
      } catch (e) {
        print('ℹ️ No existing file to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('quote-images')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _imageMimeFromExt(extension),
            ),
          );
          
      print('✅ Upload successful: $uploadResult');

      final imageUrl = SupabaseConfig.client.storage
          .from('quote-images')
          .getPublicUrl(fileName);

      print('🌐 Generated public URL: $imageUrl');
      return imageUrl;
    } catch (e) {
      print('❌ Quote image upload (bytes) failed: $e');
      
      // Handle specific RLS policy errors
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'quote-images\', \'quote-images\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow quote-images access" ON storage.objects FOR ALL USING (bucket_id = \'quote-images\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      
      throw Exception('Failed to upload quote image: $e');
    }
  }

  /// Get file size recommendations
  static Map<String, String> getFileSizeRecommendations() {
    return {
      'cover_image': 'Recommended: 800x1200px (2:3 ratio), Max: 5MB, Format: JPG/PNG/WebP',
      'quote_image': 'Recommended: 800x600px (4:3 ratio), Max: 5MB, Format: JPG/PNG/WebP',
      'keypoint_image': 'Recommended: 1200x800px (3:2 ratio), Max: 5MB, Format: JPG/PNG/WebP',
      'audio_file': 'Max: 500MB, Format: MP3/WAV/M4A/AAC, Recommended bitrate: 64-128 kbps',
    };
  }

  /// Upload keypoint image (mobile/desktop file)
  static Future<String> uploadKeypointImage(File imageFile, String bookId, String keypointId) async {
    try {
      print('🚀 Starting keypoint image upload for book: $bookId, keypoint: $keypointId');
      _validateImageFile(imageFile);
      await _ensureBucketExists();

      final bytes = await imageFile.readAsBytes();
      final fileExt = imageFile.path.split('.').last.toLowerCase();
      final fileName = '${bookId}-${keypointId}.$fileExt';

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage.from('keypoint-images').remove([fileName]);
        print('🗑️ Removed existing keypoint image: $fileName');
      } catch (e) {
        print('ℹ️ No existing keypoint image to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('keypoint-images')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _imageMimeFromExt(fileExt),
            ),
          );

      print('✅ Keypoint image upload successful: $uploadResult');

      var imageUrl = SupabaseConfig.client.storage
          .from('keypoint-images')
          .getPublicUrl(fileName);

      // Cache-bust
      final ts = DateTime.now().millisecondsSinceEpoch;
      imageUrl = imageUrl.contains('?') ? '$imageUrl&v=$ts' : '$imageUrl?v=$ts';
      return imageUrl;
    } catch (e) {
      print('❌ Keypoint image upload failed: $e');
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'keypoint-images\', \'keypoint-images\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow keypoint-images access" ON storage.objects FOR ALL USING (bucket_id = \'keypoint-images\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      throw Exception('Failed to upload keypoint image: $e');
    }
  }

  /// Upload keypoint image from bytes (web)
  static Future<String> uploadKeypointImageBytes(Uint8List bytes, String bookId, String keypointId, String extension) async {
    try {
      print('🚀 Starting keypoint image upload (bytes) for book: $bookId, keypoint: $keypointId');
      if (bytes.isEmpty) {
        throw Exception('Selected image file is empty or corrupted');
      }
      if (bytes.length > maxImageSize) {
        throw Exception('Keypoint image must be less than ${(maxImageSize / (1024 * 1024)).toStringAsFixed(0)}MB. Current size: ${(bytes.length / (1024 * 1024)).toStringAsFixed(2)}MB');
      }
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension.toLowerCase())) {
        throw Exception('Keypoint image must be JPG, PNG, or WebP format. Found: $extension');
      }

      await _ensureBucketExists();
      final fileName = '${bookId}-${keypointId}.${extension.toLowerCase()}';

      // Remove existing file if it exists
      try {
        await SupabaseConfig.client.storage.from('keypoint-images').remove([fileName]);
        print('🗑️ Removed existing keypoint image: $fileName');
      } catch (e) {
        print('ℹ️ No existing keypoint image to remove: $fileName');
      }

      final uploadResult = await SupabaseConfig.client.storage
          .from('keypoint-images')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: _imageMimeFromExt(extension),
            ),
          );

      print('✅ Keypoint image upload successful: $uploadResult');

      var imageUrl = SupabaseConfig.client.storage
          .from('keypoint-images')
          .getPublicUrl(fileName);

      // Cache-bust
      final ts = DateTime.now().millisecondsSinceEpoch;
      imageUrl = imageUrl.contains('?') ? '$imageUrl&v=$ts' : '$imageUrl?v=$ts';
      return imageUrl;
    } catch (e) {
      print('❌ Keypoint image (bytes) upload failed: $e');
      if (e.toString().contains('row-level security') || e.toString().contains('403') || e.toString().contains('Unauthorized')) {
        throw Exception(
          'Storage access denied. Please run these SQL commands in Supabase Dashboard → SQL Editor:\n\n'
          '-- Fix storage bucket policies\n'
          'INSERT INTO storage.buckets (id, name, public) VALUES (\'keypoint-images\', \'keypoint-images\', true) ON CONFLICT (id) DO UPDATE SET public = true;\n'
          'CREATE POLICY "Allow keypoint-images access" ON storage.objects FOR ALL USING (bucket_id = \'keypoint-images\');\n\n'
          'After running these commands, try uploading again.'
        );
      }
      throw Exception('Failed to upload keypoint image: $e');
    }
  }

  /// Test storage configuration (for debugging)
  static Future<Map<String, dynamic>> testStorageConfiguration() async {
    final result = <String, dynamic>{
      'supabase_url': SupabaseConfig.supabaseUrl,
      'authenticated': SupabaseConfig.auth.currentUser != null,
      'user_id': SupabaseConfig.auth.currentUser?.id,
      'buckets': <String, dynamic>{},
    };

    try {
      // Test book-covers bucket
      final bookCoversList = await SupabaseConfig.client.storage.from('book-covers').list();
      result['buckets']['book-covers'] = {
        'accessible': true,
        'file_count': bookCoversList.length,
      };
    } catch (e) {
      result['buckets']['book-covers'] = {
        'accessible': false,
        'error': e.toString(),
      };
    }

    try {
      // Test audiobooks bucket
      final audiobooksList = await SupabaseConfig.client.storage.from('audiobooks').list();
      result['buckets']['audiobooks'] = {
        'accessible': true,
        'file_count': audiobooksList.length,
      };
    } catch (e) {
      result['buckets']['audiobooks'] = {
        'accessible': false,
        'error': e.toString(),
      };
    }

    try {
      // Test quote-images bucket
      final quoteImagesList = await SupabaseConfig.client.storage.from('quote-images').list();
      result['buckets']['quote-images'] = {
        'accessible': true,
        'file_count': quoteImagesList.length,
      };
    } catch (e) {
      result['buckets']['quote-images'] = {
        'accessible': false,
        'error': e.toString(),
      };
    }

    return result;
  }
}