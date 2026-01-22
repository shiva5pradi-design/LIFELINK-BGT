-- ==========================================
-- FINAL LOCAL RLS FIX (WITH SECURITY DEFINER)
-- ==========================================
-- This script fixes the "permission denied for table users" error by 
-- using a secure function to check admin status instead of direct table access.

-- 1. Create a secure function to check if the current user is an admin
-- This runs with "DEFINER" privileges (superuser), allowing it to read auth.users safely
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public -- Secure search path
AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 
        FROM auth.users 
        WHERE id = auth.uid() 
        AND email = 'shiva5pradi@gmail.com'
    );
END;
$$;

-- 2. Drop existing policies on profiles to clear conflicts
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admin can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can update all profiles" ON public.profiles;
DROP POLICY IF EXISTS "public_view_profiles" ON public.profiles;
DROP POLICY IF EXISTS "users_update_own_profile" ON public.profiles;
DROP POLICY IF EXISTS "admin_update_profiles" ON public.profiles;
DROP POLICY IF EXISTS "allow_public_view_profiles" ON public.profiles;
DROP POLICY IF EXISTS "allow_users_insert_profile" ON public.profiles;
DROP POLICY IF EXISTS "allow_users_update_profile" ON public.profiles;
DROP POLICY IF EXISTS "allow_admin_update_profiles" ON public.profiles;

-- 3. Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 4. Recreate Policies using the secure function

-- Policy: Everyone can view all profiles
CREATE POLICY "allow_public_view_profiles" 
ON public.profiles 
FOR SELECT 
USING (true);

-- Policy: Users can insert their own profile
CREATE POLICY "allow_users_insert_profile" 
ON public.profiles 
FOR INSERT 
TO authenticated
WITH CHECK (auth.uid() = id);

-- Policy: Users can update their own profile
CREATE POLICY "allow_users_update_profile" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Policy: Admin can update any profile (Using the SECURE function now)
CREATE POLICY "allow_admin_update_profiles" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (public.is_admin());

-- 5. Grant permissions
GRANT SELECT ON public.profiles TO anon;
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;

SELECT 'Local RLS Fixed: Created is_admin() function and updated policies.' as status;
