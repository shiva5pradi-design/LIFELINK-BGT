-- DEFINITIVE ADMIN FIX
-- Run this in Supabase SQL Editor

-- 1. Create a secure function to check admin status
-- This function runs with "SECURITY DEFINER" meaning it bypasses RLS
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
  -- Check if the current user's email matches the admin email
  -- We query auth.users directly which is allowed in a SECURITY DEFINER function
  RETURN EXISTS (
    SELECT 1
    FROM auth.users
    WHERE id = auth.uid()
    AND email = 'shiva5pradi@gmail.com'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Drop existing restrictive policies on 'requests'
DROP POLICY IF EXISTS "Users can update their own requests." ON requests;
DROP POLICY IF EXISTS "Users and admins can update requests" ON requests;
DROP POLICY IF EXISTS "Admins can update approval status" ON requests;

-- 3. Create the simplified, robust Update policy
CREATE POLICY "Admins and owners can update requests"
ON requests
FOR UPDATE
USING (
  auth.uid() = user_id        -- User can update their own
  OR
  is_admin()                  -- Admin can update ANY
);

-- 4. Ensure the Select policy also uses is_admin for visibility (optional but good)
DROP POLICY IF EXISTS "Approved requests are viewable by everyone" ON requests;
CREATE POLICY "Request Visibility"
ON requests
FOR SELECT
USING (
  approval_status = 'approved'   -- Public can see approved
  OR auth.uid() = user_id        -- User can see their own
  OR is_admin()                  -- Admin can see ALL (pending, rejected, etc)
);

-- 5. Grant execute permission to the function
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon;
