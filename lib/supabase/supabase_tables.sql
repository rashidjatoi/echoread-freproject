-- Users table (extends auth.users)
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR NOT NULL,
    display_name VARCHAR NOT NULL,
    avatar_url TEXT,
    subscription_status VARCHAR DEFAULT 'trial' CHECK (subscription_status IN ('trial', 'free', 'monthly', 'yearly')),
    trial_end_date TIMESTAMPTZ,
    current_streak INTEGER DEFAULT 0,
    total_summaries_read INTEGER DEFAULT 0,
    last_activity_date TIMESTAMPTZ,
    achievements TEXT[] DEFAULT '{}',
    favorite_categories TEXT[] DEFAULT '{}',
    preferences JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Book summaries table
CREATE TABLE IF NOT EXISTS book_summaries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR NOT NULL,
    author VARCHAR NOT NULL,
    aboutAuthor TEXT,
    category VARCHAR NOT NULL,
    cover_image_url TEXT,
    text_content TEXT,
    audio_url TEXT,
    audio_duration_minutes INTEGER DEFAULT 0,
    reading_time_minutes INTEGER DEFAULT 10,
    rating DECIMAL(3,2) DEFAULT 0.0,
    total_reviews INTEGER DEFAULT 0,
    key_insights TEXT[] DEFAULT '{}',
    whats_inside TEXT[] DEFAULT '{}',
    youll_learn TEXT[] DEFAULT '{}',
    description TEXT,
    published_date TIMESTAMPTZ DEFAULT NOW(),
    is_premium BOOLEAN DEFAULT FALSE,
    is_bestseller_indonesia BOOLEAN DEFAULT FALSE,
    is_bestseller_amazon BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- User book progress table
CREATE TABLE IF NOT EXISTS user_book_progress (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    book_id UUID NOT NULL REFERENCES book_summaries(id) ON DELETE CASCADE,
    is_downloaded BOOLEAN DEFAULT FALSE,
    is_bookmarked BOOLEAN DEFAULT FALSE,
    progress_percentage DECIMAL(5,2) DEFAULT 0.0,
    last_read_at TIMESTAMPTZ,
    audio_position_seconds INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, book_id)
);

-- Achievements table
CREATE TABLE IF NOT EXISTS achievements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR NOT NULL,
    description TEXT,
    icon_path VARCHAR,
    achievement_type VARCHAR NOT NULL CHECK (achievement_type IN ('summariesRead', 'streak', 'firstAudio', 'categoryExplorer', 'earlyBird', 'nightOwl')),
    target_value INTEGER NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- User achievements table (many-to-many relationship)
CREATE TABLE IF NOT EXISTS user_achievements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    achievement_id UUID NOT NULL REFERENCES achievements(id) ON DELETE CASCADE,
    unlocked_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, achievement_id)
);

-- Quotes table
CREATE TABLE IF NOT EXISTS quotes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    text TEXT NOT NULL,
    author VARCHAR NOT NULL,
    book_title VARCHAR,
    image_url TEXT,
    book_id UUID REFERENCES book_summaries(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- User reading sessions for analytics
CREATE TABLE IF NOT EXISTS reading_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    book_id UUID NOT NULL REFERENCES book_summaries(id) ON DELETE CASCADE,
    session_type VARCHAR NOT NULL CHECK (session_type IN ('text', 'audio')),
    duration_seconds INTEGER NOT NULL,
    completed_percentage DECIMAL(5,2) DEFAULT 0.0,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- User preferences history for recommendation engine
CREATE TABLE IF NOT EXISTS user_interactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    book_id UUID NOT NULL REFERENCES book_summaries(id) ON DELETE CASCADE,
    interaction_type VARCHAR NOT NULL CHECK (interaction_type IN ('view', 'bookmark', 'download', 'complete', 'rate')),
    interaction_value INTEGER, -- For ratings or other numeric values
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Add indexes for better performance
CREATE INDEX IF NOT EXISTS idx_users_subscription_status ON users(subscription_status);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at);
CREATE INDEX IF NOT EXISTS idx_book_summaries_category ON book_summaries(category);
CREATE INDEX IF NOT EXISTS idx_book_summaries_rating ON book_summaries(rating);
CREATE INDEX IF NOT EXISTS idx_book_summaries_published_date ON book_summaries(published_date);
CREATE INDEX IF NOT EXISTS idx_user_book_progress_user_id ON user_book_progress(user_id);
CREATE INDEX IF NOT EXISTS idx_user_book_progress_last_read ON user_book_progress(last_read_at);
CREATE INDEX IF NOT EXISTS idx_user_achievements_user_id ON user_achievements(user_id);
CREATE INDEX IF NOT EXISTS idx_reading_sessions_user_id ON reading_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_interactions_user_id ON user_interactions(user_id);

-- Add updated_at triggers
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_book_summaries_updated_at BEFORE UPDATE ON book_summaries FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_user_book_progress_updated_at BEFORE UPDATE ON user_book_progress FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();