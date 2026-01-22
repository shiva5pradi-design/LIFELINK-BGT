-- ==========================================
-- FIX: STORAGE PERMISSIONS & DATA JOIN
-- Run this in Supabase SQL Editor
-- ==========================================

-- 1. Grant Access to Storage Objects (Images)
-- Allow public read access to 'donation-proofs' bucket so Admin can see them
-- (Safe because the folder names are random GUIDs)
BEGIN;
  -- Update bucket to be public
  UPDATE storage.buckets
  SET public = true
  WHERE id = 'donation-proofs';

  -- Ensure policy exists for public read
  DROP POLICY IF EXISTS "Public Access to Proofs" ON storage.objects;
  CREATE POLICY "Public Access to Proofs"
  ON storage.objects FOR SELECT
  USING ( bucket_id = 'donation-proofs' );
COMMIT;

-- 2. Grant Access to Profiles Table for JOIN
-- The Admin Dashboard needs to join 'donation_submissions' with 'profiles' table
-- to get donor name, blood group, etc.
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Allow Admin to read ALL profiles
DROP POLICY IF EXISTS "Admins can view all profiles" ON profiles;
CREATE POLICY "Admins can view all profiles"
ON profiles FOR SELECT
USING (
  (auth.jwt() ->> 'email') = 'shiva5pradi@gmail.com'
  OR
  auth.uid() = id -- Users see their own
  OR 
  is_donor = true -- Public can see donors (if we want that)
);

-- Force enable RLS on submissions again just to be sure
ALTER TABLE donation_submissions ENABLE ROW LEVEL SECURITY;
