-- PART 2: Schema & Admin Control
-- Run this in Production Supabase SQL Editor

-- 1. Add approval-related columns to requests table
ALTER TABLE requests 
  ADD COLUMN IF NOT EXISTS approval_status TEXT DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES auth.users(id),
  ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMP WITH TIME ZONE,
  ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

-- 2. Add constraint to ensure valid approval statuses
ALTER TABLE requests 
  DROP CONSTRAINT IF EXISTS requests_approval_status_check;

ALTER TABLE requests 
  ADD CONSTRAINT requests_approval_status_check 
  CHECK (approval_status IN ('pending', 'approved', 'rejected'));

-- 3. Create index for faster filtering
CREATE INDEX IF NOT EXISTS idx_requests_approval_status ON requests(approval_status);

-- 4. MIGRATE DATA: Ensure existing requests are 'approved' so they don't disappear
UPDATE requests 
SET approval_status = 'approved' 
WHERE approval_status IS NULL OR approval_status = 'pending';

-- 5. Create Helper Function for Admin Check (Hardcoded to your email)
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM auth.users
    WHERE id = auth.uid()
    AND email = 'shiva5pradi@gmail.com' -- CHANGE THIS IF NEEDED
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon;

-- 6. Update Security Policies (RLS)
-- Drop old policies to avoid conflicts
DROP POLICY IF EXISTS "Public requests are viewable by everyone." ON requests;
DROP POLICY IF EXISTS "Approved requests are viewable by everyone" ON requests;
DROP POLICY IF EXISTS "Users can update their own requests." ON requests;
DROP POLICY IF EXISTS "Admins can update approval status" ON requests;

-- Create new robust policies
CREATE POLICY "Request Visibility"
ON requests FOR SELECT
USING (
  approval_status = 'approved'   -- Public can see approved
  OR auth.uid() = user_id        -- User can see their own
  OR is_admin()                  -- Admin can see ALL
);

CREATE POLICY "Admins and owners can update requests"
ON requests FOR UPDATE
USING (
  auth.uid() = user_id        -- User can update their own
  OR is_admin()               -- Admin can update ANY
);
