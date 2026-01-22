-- Add is_blocked column to profiles table
-- This allows admins to block/unblock users from accessing the platform

ALTER TABLE profiles 
ADD COLUMN IF NOT EXISTS is_blocked BOOLEAN DEFAULT FALSE;

-- Add index for faster blocking checks
CREATE INDEX IF NOT EXISTS idx_profiles_is_blocked 
ON profiles(is_blocked);

-- Comment for documentation
COMMENT ON COLUMN profiles.is_blocked IS 'If TRUE, user is blocked from logging in. Checked by AuthContext on login.';
