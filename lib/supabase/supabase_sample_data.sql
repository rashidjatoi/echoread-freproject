CREATE OR REPLACE FUNCTION insert_user_to_auth(
    email text,
    password text
) RETURNS UUID AS $$
DECLARE
  user_id uuid;
  encrypted_pw text;
BEGIN
  user_id := gen_random_uuid();
  encrypted_pw := crypt(password, gen_salt('bf'));
  
  INSERT INTO auth.users
    (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, recovery_sent_at, last_sign_in_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, email_change, email_change_token_new, recovery_token)
  VALUES
    (gen_random_uuid(), user_id, 'authenticated', 'authenticated', email, encrypted_pw, '2023-05-03 19:41:43.585805+00', '2023-04-22 13:10:03.275387+00', '2023-04-22 13:10:31.458239+00', '{"provider":"email","providers":["email"]}', '{}', '2023-05-03 19:41:43.580424+00', '2023-05-03 19:41:43.585948+00', '', '', '', '');
  
  INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  VALUES
    (gen_random_uuid(), user_id, format('{"sub":"%s","email":"%s"}', user_id::text, email)::jsonb, 'email', '2023-05-03 19:41:43.582456+00', '2023-05-03 19:41:43.582497+00', '2023-05-03 19:41:43.582497+00');
  
  RETURN user_id;
END;
$$ LANGUAGE plpgsql;


-- Clear existing data (optional, for development/testing)
TRUNCATE TABLE user_interactions CASCADE;
TRUNCATE TABLE reading_sessions CASCADE;
TRUNCATE TABLE user_achievements CASCADE;
TRUNCATE TABLE achievements CASCADE;
TRUNCATE TABLE user_book_progress CASCADE;
TRUNCATE TABLE quotes CASCADE;
TRUNCATE TABLE book_summaries CASCADE;
TRUNCATE TABLE users CASCADE;
TRUNCATE TABLE auth.users CASCADE;

-- Insert users into auth.users and then into the public.users table
INSERT INTO auth.users (id, email, password, raw_app_meta_data, raw_user_meta_data, email_confirmed_at, created_at, updated_at)
SELECT
    insert_user_to_auth('john.doe@example.com', 'password123') AS id,
    'john.doe@example.com',
    crypt('password123', gen_salt('bf')),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{}'::jsonb,
    NOW(),
    NOW(),
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'john.doe@example.com');

INSERT INTO auth.users (id, email, password, raw_app_meta_data, raw_user_meta_data, email_confirmed_at, created_at, updated_at)
SELECT
    insert_user_to_auth('jane.smith@example.com', 'securepass') AS id,
    'jane.smith@example.com',
    crypt('securepass', gen_salt('bf')),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{}'::jsonb,
    NOW(),
    NOW(),
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'jane.smith@example.com');

INSERT INTO auth.users (id, email, password, raw_app_meta_data, raw_user_meta_data, email_confirmed_at, created_at, updated_at)
SELECT
    insert_user_to_auth('alice.wonder@example.com', 'alicepass') AS id,
    'alice.wonder@example.com',
    crypt('alicepass', gen_salt('bf')),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{}'::jsonb,
    NOW(),
    NOW(),
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'alice.wonder@example.com');

-- Insert into public.users
INSERT INTO public.users (id, email, display_name, avatar_url, subscription_status, trial_end_date, current_streak, total_summaries_read, last_activity_date, achievements, favorite_categories, preferences, created_at, updated_at)
SELECT
    (SELECT id FROM auth.users WHERE email = 'john.doe@example.com'),
    'john.doe@example.com',
    'John Doe',
    'https://example.com/avatars/john.jpg',
    'monthly',
    NULL,
    5,
    12,
    NOW() - INTERVAL '1 day',
    '{"First Read", "5-Day Streak"}',
    '{"Self-Help", "Business"}',
    '{"theme": "dark", "notifications": true}'::jsonb,
    NOW() - INTERVAL '30 days',
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM public.users WHERE email = 'john.doe@example.com');

INSERT INTO public.users (id, email, display_name, avatar_url, subscription_status, trial_end_date, current_streak, total_summaries_read, last_activity_date, achievements, favorite_categories, preferences, created_at, updated_at)
SELECT
    (SELECT id FROM auth.users WHERE email = 'jane.smith@example.com'),
    'jane.smith@example.com',
    'Jane Smith',
    'https://example.com/avatars/jane.jpg',
    'trial',
    NOW() + INTERVAL '7 days',
    2,
    3,
    NOW() - INTERVAL '2 days',
    '{"First Read"}',
    '{"Technology", "Health"}',
    '{"theme": "light", "notifications": false}'::jsonb,
    NOW() - INTERVAL '14 days',
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM public.users WHERE email = 'jane.smith@example.com');

INSERT INTO public.users (id, email, display_name, avatar_url, subscription_status, trial_end_date, current_streak, total_summaries_read, last_activity_date, achievements, favorite_categories, preferences, created_at, updated_at)
SELECT
    (SELECT id FROM auth.users WHERE email = 'alex.wilson@example.com'),
    'alex.wilson@example.com',
    'Alex Wilson',
    NULL,
    'yearly',
    NULL,
    10,
    25,
    NOW(),
    '{"First Read", "5-Day Streak", "Audio Enthusiast"}',
    '{"Finance", "Personal Development"}',
    '{"theme": "auto", "notifications": true}'::jsonb,
    NOW() - INTERVAL '60 days',
    NOW()


-- Insert book summaries
INSERT INTO book_summaries (id, title, author, aboutAuthor, category, cover_image_url, text_content, audio_url, reading_time_minutes, rating, total_reviews, key_insights, description, published_date, is_premium, created_at, updated_at)
SELECT
    gen_random_uuid(),
    'The Power of Habit',
    'Charles Duhigg',
    'Charles Duhigg is a Pulitzer Prize-winning journalist and author who has worked for The New York Times. He specializes in writing about business and productivity.',
    'Self-Help',
    'https://example.com/covers/power_of_habit.jpg',
    'This summary explores the science behind habit formation...',
    'https://example.com/audio/power_of_habit.mp3',
    15,
    4.7,
    150,
    '{"Habit Loop", "Keystone Habits", "Willpower"}',
    'A fascinating look at how habits work and how to change them.',
    '2012-02-28 00:00:00+00',
    TRUE,
    NOW() - INTERVAL '60 days',
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM book_summaries WHERE title = 'The Power of Habit');

INSERT INTO book_summaries (id, title, author, aboutAuthor, category, cover_image_url, text_content, audio_url, reading_time_minutes, rating, total_reviews, key_insights, description, published_date, is_premium, created_at, updated_at)
SELECT
    gen_random_uuid(),
    'Sapiens: A Brief History of Humankind',
    'Yuval Noah Harari',
    'Yuval Noah Harari is an Israeli historian and professor at the Hebrew University of Jerusalem. He is known for his bestselling books about human history and the future.',
    'History',
    'https://example.com/covers/sapiens.jpg',
    'A summary of the global bestseller that examines the history of humanity...',
    'https://example.com/audio/sapiens.mp3',
    20,
    4.9,
    200,
    '{"Cognitive Revolution", "Agricultural Revolution", "Scientific Revolution"}',
    'An epic journey through the history of our species.',
    '2014-09-04 00:00:00+00',
    TRUE,
    NOW() - INTERVAL '90 days',
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM book_summaries WHERE title = 'Sapiens: A Brief History of Humankind');

INSERT INTO book_summaries (id, title, author, aboutAuthor, category, cover_image_url, text_content, audio_url, reading_time_minutes, rating, total_reviews, key_insights, description, published_date, is_premium, created_at, updated_at)
SELECT
    gen_random_uuid(),
    'The Alchemist',
    'Paulo Coelho',
    'Paulo Coelho is a Brazilian lyricist and novelist, best known for his novel The Alchemist. He has sold over 225 million copies of his books worldwide.',
    'Fiction',
    'https://example.com/covers/alchemist.jpg',
    'The story of Santiago, an Andalusian shepherd boy who journeys in search of a treasure...',
    'https://example.com/audio/alchemist.mp3',
    10,
    4.5,
    180,
    '{"Personal Legend", "Omens", "Soul of the World"}',
    'A timeless fable about following your dreams.',
    '1988-01-01 00:00:00+00',
    FALSE,
    NOW() - INTERVAL '120 days',
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM book_summaries WHERE title = 'The Alchemist');

INSERT INTO book_summaries (id, title, author, aboutAuthor, category, cover_image_url, text_content, audio_url, reading_time_minutes, rating, total_reviews, key_insights, description, published_date, is_premium, created_at, updated_at)
SELECT
    gen_random_uuid(),
    'Atomic Habits',
    'James Clear',
    'James Clear is an author, speaker, and entrepreneur focused on habits, decision making, and continuous improvement. His work has appeared in the New York Times, Time, and Entrepreneur.',
    'Self-Help',
    'https://example.com/covers/atomic_habits.jpg',
    'An easy-to-understand guide to building good habits and breaking bad ones...',
    'https://example.com/audio/atomic_habits.mp3',
    18,
    4.8,
    250,
    '{"Four Laws of Behavior Change", "Identity-Based Habits", "Compounding Effect"}',
    'Tiny changes, remarkable results.',
    '2018-10-16 00:00:00+00',
    TRUE,
    NOW() - INTERVAL '45 days',
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM book_summaries WHERE title = 'Atomic Habits');

INSERT INTO book_summaries (id, title, author, aboutAuthor, category, cover_image_url, text_content, audio_url, reading_time_minutes, rating, total_reviews, key_insights, description, published_date, is_premium, created_at, updated_at)
SELECT
    gen_random_uuid(),
    'The Psychology of Money',
    'Morgan Housel',
    'Morgan Housel is a partner at The Collaborative Fund and former columnist at The Motley Fool and The Wall Street Journal. He focuses on the psychology of investing and financial decision-making.',
    'Finance',
    'https://example.com/covers/psychology_of_money.jpg',
    'Timeless lessons on wealth, greed, and happiness...',
    'https://example.com/audio/psychology_of_money.mp3',
    12,
    4.6,
    100,
    '{"Luck and Risk", "Compounding", "Saving Money"}',
    'Doing well with money isn''t necessarily about what you know. It''s about how you behave.',
    '2020-09-08 00:00:00+00',
    FALSE,
    NOW() - INTERVAL '30 days',
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM book_summaries WHERE title = 'The Psychology of Money');

-- Insert user book progress
INSERT INTO user_book_progress (id, user_id, book_id, is_downloaded, is_bookmarked, progress_percentage, last_read_at, audio_position_seconds, created_at, updated_at)
SELECT
    gen_random_uuid(),
    (SELECT id FROM public.users WHERE email = 'john.doe@example.com'),
    (SELECT id FROM book_summaries WHERE title = 'The Power of Habit'),
    TRUE,
    TRUE,
    75.50,
    NOW() - INTERVAL '1 day',
    900,
    NOW() - INTERVAL '10 days',
    NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM user_book_progress
    WHERE user_id = (SELECT id FROM public.users WHERE email = 'john.doe@example.com')
    AND book_id = (SELECT id FROM book_summaries WHERE title = 'The Power of Habit')
);

INSERT INTO user_book_progress (id, user_id, book_id, is_downloaded, is_bookmarked, progress_percentage, last_read_at, audio_position_seconds, created_at, updated_at)
SELECT
    gen_random_uuid(),
    (SELECT id FROM public.users WHERE email = 'john.doe@example.com'),
    (SELECT id FROM book_summaries WHERE title = 'Sapiens: A Brief History of Humankind'),
    FALSE,
    TRUE,
    20.00,
    NOW() - INTERVAL '3 days',
    240,
    NOW() - INTERVAL '15 days',
    NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM user_book_progress
    WHERE user_id = (SELECT id FROM public.users WHERE email = 'john.doe@example.com')
    AND book_id = (SELECT id FROM book_summaries WHERE title = 'Sapiens: A Brief History of Humankind')
);

INSERT INTO user_book_progress (id, user_id, book_id, is_downloaded, is_bookmarked, progress_percentage, last_read_at, audio_position_seconds, created_at, updated_at)
SELECT
    gen_random_uuid(),
    (SELECT id FROM public.users WHERE email = 'jane.smith@example.com'),
    (SELECT id FROM book_summaries WHERE title = 'The Alchemist'),
    TRUE,
    FALSE,
    50.00,
    NOW() - INTERVAL '2 days',
    300,
    NOW() - INTERVAL '4 days',
    NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM user_book_progress
    WHERE user_id = (SELECT id FROM public.users WHERE email = 'jane.smith@example.com')
    AND book_id = (SELECT id FROM book_summaries WHERE title = 'The Alchemist')
);

INSERT INTO user_book_progress (id, user_id, book_id, is_downloaded, is_bookmarked, progress_percentage, last_read_at, audio_position_seconds, created_at, updated_at)
SELECT
    gen_random_uuid(),
    (SELECT id FROM public.users WHERE email = 'alice.wonder@example.com'),
    (SELECT id FROM book_summaries WHERE title = 'Atomic Habits'),
    FALSE,
    TRUE,
    10.00,
    NOW() - INTERVAL '1 day',
    100,
    NOW() - INTERVAL '7 days',
    NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM user_book_progress
    WHERE user_id = (SELECT id FROM public.users WHERE email = 'alice.wonder@example.com')
    AND book_id = (SELECT id FROM book_summaries WHERE title = 'Atomic Habits')
);

-- Insert achievements
INSERT INTO achievements (id, title, description, icon_path, achievement_type, target_value, created_at)
SELECT
    gen_random_uuid(),
    'First Read',
    'Completed your first book summary!',
    '/icons/first_read.png',
    'summariesRead',
    1,
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM achievements WHERE title = 'First Read');

INSERT INTO achievements (id, title, description, icon_path, achievement_type, target_value, created_at)
SELECT
    gen_random_uuid(),
    '5-Day Streak',
    'Read a summary for 5 consecutive days.',
    '/icons/5_day_streak.png',
    'streak',
    5,
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM achievements WHERE title = '5-Day Streak');

INSERT INTO achievements (id, title, description, icon_path, achievement_type, target_value, created_at)
SELECT
    gen_random_uuid(),
    'Audio Enthusiast',
    'Listened to your first audio summary.',
    '/icons/audio_enthusiast.png',
    'firstAudio',
    1,
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM achievements WHERE title = 'Audio Enthusiast');

INSERT INTO achievements (id, title, description, icon_path, achievement_type, target_value, created_at)
SELECT
    gen_random_uuid(),
    'Category Explorer',
    'Read summaries from 3 different categories.',
    '/icons/category_explorer.png',
    'categoryExplorer',
    3,
    NOW()
WHERE NOT EXISTS (SELECT 1 FROM achievements WHERE title = 'Category Explorer');

-- Insert user achievements
INSERT INTO user_achievements (id, user_id, achievement_id, unlocked_at, UNIQUE(user_id, achievement_id))
SELECT
    gen_random_uuid(),
    (SELECT id FROM public.users WHERE email = 'john.doe@example.com'),
    (SELECT id FROM achievements WHERE title = 'First Read'),
    NOW() - INTERVAL '25 days'
WHERE NOT EXISTS (
    SELECT 1 FROM user_achievements
    WHERE user_id = (SELECT id FROM public.users WHERE email = 'john.doe@example.com')
    AND achievement_id = (SELECT id FROM achievements WHERE title = 'First Read')
);

INSERT INTO user_achievements (id, user_id, achievement_id, unlocked_at, UNIQUE(user_id, achievement_id))
SELECT
    gen_random_uuid(),
    (SELECT id FROM public.users WHERE email = 'john.doe@example.com'),
    (SELECT id FROM achievements WHERE title = '5-Day Streak'),
    NOW() - INTERVAL '10 days'
WHERE NOT EXISTS (
    SELECT 1 FROM