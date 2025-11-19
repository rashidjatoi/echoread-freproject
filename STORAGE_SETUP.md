# Supabase Storage Setup for Echoread

## Overview
This app requires a Supabase storage bucket called `book-assets` to store book cover images and audiobook files.

## Setup Instructions

### Option 1: Run SQL Commands (Recommended)
1. Go to your Supabase project dashboard
2. Navigate to SQL Editor
3. Copy and paste the contents of `supabase_storage_setup.sql`
4. Run the commands step by step

### Option 2: Use Supabase Dashboard
1. Go to Storage in your Supabase dashboard
2. Create a new bucket named `book-assets`
3. Make it public
4. Set file size limit to 500MB
5. Add allowed MIME types:
   - image/jpeg
   - image/jpg
   - image/png
   - image/webp
   - audio/mpeg
   - audio/mp3
   - audio/wav
   - audio/m4a
   - audio/aac

## File Size Limits
- **Cover Images**: Maximum 5MB
  - Recommended size: 800x1200px (2:3 ratio)
  - Supported formats: JPG, PNG, WebP
- **Audio Files**: Maximum 500MB
  - Supported formats: MP3, WAV, M4A, AAC
  - Recommended bitrate: 64-128 kbps

## Troubleshooting

### "Bucket not found" Error
- Ensure the storage bucket `book-assets` exists
- Check that bucket is marked as public
- Verify RLS policies are set correctly

### File Upload Errors
- Check file size limits
- Verify file formats are supported
- Ensure proper network connectivity

### Permission Errors
- Verify user is authenticated
- Check RLS policies in Supabase
- Ensure bucket permissions are set correctly

## Security Notes
- The bucket is configured as public for read access (required for displaying images/audio)
- Upload permissions are restricted to authenticated users only
- All file operations are logged in Supabase