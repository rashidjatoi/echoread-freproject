-- Make book_title optional in quotes table
-- Run this in Supabase SQL Editor

ALTER TABLE quotes ALTER COLUMN book_title DROP NOT NULL;

-- Verify the change
SELECT column_name, is_nullable, data_type 
FROM information_schema.columns 
WHERE table_name = 'quotes' AND column_name = 'book_title';