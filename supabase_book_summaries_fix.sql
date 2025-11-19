-- Add missing columns to book_summaries table
ALTER TABLE public.book_summaries 
ADD COLUMN IF NOT EXISTS "aboutAuthor" text,
ADD COLUMN IF NOT EXISTS "coverImageUrl" text,
ADD COLUMN IF NOT EXISTS "textContent" text,
ADD COLUMN IF NOT EXISTS "audioUrl" text,
ADD COLUMN IF NOT EXISTS "audioDurationMinutes" integer DEFAULT 0,
ADD COLUMN IF NOT EXISTS "readingTimeMinutes" integer DEFAULT 0,
ADD COLUMN IF NOT EXISTS "keyInsights" text[] DEFAULT '{}',
ADD COLUMN IF NOT EXISTS "whatsInside" text[] DEFAULT '{}';

-- Enable RLS on book_summaries
ALTER TABLE public.book_summaries ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for book_summaries
CREATE POLICY "Allow authenticated users to view book summaries" 
ON public.book_summaries FOR SELECT 
TO authenticated USING (true);

CREATE POLICY "Allow authenticated users to insert book summaries" 
ON public.book_summaries FOR INSERT 
TO authenticated WITH CHECK (true);

CREATE POLICY "Allow authenticated users to update book summaries" 
ON public.book_summaries FOR UPDATE 
TO authenticated USING (true);

CREATE POLICY "Allow authenticated users to delete book summaries" 
ON public.book_summaries FOR DELETE 
TO authenticated USING (true);

-- Grant necessary permissions
GRANT ALL ON public.book_summaries TO authenticated;
GRANT USAGE ON SCHEMA public TO authenticated;