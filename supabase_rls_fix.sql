-- ==========================================
-- FIX: ADMIN DASHBOARD PERMISSIONS
-- Run this script in your Supabase SQL Editor
-- ==========================================

-- 1. Enable RLS on the table (best practice)
ALTER TABLE donation_submissions ENABLE ROW LEVEL SECURITY;

-- 2. Allow Donors to upload (INSERT) their own proofs
DROP POLICY IF EXISTS "Donors can upload proofs" ON donation_submissions;
CREATE POLICY "Donors can upload proofs"
ON donation_submissions FOR INSERT
WITH CHECK (auth.uid() = donor_id);

-- 3. Allow Donors to view (SELECT) their own history
DROP POLICY IF EXISTS "Donors can view own history" ON donation_submissions;
CREATE POLICY "Donors can view own history"
ON donation_submissions FOR SELECT
USING (auth.uid() = donor_id);

-- 4. Allow Admin to view (SELECT) ALL submissions
-- This uses the email stored in the Auth JWT to verify identity
DROP POLICY IF EXISTS "Admins can view all submissions" ON donation_submissions;
CREATE POLICY "Admins can view all submissions"
ON donation_submissions FOR SELECT
USING (
  (auth.jwt() ->> 'email') = 'shiva5pradi@gmail.com'
  OR 
  -- Fallback: Also allow if the user is the owner (covered above, but safe redundancy)
  auth.uid() = donor_id
);

-- 5. Allow Admin to update (UPDATE) status (Approve/Reject)
DROP POLICY IF EXISTS "Admins can update submissions" ON donation_submissions;
CREATE POLICY "Admins can update submissions"
ON donation_submissions FOR UPDATE
USING (
  (auth.jwt() ->> 'email') = 'shiva5pradi@gmail.com'
);

-- 6. (Optional) Profiles Table Access
-- Ensure admin can read donor names/phones for the dashboard
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public profiles" ON profiles;
CREATE POLICY "Public profiles"
ON profiles FOR SELECT
USING (true); -- Allow admin to read names associated with donations
