-- Create storage buckets for Echoread app
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
  ('book-covers', 'book-covers', true, 5242880, '{"image/*"}'),
  ('audiobooks', 'audiobooks', true, 524288000, '{"audio/*"}');

-- Storage policies for book-covers bucket
CREATE POLICY "Allow authenticated uploads to book-covers" ON storage.objects
FOR INSERT WITH CHECK (bucket_id = 'book-covers' AND auth.role() = 'authenticated');

CREATE POLICY "Allow public access to book-covers" ON storage.objects
FOR SELECT USING (bucket_id = 'book-covers');

CREATE POLICY "Allow authenticated deletes from book-covers" ON storage.objects
FOR DELETE USING (bucket_id = 'book-covers' AND auth.role() = 'authenticated');

-- Storage policies for audiobooks bucket
CREATE POLICY "Allow authenticated uploads to audiobooks" ON storage.objects
FOR INSERT WITH CHECK (bucket_id = 'audiobooks' AND auth.role() = 'authenticated');

CREATE POLICY "Allow authenticated access to audiobooks" ON storage.objects
FOR SELECT USING (bucket_id = 'audiobooks' AND auth.role() = 'authenticated');

CREATE POLICY "Allow authenticated deletes from audiobooks" ON storage.objects
FOR DELETE USING (bucket_id = 'audiobooks' AND auth.role() = 'authenticated');