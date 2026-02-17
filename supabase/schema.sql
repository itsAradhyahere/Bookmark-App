-- ============================================
-- Smart Bookmark App - Database Schema
-- ============================================

-- Create bookmarks table
CREATE TABLE bookmarks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  title TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create index for faster queries by user
CREATE INDEX idx_bookmarks_user_id ON bookmarks(user_id);

-- ============================================
-- Row Level Security (RLS) Policies
-- ============================================

-- Enable RLS on bookmarks table
ALTER TABLE bookmarks ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only SELECT their own bookmarks
-- Justification: Prevents User A from reading User B's bookmarks
CREATE POLICY "Users can view own bookmarks"
  ON bookmarks FOR SELECT
  USING (auth.uid() = user_id);

-- Policy: Users can only INSERT bookmarks with their own user_id
-- Justification: Prevents inserting bookmarks with spoofed user_id
CREATE POLICY "Users can insert own bookmarks"
  ON bookmarks FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Policy: Users can only DELETE their own bookmarks
-- Justification: Prevents deleting another user's bookmarks
CREATE POLICY "Users can delete own bookmarks"
  ON bookmarks FOR DELETE
  USING (auth.uid() = user_id);

-- NOTE: No UPDATE policy is created because editing bookmarks
-- is explicitly out of scope per requirements

-- ============================================
-- Enable Realtime
-- ============================================

-- Add bookmarks table to realtime publication
ALTER PUBLICATION supabase_realtime ADD TABLE bookmarks;
