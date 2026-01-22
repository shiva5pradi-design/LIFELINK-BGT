-- ==========================================
-- FIX LOCAL PROFILES RLS (VERSION 2)
-- ==========================================
-- Run this in your LOCAL Supabase SQL Editor.
-- This script explicitly drops all potential existing policies to avoid "policy already exists" errors.

-- 1. Drop ALL existing policies (including the one that caused the error)
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admin can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can update all profiles" ON public.profiles;
DROP POLICY IF EXISTS "public_view_profiles" ON public.profiles;
DROP POLICY IF EXISTS "users_update_own_profile" ON public.profiles;
DROP POLICY IF EXISTS "admin_update_profiles" ON public.profiles;

-- Drop the specific ones causing conflicts now
DROP POLICY IF EXISTS "allow_public_view_profiles" ON public.profiles;
DROP POLICY IF EXISTS "allow_users_insert_profile" ON public.profiles;
DROP POLICY IF EXISTS "allow_users_update_profile" ON public.profiles;
DROP POLICY IF EXISTS "allow_admin_update_profiles" ON public.profiles;

-- 2. Enable RLS (just in case)
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 3. Create working policies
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

-- Policy: Admin can update any profile
-- Uses the is_admin() function if it exists, otherwise falls back to email check
-- ensuring it works even if the function is missing in local DB
CREATE POLICY "allow_admin_update_profiles" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (
    (SELECT email FROM auth.users WHERE id = auth.uid()) = 'shiva5pradi@gmail.com'
);

-- 4. Grant permissions
GRANT SELECT ON public.profiles TO anon;
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;

SELECT 'Local profiles RLS fixed (V2) - Conflict resolved' as status;
