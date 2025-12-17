-- ========================================
-- Supabase Tables for Premium Features
-- Run this SQL in your Supabase SQL Editor
-- ========================================

-- Report Votes Table
CREATE TABLE IF NOT EXISTS report_votes (
    id SERIAL PRIMARY KEY,
    report_id INTEGER REFERENCES reports(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(report_id, user_id)
);

-- Report Thanks Table
CREATE TABLE IF NOT EXISTS report_thanks (
    id SERIAL PRIMARY KEY,
    report_id INTEGER REFERENCES reports(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(report_id, user_id)
);

-- Report Comments Table
CREATE TABLE IF NOT EXISTS report_comments (
    id SERIAL PRIMARY KEY,
    report_id INTEGER REFERENCES reports(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ========================================
-- Row Level Security Policies
-- ========================================

-- Enable RLS
ALTER TABLE report_votes ENABLE ROW LEVEL SECURITY;
ALTER TABLE report_thanks ENABLE ROW LEVEL SECURITY;
ALTER TABLE report_comments ENABLE ROW LEVEL SECURITY;

-- Votes: Anyone can read, authenticated users can insert/delete their own
CREATE POLICY "Anyone can read votes" ON report_votes
    FOR SELECT USING (true);

CREATE POLICY "Users can create their own votes" ON report_votes
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own votes" ON report_votes
    FOR DELETE USING (auth.uid() = user_id);

-- Thanks: Same as votes
CREATE POLICY "Anyone can read thanks" ON report_thanks
    FOR SELECT USING (true);

CREATE POLICY "Users can create their own thanks" ON report_thanks
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own thanks" ON report_thanks
    FOR DELETE USING (auth.uid() = user_id);

-- Comments: Anyone can read, authenticated users can insert/update/delete their own
CREATE POLICY "Anyone can read comments" ON report_comments
    FOR SELECT USING (true);

CREATE POLICY "Users can create their own comments" ON report_comments
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own comments" ON report_comments
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own comments" ON report_comments
    FOR DELETE USING (auth.uid() = user_id);

-- ========================================
-- Indexes for Performance
-- ========================================

CREATE INDEX IF NOT EXISTS idx_report_votes_report_id ON report_votes(report_id);
CREATE INDEX IF NOT EXISTS idx_report_votes_user_id ON report_votes(user_id);
CREATE INDEX IF NOT EXISTS idx_report_thanks_report_id ON report_thanks(report_id);
CREATE INDEX IF NOT EXISTS idx_report_comments_report_id ON report_comments(report_id);
CREATE INDEX IF NOT EXISTS idx_report_comments_created_at ON report_comments(created_at);

