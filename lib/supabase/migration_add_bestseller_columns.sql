-- Migration to add missing columns to book_summaries table
-- Run this in Supabase Dashboard → SQL Editor if you have existing data

-- Add missing columns if they don't exist
ALTER TABLE book_summaries 
ADD COLUMN IF NOT EXISTS audio_duration_minutes INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS whats_inside TEXT[] DEFAULT '{}',
ADD COLUMN IF NOT EXISTS youll_learn TEXT[] DEFAULT '{}',
ADD COLUMN IF NOT EXISTS is_bestseller_indonesia BOOLEAN DEFAULT FALSE,
ADD COLUMN IF NOT EXISTS is_bestseller_amazon BOOLEAN DEFAULT FALSE;

-- Create indexes for the new bestseller columns to improve query performance
CREATE INDEX IF NOT EXISTS idx_book_summaries_bestseller_indonesia ON book_summaries(is_bestseller_indonesia);
CREATE INDEX IF NOT EXISTS idx_book_summaries_bestseller_amazon ON book_summaries(is_bestseller_amazon);

-- Update existing policies to include new columns (if needed)
-- The existing RLS policies should already cover these columns since they use wildcard permissions