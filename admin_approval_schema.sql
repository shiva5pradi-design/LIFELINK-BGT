-- Admin Review System for Blood Requests
-- Run this in your Supabase SQL Editor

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

-- 3. Create index for faster queries on approval_status
CREATE INDEX IF NOT EXISTS idx_requests_approval_status ON requests(approval_status);

-- 4. Update RLS policies to hide pending/rejected requests from non-admins
-- Drop existing select policy
DROP POLICY IF EXISTS "Public requests are viewable by everyone." ON requests;

-- Create new select policy that filters based on approval status
CREATE POLICY "Approved requests are viewable by everyone"
  ON requests FOR SELECT
  USING (
    approval_status = 'approved' 
    OR auth.uid() = user_id  -- Users can always see their own requests
    OR auth.uid() IN (SELECT id FROM auth.users WHERE email = 'shiva5pradi@gmail.com')  -- Admins see all
  );

-- 5. Create a policy for admins to update approval status
CREATE POLICY "Admins can update approval status"
  ON requests FOR UPDATE
  USING (
    auth.uid() IN (SELECT id FROM auth.users WHERE email = 'shiva5pradi@gmail.com')
  );

-- 6. Update existing requests to 'approved' status (migration)
-- This ensures existing requests remain visible
UPDATE requests 
SET approval_status = 'approved' 
WHERE approval_status IS NULL OR approval_status = 'pending';

COMMENT ON COLUMN requests.approval_status IS 'Request approval status: pending, approved, or rejected';
COMMENT ON COLUMN requests.reviewed_by IS 'Admin user ID who reviewed the request';
COMMENT ON COLUMN requests.reviewed_at IS 'Timestamp when request was reviewed';
COMMENT ON COLUMN requests.rejection_reason IS 'Optional reason if request was rejected';
