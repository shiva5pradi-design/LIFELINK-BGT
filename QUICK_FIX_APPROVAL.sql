-- QUICK FIX: Run this in Supabase SQL Editor to enable admin approval

-- 1. Add approval_status column if it doesn't exist
ALTER TABLE requests 
  ADD COLUMN IF NOT EXISTS approval_status TEXT DEFAULT 'approved';

-- 2. Add rejection_reason column if it doesn't exist  
ALTER TABLE requests 
  ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

-- 3. Drop the old restrictive UPDATE policy
DROP POLICY IF EXISTS "Users can update their own requests." ON requests;

-- 4. Create new UPDATE policy that allows:
--    - Users to update their own requests
--    - Admins to update any request
CREATE POLICY "Users and admins can update requests"
  ON requests FOR UPDATE
  USING (
    auth.uid() = user_id 
    OR auth.uid() IN (SELECT id FROM auth.users WHERE email = 'shiva5pradi@gmail.com')
  );

-- 5. Update existing requests to have 'approved' status
UPDATE requests 
SET approval_status = 'approved' 
WHERE approval_status IS NULL;

-- Done! Now admins can approve/reject requests
