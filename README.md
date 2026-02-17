# Smart Bookmark App

A production-grade bookmark management application with real-time sync across tabs, built with Next.js 14 (App Router), Supabase, and Tailwind CSS.

## Live Demo

**Vercel URL:** https://smart-booking-app-sable.vercel.app

## Features

- **Google OAuth Authentication** - Sign in with Google only
- **Private Bookmarks** - Each user can only see their own bookmarks
- **Real-time Sync** - Changes appear instantly across all open tabs
- **Secure by Design** - Row Level Security (RLS) enforced at database level

## Tech Stack

- **Next.js 14** - App Router
- **Supabase** - Auth, Database, Realtime
- **Tailwind CSS** - Styling
- **Vercel** - Deployment

## Architecture

```
src/
├── app/
│   ├── auth/
│   │   ├── callback/route.ts    # OAuth callback handler
│   │   └── auth-code-error/     # Error page
│   ├── globals.css
│   ├── layout.tsx               # Root layout
│   └── page.tsx                 # Main page (Server Component)
├── components/
│   ├── AuthButton.tsx           # Google sign-in/out (Client)
│   ├── AddBookmarkForm.tsx      # Add bookmark form (Client)
│   ├── BookmarkList.tsx         # List with realtime (Client)
│   └── BookmarkItem.tsx         # Single bookmark (Client)
├── lib/
│   └── supabase/
│       ├── client.ts            # Browser client
│       ├── server.ts            # Server client
│       ├── middleware.ts        # Session refresh
│       └── types.ts             # TypeScript types
└── middleware.ts                # Next.js middleware
```

### Server vs Client Components

- **Server Components**: Initial data fetching, auth checks (`page.tsx`)
- **Client Components**: Interactivity, OAuth flow, realtime subscriptions

## Database Schema

### Table: `bookmarks`

```sql
CREATE TABLE bookmarks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  title TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for faster queries by user
CREATE INDEX idx_bookmarks_user_id ON bookmarks(user_id);
```

## Row Level Security (RLS) Policies

RLS ensures data isolation at the database level. Even if client code is compromised, users cannot access other users' data.

```sql
-- Enable RLS
ALTER TABLE bookmarks ENABLE ROW LEVEL SECURITY;

-- SELECT: Users can only read their own bookmarks
CREATE POLICY "Users can view own bookmarks"
  ON bookmarks FOR SELECT
  USING (auth.uid() = user_id);

-- INSERT: Users can only insert bookmarks with their own user_id
CREATE POLICY "Users can insert own bookmarks"
  ON bookmarks FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- DELETE: Users can only delete their own bookmarks
CREATE POLICY "Users can delete own bookmarks"
  ON bookmarks FOR DELETE
  USING (auth.uid() = user_id);

-- No UPDATE policy: Editing is explicitly forbidden
```

### Policy Justification

| Policy | Purpose |
|--------|---------|
| SELECT | Prevents User A from querying User B's bookmarks |
| INSERT | Prevents inserting bookmarks with a spoofed user_id |
| DELETE | Prevents deleting another user's bookmarks |
| No UPDATE | Editing is out of scope per requirements |

## Realtime Implementation

The `BookmarkList` component subscribes to Postgres changes:

```typescript
useEffect(() => {
  const channel = supabase
    .channel("bookmarks-realtime")
    .on("postgres_changes", {
      event: "INSERT",
      schema: "public",
      table: "bookmarks",
      filter: `user_id=eq.${userId}`,
    }, (payload) => {
      setBookmarks(prev => [payload.new, ...prev]);
    })
    .on("postgres_changes", {
      event: "DELETE",
      schema: "public",
      table: "bookmarks",
      filter: `user_id=eq.${userId}`,
    }, (payload) => {
      setBookmarks(prev => prev.filter(b => b.id !== payload.old.id));
    })
    .subscribe();

  return () => {
    supabase.removeChannel(channel);
  };
}, [supabase, userId]);
```

**Key Points:**
- Subscribes only to current user's changes via `filter`
- Cleanup on unmount prevents memory leaks
- No polling - pure WebSocket subscription

## Setup Instructions

### 1. Clone and Install

```bash
git clone <repository-url>
cd smart-bookmark-app
npm install
```

### 2. Supabase Project Setup

1. Go to [supabase.com](https://supabase.com) and create a new project
2. Note your **Project URL** and **Anon Key** from Settings > API

### 3. Database Setup

Run this SQL in Supabase SQL Editor:

```sql
-- Create bookmarks table
CREATE TABLE bookmarks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  title TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create index
CREATE INDEX idx_bookmarks_user_id ON bookmarks(user_id);

-- Enable RLS
ALTER TABLE bookmarks ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Users can view own bookmarks"
  ON bookmarks FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own bookmarks"
  ON bookmarks FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own bookmarks"
  ON bookmarks FOR DELETE
  USING (auth.uid() = user_id);
```

### 4. Enable Realtime

In Supabase Dashboard:
1. Go to **Database > Replication**
2. Enable replication for the `bookmarks` table
3. Or run: `ALTER PUBLICATION supabase_realtime ADD TABLE bookmarks;`

### 5. Google OAuth Setup

#### In Google Cloud Console:
1. Go to [console.cloud.google.com](https://console.cloud.google.com)
2. Create a new project or select existing
3. Go to **APIs & Services > Credentials**
4. Create **OAuth 2.0 Client ID** (Web application)
5. Add Authorized redirect URIs:
   - `http://localhost:3000/auth/callback` (local)
   - `https://<your-supabase-project>.supabase.co/auth/v1/callback` (Supabase)

#### In Supabase Dashboard:
1. Go to **Authentication > Providers**
2. Enable **Google**
3. Enter your **Client ID** and **Client Secret**
4. Add Site URL: `http://localhost:3000` (dev) or your Vercel URL (prod)
5. Add Redirect URLs:
   - `http://localhost:3000/auth/callback`
   - `https://your-app.vercel.app/auth/callback`

### 6. Environment Variables

Create `.env.local`:

```env
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
```

### 7. Run Locally

```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

## Vercel Deployment

### 1. Push to GitHub

```bash
git add .
git commit -m "Initial commit"
git push origin main
```

### 2. Deploy on Vercel

1. Go to [vercel.com](https://vercel.com)
2. Import your GitHub repository
3. Add environment variables:
   - `NEXT_PUBLIC_SUPABASE_URL`
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY`
4. Deploy

### 3. Update OAuth Redirect URLs

After deployment, add your Vercel URL to:
- Google Cloud Console (Authorized redirect URIs)
- Supabase Authentication settings (Redirect URLs)

## Problems Faced and Solutions

### 1. Session Not Persisting After OAuth Redirect

**Problem:** After Google login, session was lost on page refresh.

**Solution:** Implemented proper cookie handling using `@supabase/ssr` package with server and client utilities. The middleware refreshes the session on every request.

### 2. Realtime DELETE Events Not Filtered Properly

**Problem:** Supabase realtime subscriptions with `filter` parameter don't work for DELETE events. The filter `user_id=eq.${userId}` worked for INSERT but not DELETE.

**Solution:** 
- Removed filter from DELETE subscription
- Added client-side filtering to check if deleted bookmark belongs to current user
- Used `payload.old.user_id` to verify ownership before removing from state

### 3. Bookmarks Not Showing Immediately After Add/Delete

**Problem:** After adding or deleting a bookmark, the UI didn't update immediately. Users had to refresh the page.

**Root Cause:** Next.js aggressive caching combined with Server Components. Even with `router.refresh()` and `revalidatePath()`, the data wasn't updating.

**Solution:** 
- Switched from Server Actions to client-side state management
- Created `BookmarksContainer` component that manages all bookmark state
- Used optimistic updates: update local state immediately, then sync with database
- Added realtime subscriptions for cross-tab sync

### 4. RLS Blocking All Operations

**Problem:** After enabling RLS, all queries returned empty.

**Solution:** Created explicit policies for SELECT, INSERT, and DELETE operations. Verified `auth.uid()` was being correctly set by ensuring proper session handling in middleware.

### 5. TypeScript Errors with Supabase Types

**Problem:** TypeScript `never` type errors when inserting/querying bookmarks.

**Solution:** Simplified Supabase client creation by removing generic Database type parameter. Created manual type definitions in `types.ts` for bookmark operations.

### 6. OAuth Redirect URL Mismatch

**Problem:** Google OAuth failing with redirect_uri_mismatch error after deploying to Vercel.

**Solution:** 
- Added production URL to Google Cloud Console (Authorized JavaScript origins)
- Updated Supabase Authentication settings with Vercel URL
- Added `/auth/callback` redirect URL in Supabase for the production domain

## Validation Checklist

- [x] Google login works with any account
- [x] Bookmark isolation across users (RLS enforced)
- [x] Realtime sync across tabs
- [x] Delete permissions enforced via RLS
- [x] App works in production on Vercel

## License

MIT
# Bookmark-App
