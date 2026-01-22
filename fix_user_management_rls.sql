-- Fix RLS for User Management - Use auth.uid() instead of auth.email()
-- This is more reliable for Supabase RLS policies

-- First, let's see what your user ID is
-- Run this query separately to get your admin user ID:
-- SELECT id, email FROM auth.users WHERE email = 'shiva5pradi@gmail.com';

-- Then replace 'YOUR_ADMIN_USER_ID_HERE' below with that ID

-- Drop all existing policies on profiles
DROP POLICY IF EXISTS "Admin full access to profiles" ON profiles;
DROP POLICY IF EXISTS "Users can view own profile" ON profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;

-- Create new comprehensive policies

-- 1. Admin can do everything (replace with your actual user ID from query above)
CREATE POLICY "Admin full access"
ON profiles
FOR ALL
TO authenticated
USING (
    auth.uid()::text = (SELECT id::text FROM auth.users WHERE email = 'shiva5pradi@gmail.com' LIMIT 1)
)
WITH CHECK (
    auth.uid()::text = (SELECT id::text FROM auth.users WHERE email = 'shiva5pradi@gmail.com' LIMIT 1)
);

-- 2. Users can view their own profile
CREATE POLICY "Users view own profile"
ON profiles
FOR SELECT
TO authenticated
USING (id = auth.uid());

-- 3. Users can update their own profile
CREATE POLICY "Users update own profile"
ON profiles
FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (id = auth.uid());
