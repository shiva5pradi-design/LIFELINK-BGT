-- Debug Script: Check if profiles table has data and RLS status
-- Run each query separately to diagnose the issue

-- 1. Check if profiles table has any data at all
SELECT COUNT(*) as total_profiles FROM profiles;

-- 2. Check RLS status on profiles table
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' AND tablename = 'profiles';

-- 3. Check if RPC function exists
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_schema = 'public' 
AND routine_name = 'get_all_users_admin';

-- 4. Try calling the RPC function directly
SELECT * FROM get_all_users_admin();

-- 5. Check current user's permissions
SELECT current_user, session_user;

-- 6. List all policies on profiles table
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE tablename = 'profiles';

-- 7. Try a simple select as your user (this might fail due to RLS)
SELECT id, email, name, is_blocked FROM profiles LIMIT 5;
