-- Grant admin full access to profiles table for User Management
-- This allows admins to view, update (block/unblock) all user profiles

-- Drop existing admin policy if it exists
DROP POLICY IF EXISTS "Admin full access to profiles" ON profiles;

-- Create comprehensive admin policy
CREATE POLICY "Admin full access to profiles"
ON profiles
FOR ALL
TO authenticated
USING (
    -- Allow if user is admin (replace with your admin email)
    auth.email() = 'shiva5pradi@gmail.com'
)
WITH CHECK (
    auth.email() = 'shiva5pradi@gmail.com'
);
