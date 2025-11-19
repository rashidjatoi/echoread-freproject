-- Add the missing aboutAuthor column to fix the PGRST204 error
ALTER TABLE book_summaries ADD COLUMN IF NOT EXISTS aboutAuthor TEXT;

-- Update existing records with placeholder values
UPDATE book_summaries SET aboutAuthor = 
    CASE 
        WHEN author = 'Charles Duhigg' THEN 'Charles Duhigg is a Pulitzer Prize-winning journalist and author who has worked for The New York Times. He specializes in writing about business and productivity.'
        WHEN author = 'Yuval Noah Harari' THEN 'Yuval Noah Harari is an Israeli historian and professor at the Hebrew University of Jerusalem. He is known for his bestselling books about human history and the future.'
        WHEN author = 'Paulo Coelho' THEN 'Paulo Coelho is a Brazilian lyricist and novelist, best known for his novel The Alchemist. He has sold over 225 million copies of his books worldwide.'
        WHEN author = 'James Clear' THEN 'James Clear is an author, speaker, and entrepreneur focused on habits, decision making, and continuous improvement. His work has appeared in the New York Times, Time, and Entrepreneur.'
        WHEN author = 'Morgan Housel' THEN 'Morgan Housel is a partner at The Collaborative Fund and former columnist at The Motley Fool and The Wall Street Journal. He focuses on the psychology of investing and financial decision-making.'
        ELSE 'Accomplished author and expert in their field.'
    END
WHERE aboutAuthor IS NULL;