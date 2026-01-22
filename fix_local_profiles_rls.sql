-- Fix RLS policies for profiles table in LOCAL database
-- Run this in your LOCAL Supabase SQL Editor

-- Drop existing policies
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admin can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can update all profiles" ON public.profiles;
DROP POLICY IF EXISTS "public_view_profiles" ON public.profiles;
DROP POLICY IF EXISTS "users_update_own_profile" ON public.profiles;
DROP POLICY IF EXISTS "admin_update_profiles" ON public.profiles;

-- Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Create working policies
-- 1. Everyone can view all profiles
CREATE POLICY "allow_public_view_profiles" 
ON public.profiles 
FOR SELECT 
USING (true);

-- 2. Users can insert their own profile
CREATE POLICY "allow_users_insert_profile" 
ON public.profiles 
FOR INSERT 
TO authenticated
WITH CHECK (auth.uid() = id);

-- 3. Users can update their own profile
CREATE POLICY "allow_users_update_profile" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- 4. Admin can update any profile (using the is_admin function)
CREATE POLICY "allow_admin_update_profiles" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (public.is_admin());

-- Grant permissions
GRANT SELECT ON public.profiles TO anon;
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;

SELECT 'Local profiles RLS fixed!' as status;
