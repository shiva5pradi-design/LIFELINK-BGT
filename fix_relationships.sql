-- ==========================================
-- FIX: FOREIGN KEY RELATIONSHIP & PERMISSIONS
-- Run this in Supabase SQL Editor
-- ==========================================

-- 1. Ensure Profiles Table RLS allows reading
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public profiles" ON profiles;
CREATE POLICY "Public profiles"
ON profiles FOR SELECT
USING (true); -- Allow everyone (including admin) to read names

-- 2. Explicitly Link Submissions to Profiles 
-- This allows the syntax: .select('*, donor:donor_id(name)') to work
BEGIN;
  -- Drop constraint if it points to auth.users (which is default but hard to join from JS)
  ALTER TABLE donation_submissions 
  DROP CONSTRAINT IF EXISTS donation_submissions_donor_id_fkey;

  -- Point it to profiles table instead (which is publicly readable via RLS above)
  ALTER TABLE donation_submissions
  ADD CONSTRAINT donation_submissions_donor_id_fkey
  FOREIGN KEY (donor_id) 
  REFERENCES public.profiles (id)
  ON DELETE CASCADE;
COMMIT;
